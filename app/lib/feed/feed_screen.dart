import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import '../accounts/account_sheet.dart';
import '../accounts/auth_state.dart';
import '../accounts/push_service.dart';
import '../api/client.dart';
import '../api/models.dart';
import '../interests/interest.dart';
import '../interests/interest_entry.dart';
import '../interests/interest_store.dart';
import '../interests/interest_widgets.dart';
import '../interests/link_sources.dart';
import '../l10n/l10n.dart';
import '../player/reel_keyboard.dart';
import '../player/reel_player.dart';
import '../theme/theme.dart';
import '../update/update_gate.dart';
import 'saved_screen.dart';
import 'saved_store.dart';

/// Full-screen vertical PageView of reels, laid out like TikTok / Instagram Reels: ONE row on top
/// (language, feed tabs, topic filter; the filter opens a second row of topic chips), and a bottom
/// bar Home · Saved · You.
class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    this.api,
    this.auth,
    this.pushBackend,
    this.updateClient,
    this.buildNumber,
    this.links,
    this.referrer,
    this.webUri,
    this.web,
    this.platform,
    this.openLegal,
    this.openStoreUrl,
    this.storeLive,
    this.language,
  });
  final PaperApi? api;
  final AuthState? auth;
  final PushBackend? pushBackend; // tests pass a fake
  final http.Client? updateClient; // tests: fake app-config server
  final Future<int?> Function()? buildNumber; // tests: fixed build number
  // Interest-link entry points; tests pass fakes (null = the real platform sources).
  final AppLinkSource? links;
  final ReferrerSource? referrer;
  final Uri? webUri;
  final bool? web; // pretend to run on the web (tests)
  final TargetPlatform? platform;
  final void Function(Uri uri)? openLegal;
  final Future<void> Function(String url)? openStoreUrl;
  final ValueListenable<bool>?
  storeLive; // tests: pretend the stores are (not) live
  final LanguageController?
  language; // tests: the Language row's store (null = appLanguage)

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

const _forYouId = 'foryou';
const _interestPrefix = 'interest:';

class _FeedScreenState extends State<FeedScreen> {
  /// The tabs, in the UI language. "For you" works signed out too (ranked from likes kept on this
  /// device).
  List<FeedInfo> _feeds(AppLocalizations l) {
    final archive = _archive;
    final archiveName = archive == null
        ? ''
        : archiveTitle(
            l,
            archive,
            _archives
                .where((a) => a.id == archive)
                .map((a) => a.title)
                .firstOrNull,
          );
    return [
      // Picked interests come first (e.g. "Dentistry"; their texts come from the server, translated).
      // An archive picked in "All topics" is shown as the active feed (e.g. "Statistics").
      if (archive != null)
        FeedInfo(
          '$_archiveTabPrefix$archive',
          archiveName,
          l.feedArchiveSubtitle(archiveName),
        ),
      for (final i in _interests.items)
        FeedInfo('$_interestPrefix${i.slug}', i.title, i.headline),
      for (final id in defaultFeedIds)
        switch (id) {
          'hot' => FeedInfo(id, l.feedHot, l.feedHotSubtitle),
          'trending' => FeedInfo(id, l.feedTrending, l.feedTrendingSubtitle),
          _ => FeedInfo(id, l.feedNew, l.feedNewSubtitle),
        },
      FeedInfo(_forYouId, l.feedForYou, l.feedForYouSubtitle),
    ];
  }

  late final PaperApi _api = widget.api ?? PaperApi();
  final SavedStore _saved = SavedStore();
  late final AuthState _auth = widget.auth ?? AuthState();
  late final InterestStore _interests = InterestStore(resolve: _api.interest);
  InterestEntry? _entry;
  PushService? _push;
  PageController _pages = PageController();
  final ReelController _ctl = ReelController();
  List<TrackInfo> _tracks = defaultTracks;
  // Wheel handling: one flick = one reel. Decisions use the *event* timestamps (immune to a busy UI thread).
  Duration _wheelLastStamp = const Duration(days: -1);
  Duration _wheelActedStamp = const Duration(days: -1);
  bool _wheelBlockNative = false;
  bool _animatingPage = false; // a PageView animation ignores pointers inside it, so we also listen outside

  String _feed = 'hot';
  String? _track;

  /// The feed tab id of a picked archive (it is not a server feed; it loads "new" with archive=).
  static const _archiveTabPrefix = 'archive:';
  String _feedBeforeArchive = 'hot';
  String? _archive; // "All topics" picker: an arXiv archive id, null = all
  List<ArchiveInfo> _archives = const [];
  List<Reel> _reels = [];
  int? _next;
  int _page = 0;
  int _nav = 0; // bottom bar: 0 Home (reels), 1 Saved, 2 You
  int _savedVisits = 0; // the Saved tab reloads its list each time it is opened
  bool _filtersOpen = false; // the topic chips row under the top row
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _saved.load();
    _auth.attachSaved(_saved);
    _auth.addListener(_onAuthChanged);
    _auth.attachInterests(_interests);
    _interests.addListener(_onInterestsChanged);
  }

  bool _started = false;

  /// The UI language decides the `lang=` of every request: set before the first one, and when it
  /// changes (the Language row in the You sheet) everything is asked for again in the new language.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.langCode;
    if (_started && lang == _api.lang) return;
    _api.lang = lang;
    _auth.api.lang = lang;
    if (!_started) {
      _started = true;
      _start();
    } else {
      _onLanguageChanged();
    }
  }

  void _onLanguageChanged() {
    _loadTracks();
    _interests.refreshFor(_api.lang);
    _reload();
  }

  void _loadTracks() {
    _api.tracks().then((t) {
      if (mounted) setState(() => _tracks = t);
    });
  }

  void _start() {
    _auth.loadLocal().then((_) => _auth.restore()).then((_) => _startPush());
    _loadTracks();
    _api.archives().then((a) {
      if (mounted) setState(() => _archives = a);
    });
    _reload();
    // Restore the interest picked earlier (it opens first), then handle a link / referrer.
    _interests.load().then((_) {
      if (!mounted) return;
      if (_interests.items.isNotEmpty && _feed == 'hot') {
        _feed = '$_interestPrefix${_interests.items.first.slug}';
        _archive = null;
        _reload();
      }
      // Interests stored in another language (the device language changed) are asked for again.
      _interests.refreshFor(_api.lang);
      _entry = InterestEntry(
        api: _api,
        store: _interests,
        links: widget.links,
        referrer: widget.referrer,
        webUri: widget.webUri,
        web: widget.web,
        onOpen: _showInterest,
        openLegal: widget.openLegal ?? _openLegalTab,
      )..start();
    });
  }

  /// A link or the install referrer picked an interest: open its feed, welcome the user once.
  void _showInterest(Interest i) {
    if (!mounted) return;
    _feed = '$_interestPrefix${i.slug}';
    _track = null;
    _archive = null;
    _reload();
    if (_interests.wasWelcomed(i.slug)) return;
    _interests.markWelcomed(i.slug);
    showInterestWelcome(context, i).then((remove) {
      if (remove) _interests.remove(i.slug);
    });
  }

  /// Privacy / terms / support reach the app on Android through the App Link filter: show them in
  /// an in-app browser tab (an external intent would come straight back here).
  void _openLegalTab(Uri uri) {
    launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  void _onInterestsChanged() {
    if (!mounted) return;
    if (_feed.startsWith(_interestPrefix) &&
        !_interests.slugs.contains(_feed.substring(_interestPrefix.length))) {
      _feed = 'hot'; // the current interest was removed
      _reload();
    } else {
      setState(() {});
    }
  }

  bool _loadFailed = false;
  int _loadSeq =
      0; // bumped by every reload; an answer for an older one is dropped

  /// Loads the first page of the current feed. If another reload started meanwhile (for example
  /// an interest link arrives while the Hot feed is still loading), the older answer is ignored:
  /// it must neither replace the newer feed nor dispose the controller the PageView is using.
  Future<void> _reload() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _reels = [];
      _page = 0;
    });
    _loadFailed = false;
    final page = await _fetch(0);
    if (!mounted || seq != _loadSeq) return;
    final old = _pages;
    _pages = PageController();
    setState(() {
      _reels = page.items;
      _next = page.nextCursor;
      _loading = false;
    });
    // dispose the old controller after the frame that stopped using it
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    if (_reels.isNotEmpty) _auth.markSeen(_reels.first.paperId);
  }

  Future<FeedPage> _fetch(int cursor) async {
    if (_feed.startsWith(_interestPrefix)) {
      final page = await _api.interestFeed(
        _feed.substring(_interestPrefix.length),
        cursor: cursor,
      );
      if (page.failed) _loadFailed = true;
      return page;
    }
    if (_feed == _forYouId) {
      try {
        return await _auth.forYou(cursor: cursor);
      } catch (_) {
        _loadFailed = true;
        return const FeedPage([], null); // shows the empty state with Retry
      }
    }
    return _api.feed(_feed, track: _track, archive: _archive, cursor: cursor);
  }

  Future<void> _more() async {
    if (_next == null || _loadingMore) return;
    _loadingMore = true;
    final seq = _loadSeq;
    final page = await _fetch(_next!);
    if (!mounted || seq != _loadSeq) {
      _loadingMore = false;
      return;
    }
    setState(() {
      _reels = [..._reels, ...page.items];
      _next = page.nextCursor;
    });
    _loadingMore = false;
  }

  /// Daily-notification setup. Does nothing in builds without Firebase config.
  void _startPush() {
    if (!mounted) return;
    _push = PushService(
      auth: _auth,
      backend: widget.pushBackend,
      explain: _explainPush,
      openPaper: _openPaper,
    )..start();
  }

  /// Plain-language explanation BEFORE the system permission prompt.
  Future<bool> _explainPush() async {
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) {
            final l = ctx.l10n;
            return AlertDialog(
              title: Text(l.pushPromptTitle),
              content: Text(l.pushPromptBody),
              actions: [
                Tooltip(
                  message: l.notNow,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l.notNow),
                  ),
                ),
                Tooltip(
                  message: l.pushTurnOnTooltip,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l.pushTurnOn),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  /// A tapped notification: open that paper's reel.
  Future<void> _openPaper(String id) async {
    final reel = await _api.reel(id);
    if (reel == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReelScreen(
          reel: reel,
          saved: _saved,
          auth: _auth,
          backLabel: context.l10n.backToFeed,
        ),
      ),
    );
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _interests.removeListener(_onInterestsChanged);
    _entry?.dispose();
    _interests.dispose();
    _push?.dispose();
    if (widget.auth == null) _auth.dispose();
    _pages.dispose();
    _saved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The gate shows "Update PaperReels" (blocking) or an update banner when the server asks for it.
    return UpdateGate(
      client: widget.updateClient,
      buildNumber: widget.buildNumber,
      child: _feedScaffold(),
    );
  }

  Widget _feedScaffold() {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ReelKeyboard(
          controller: _ctl,
          onNextReel: () => _goto(_page + 1),
          onPrevReel: () => _goto(_page - 1),
          child: Column(
            children: [
              GetAppBar(
                slug: _feed.startsWith(_interestPrefix)
                    ? _feed.substring(_interestPrefix.length)
                    : null,
                platform: widget.platform,
                web: widget.web,
                open: widget.openStoreUrl,
                storeLive: widget.storeLive,
              ),
              if (_nav == 0) ...[
                _tabs(l),
                // Topic chips do not filter an interest feed, so the filter is hidden there.
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _filtersOpen && !_feed.startsWith(_interestPrefix)
                      ? _topicChips(l)
                      : const SizedBox(width: double.infinity),
                ),
              ],
              if (_nav == 0 && _api.offline)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
                  child: Text(
                    l.offlineDemo,
                    textAlign: TextAlign.center,
                    style: body(12, color: Colors.white54),
                  ),
                ),
              Expanded(
                child: switch (_nav) {
                  1 => SavedScreen(
                    key: ValueKey('saved-$_savedVisits'),
                    api: _api,
                    saved: _saved,
                    auth: _auth,
                  ),
                  2 => _youPage(),
                  _ => _content(),
                },
              ),
              _bottomBar(l),
            ],
          ),
        ),
      ),
    );
  }

  /// The You tab: sign in (optional) or the account, and the language: the sheet's content as a page.
  Widget _youPage() => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: AccountSheet(
          key: const ValueKey('you-page'),
          auth: _auth,
          language: widget.language,
          inPage: true,
        ),
      ),
    ),
  );

  /// Home · Saved · You, like the bottom bar of TikTok and Instagram. The selected item shows a filled
  /// icon, bold white text and a bar above it (never colour alone).
  Widget _bottomBar(AppLocalizations l) {
    final signedIn = _auth.signedIn;
    Widget item(
      int i,
      IconData off,
      IconData on,
      String label,
      String semantic,
    ) {
      final sel = _nav == i;
      return Expanded(
        child: Semantics(
          button: true,
          selected: sel,
          label: semantic,
          excludeSemantics: true,
          child: Tooltip(
            message: semantic,
            child: InkWell(
              key: ValueKey('nav-$i'),
              onTap: () {
                if (sel) return;
                setState(() {
                  _nav = i;
                  if (i == 1) _savedVisits++;
                });
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: sel ? 20 : 0,
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 4),
                      color: Colors.white,
                    ),
                    Icon(
                      sel ? on : off,
                      size: 24,
                      color: sel ? Colors.white : Colors.white60,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: body(
                          11,
                          color: sel ? Colors.white : Colors.white60,
                          weight: sel ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      key: const ValueKey('bottom-bar'),
      decoration: const BoxDecoration(
        color: inkBlack,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Row(
            children: [
              item(
                0,
                Icons.home_outlined,
                Icons.home_rounded,
                l.navHome,
                l.navHome,
              ),
              item(
                1,
                Icons.bookmarks_outlined,
                Icons.bookmarks_rounded,
                l.savedTitle,
                l.savedReels,
              ),
              item(
                2,
                Icons.account_circle_outlined,
                Icons.account_circle_rounded,
                l.youTitle,
                signedIn ? l.youSignedInAs(_auth.account!.label) : l.youSignIn,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Long-press on an interest tab: remove it.
  Future<void> _confirmRemove(FeedInfo f) async {
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (ctx) {
            final l = ctx.l10n;
            return AlertDialog(
              title: Text(l.removeInterestTitle(f.title)),
              content: Text(l.removeInterestBody),
              actions: [
                Tooltip(
                  message: l.cancel,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l.cancel),
                  ),
                ),
                Tooltip(
                  message: l.removeInterestTooltip(f.title),
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l.remove),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
    if (ok) _interests.remove(f.id.substring(_interestPrefix.length));
  }

  void _goto(int i) {
    if (!_pages.hasClients || i < 0 || i >= _reels.length) return;
    _animatingPage = true;
    _pages
        .animateToPage(
          i,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() => _animatingPage = false);
  }

  /// One flick of the wheel = one reel. A new flick starts only when the wheel was quiet for 250 ms
  /// and the previous page change had 550 ms to finish; trackpad inertia events are ignored.
  void _onWheel(PointerScrollEvent e) {
    if (e.scrollDelta.dy == 0) return;
    final t = e.timeStamp;
    final quiet = t - _wheelLastStamp > const Duration(milliseconds: 250);
    final settled = t - _wheelActedStamp > const Duration(milliseconds: 550);
    _wheelLastStamp = t;
    if (!quiet || !settled) return;
    _wheelActedStamp = t;
    _goto(_page + (e.scrollDelta.dy > 0 ? 1 : -1));
  }

  /// Called while the pointer event is being dispatched, before the PageView sees it:
  /// we handle the wheel ourselves, so the PageView must not also scroll.
  void _onWheelSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    _wheelBlockNative = true;
    scheduleMicrotask(() => _wheelBlockNative = false);
    _onWheel(e);
  }

  /// On a wide desktop window the header is a centred column, like a phone.
  Widget _tabs(AppLocalizations l) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: _tabsRow(l),
    ),
  );

  Widget _tabsRow(AppLocalizations l) {
    // Phones: slightly smaller tabs so all four fit; they scroll when the font is bigger still.
    final compactTabs = MediaQuery.sizeOf(context).width < 420;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          _languageButton(l),
          Expanded(
            // Tabs scroll sideways when they do not fit (small phone, big font): never shrunk to nothing.
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                key: const ValueKey('feed-tabs'),
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  // Normal font: shrink the tabs a little to fit. Big font: keep them readable and scroll.
                  constraints: BoxConstraints(
                    minWidth: c.maxWidth,
                    maxWidth:
                        MediaQuery.textScalerOf(context).scale(14) / 14 <= 1.3
                        ? c.maxWidth
                        : double.infinity,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final f in _feeds(l))
                            Semantics(
                              button: true,
                              selected: _isActiveTab(f),
                              label: l.feedTabLabel(f.title, f.subtitle),
                              child: Tooltip(
                                message: l.feedTabTooltip(f.title, f.subtitle),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onLongPress: f.id.startsWith(_interestPrefix)
                                      ? () => _confirmRemove(f)
                                      : null,
                                  onTap: () {
                                    if (_isActiveTab(f)) return;
                                    _feed = f.id;
                                    _archive = null; // choosing a feed tab clears the archive
                                    _reload();
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compactTabs ? 8 : 14,
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          f.title,
                                          style: display(
                                            compactTabs ? 16 : 20,
                                            color: _isActiveTab(f)
                                                ? Colors.white
                                                : Colors.white60,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          width: _isActiveTab(f) ? 24 : 0,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF8B5CF6),
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Interest feeds have no topic filter; an empty box of the same width keeps the tabs centred.
          if (_feed.startsWith(_interestPrefix))
            const SizedBox(width: 52)
          else
            _filterButton(l),
        ],
      ),
    );
  }

  /// 🌐 + "EN": the language, always one tap away (opens the list of the ten languages).
  Widget _languageButton(AppLocalizations l) {
    final code = context.langCode;
    final label = l.languageRowLabel(appLanguages[code] ?? code);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          key: const ValueKey('language-button'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => showLanguagePicker(context, language: widget.language),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 20,
                  color: Colors.white,
                ),
                const SizedBox(width: 3),
                Text(
                  code.toUpperCase(),
                  textDirection: TextDirection.ltr,
                  style: body(12, color: Colors.white, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? get _filterName {
    final l = context.l10n;
    if (_archive != null) {
      return archiveTitle(
        l,
        _archive!,
        _archives
            .where((a) => a.id == _archive)
            .map((a) => a.title)
            .firstOrNull,
      );
    }
    if (_track != null) {
      final t = _tracks.where((t) => t.id == _track).firstOrNull;
      return trackTitle(l, _track!, t?.title);
    }
    return null;
  }

  /// The topic filter: opens / closes the row of topic chips. While a topic is picked the icon is
  /// filled and has a dot (shape, not colour alone), and its label names the topic.
  Widget _filterButton(AppLocalizations l) {
    final name = _filterName;
    final label = name == null ? l.filterTopics : l.filterTopicsOn(name);
    return Semantics(
      button: true,
      toggled: _filtersOpen,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          key: const ValueKey('filter-button'),
          borderRadius: BorderRadius.circular(24),
          onTap: _toggleTopics,
          child: SizedBox(
            width: 52,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _filtersOpen ? Colors.white : Colors.transparent,
                  ),
                  child: Icon(
                    name != null
                        ? Icons.filter_alt_rounded
                        : Icons.tune_rounded,
                    size: 22,
                    color: _filtersOpen ? Colors.black : Colors.white,
                  ),
                ),
                if (name != null)
                  PositionedDirectional(
                    top: 8,
                    end: 9,
                    child: Container(
                      key: const ValueKey('filter-dot'),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The selected chip, so the row opens scrolled to it (not always at "All").
  final GlobalKey _selectedTopic = GlobalKey();

  void _toggleTopics() {
    setState(() => _filtersOpen = !_filtersOpen);
    if (!_filtersOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _selectedTopic.currentContext;
      if (c != null && c.mounted) {
        Scrollable.ensureVisible(c, alignment: 0.5);
      }
    });
  }

  /// The ONE row of topics under the top row: All, the computer-science topics (AI, Security, …),
  /// then the other fields (Mathematics, Physics, …). One pick at a time; picking closes the row.
  /// Built all at once (about 30 chips, not lazily), so the row can open scrolled to the picked one.
  /// It starts at the reading side: from the right in Arabic.
  Widget _topicChips(AppLocalizations l) => SizedBox(
    height: 48,
    child: SingleChildScrollView(
      key: const ValueKey('topics'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          _pill(l.trackAll, _track == null && _archive == null, () {
            _track = null;
            _filtersOpen = false;
            if (_archive != null) {
              _pickArchive(null);
            } else {
              _reload();
            }
          }),
          for (final t in _tracks)
            _pill(
              trackTitle(l, t.id, t.title),
              _track == t.id && _archive == null,
              () {
                _track = t.id;
                _filtersOpen = false;
                if (_archive != null) {
                  _pickArchive(null);
                } else {
                  _reload();
                }
              },
            ),
          for (final a in _archives)
            _pill(archiveTitle(l, a.id, a.title), _archive == a.id, () {
              _track = null;
              _filtersOpen = false;
              _pickArchive(a.id);
            }),
        ],
      ),
    ),
  );

  bool _isActiveTab(FeedInfo f) =>
      _archive != null ? f.id == '$_archiveTabPrefix$_archive' : f.id == _feed;

  /// An archive is opened across ALL reels (the "new" feed): Hot and Trending have few or none
  /// for small archives, and a chip that has reels must never show an empty feed.
  void _pickArchive(String? id) {
    if (_archive == id) return;
    if (id != null) {
      if (_archive == null) _feedBeforeArchive = _feed;
      _feed = 'new';
    } else {
      _feed = _feedBeforeArchive;
    }
    _archive = id;
    _reload();
  }

  /// A selectable chip: the selected one is white with a check mark (never colour alone).
  Widget _pill(String label, bool on, VoidCallback pick) {
    return Padding(
      key: on ? _selectedTopic : null,
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: Tooltip(
          message: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (on) return;
              pick();
            },
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: on ? Colors.white : Colors.white10,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (on) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.black,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    style: body(
                      13,
                      color: on ? Colors.black : Colors.white70,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final l = context.l10n;
    if (_loading) {
      return Center(
        child: Semantics(
          label: l.loadingReels,
          liveRegion: true,
          child: const CircularProgressIndicator(),
        ),
      );
    }
    if (_reels.isEmpty) {
      return Center(
        // scrolls instead of overflowing on a small screen with big text
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _loadFailed ? l.loadFailed : l.noReels,
                    textAlign: TextAlign.center,
                    style: body(16, color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Tooltip(
                message: l.retryLoadingReels,
                child: Semantics(
                  button: true,
                  label: l.retryLoadingReels,
                  excludeSemantics: true,
                  child: OutlinedButton(
                    onPressed: _reload,
                    child: Text(l.retry),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Listener(
      onPointerSignal: (e) {
        // Same flick bookkeeping, also while the page animates (see _animatingPage).
        if (e is PointerScrollEvent) _onWheel(e);
      },
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: PageView.builder(
          controller: _pages,
          scrollDirection: Axis.vertical,
          // While a wheel flick is being handled, the PageView ignores further wheel input.
          physics: _WheelLockPhysics(() => _wheelBlockNative || _animatingPage),
          itemCount: _reels.length,
          onPageChanged: (i) {
            setState(() => _page = i);
            _auth.markSeen(_reels[i].paperId);
            if (i >= _reels.length - 3) _more();
          },
          // The wheel listener sits *inside* the page, so it runs before the PageView's own scrolling.
          itemBuilder: (_, i) => Listener(
            onPointerSignal: _onWheelSignal,
            child: ReelPlayer(
              key: ValueKey(
                '${_feed}_${_track}_${_archive}_${_reels[i].paperId}_${_reels[i].lang}',
              ),
              reel: _reels[i],
              active: i == _page && _nav == 0,
              saved: _saved,
              auth: _auth,
              controller: _ctl,
              badgeLabel: _feed.startsWith(_interestPrefix)
                  ? _interests.items
                        .where((i) => _feed == '$_interestPrefix${i.slug}')
                        .map((i) => i.title)
                        .firstOrNull
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Page snapping physics that refuses input while [isLocked] is true (used to keep the mouse wheel
/// from scrolling the PageView natively — drag and touch are unaffected).
class _WheelLockPhysics extends PageScrollPhysics {
  const _WheelLockPhysics(this.isLocked, {super.parent});
  final bool Function() isLocked;

  @override
  _WheelLockPhysics applyTo(ScrollPhysics? ancestor) =>
      _WheelLockPhysics(isLocked, parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      !isLocked() && super.shouldAcceptUserOffset(position);
}
