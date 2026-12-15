import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../accounts/auth_state.dart';
import '../api/models.dart';
import '../feed/saved_store.dart';
import '../l10n/l10n.dart';
import '../scenes/scene_view.dart';
import '../theme/labelled_icon_button.dart';
import '../theme/theme.dart';
import 'voice.dart';

/// Lets the screen around a player (keyboard shortcuts) drive the reel that is on screen.
class ReelController {
  VoidCallback? next, prev, togglePause;
  Object? _owner;
}

/// One full-screen reel, laid out like TikTok / Instagram Reels: auto-advancing scenes, the caption
/// at the bottom start, the actions in a column at the bottom end, a thin progress line under them.
/// Tap = pause / play, swipe sideways = next / previous scene, long-press = hold, space = pause.
class ReelPlayer extends StatefulWidget {
  const ReelPlayer({
    super.key,
    required this.reel,
    required this.active,
    required this.saved,
    this.controller,
    this.auth,
    this.badgeLabel,
  });

  /// Replaces the track badge (e.g. "Dentistry" inside an interest feed).
  final String? badgeLabel;
  final AuthState? auth; // null = no account features (heart hidden)
  final ReelController? controller;
  final Reel reel;
  final bool active; // only the page on screen plays
  final SavedStore saved;

  @override
  State<ReelPlayer> createState() => _ReelPlayerState();
}

class _ReelPlayerState extends State<ReelPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  int _index = 0;
  bool _held = false; // long-press
  bool _paused = false; // space bar / pause button
  bool _finished = false;
  int _sceneSeq =
      0; // changes with every scene, so late speech callbacks can be ignored
  bool _speechPending =
      false; // voice is on and this scene's speech has not ended yet

  // Unknown scene types are skipped (and reported once to Sentry), never thrown.
  late List<Scene> _scenes = playableScenes(widget.reel.scenes);
  Color get _accent => accentFor(widget.reel.accent);

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      _bind();
      _startScene();
    }
  }

  void _bind() {
    final c = widget.controller;
    if (c == null) return;
    c
      .._owner = this
      ..next = _next
      ..prev = _prev
      ..togglePause = _togglePause;
  }

  void _unbind() {
    final c = widget.controller;
    if (c != null && identical(c._owner, this)) {
      c
        .._owner = null
        ..next = null
        ..prev = null
        ..togglePause = null;
    }
  }

  @override
  void didUpdateWidget(ReelPlayer old) {
    super.didUpdateWidget(old);
    if (old.reel != widget.reel) _scenes = playableScenes(widget.reel.scenes);
    if (widget.active && !old.active) {
      _index = 0;
      _finished = false;
      _bind();
      _startScene();
    } else if (!widget.active && old.active) {
      _unbind();
      _progress.stop();
      _sceneSeq++;
      _speechPending = false;
      Voice.instance.stop(owner: this);
    }
  }

  void _startScene() {
    if (_scenes.isEmpty) return;
    final scene = _scenes[_index];
    _progress
      ..duration = Duration(milliseconds: scene.ms)
      ..forward(from: 0);
    _sceneSeq++;
    _speechPending = false;
    if (_held || _paused) {
      _progress.stop();
    } else {
      _speak();
    }
  }

  /// Reads the current scene aloud (if voice is on). The scene then lasts until the
  /// speech has ended: see [_onStatus] and the `.then` below.
  void _speak() {
    if (_scenes.isEmpty || !Voice.instance.enabled.value) return;
    final seq = ++_sceneSeq; // each speak() call is its own generation
    _speechPending = true;
    final scene = _scenes[_index];
    Voice.instance
        .speak(
          speakableText(scene),
          owner: this,
          audioUrl: audioUrl(scene),
          audioMs: scene.audioMs,
        )
        .then((_) {
          if (!mounted || seq != _sceneSeq) return;
          // Finished, failed or muted: the scene no longer waits for speech. (Pause, a
          // newer scene or a newer speak() changed _sceneSeq, so we returned above.)
          _speechPending = false;
          if (_progress.isCompleted && _canAdvance) _next();
        });
  }

  bool get _canAdvance => widget.active && !_held && !_paused && !_finished;

  /// Voice button: on = read the scene now; off = silence, and don't wait for speech.
  void _toggleVoice() {
    Voice.instance.toggle();
    if (Voice.instance.enabled.value) {
      if (!_held && !_paused && !_finished) _speak();
    } else {
      _speechPending = false;
      if (_progress.isCompleted && _canAdvance) _next();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !widget.active) return;
    // With voice on, a scene lasts until its speech has finished (max of both).
    if (_speechPending && Voice.instance.enabled.value) return;
    _next();
  }

  void _next() {
    if (_index >= _scenes.length - 1) {
      setState(() => _finished = true);
      return;
    }
    setState(() => _index++);
    _startScene();
  }

  void _prev() {
    setState(() {
      _finished = false;
      if (_index > 0) _index--;
    });
    _startScene();
  }

  void _setHeld(bool v) {
    _held = v;
    _syncPause();
  }

  void _togglePause() {
    if (_finished) {
      // Space on a finished reel = replay from scene 1 (nothing is playing to pause).
      setState(() {
        _finished = false;
        _paused = false;
        _index = 0;
      });
      _startScene();
      return;
    }
    setState(() => _paused = !_paused);
    _syncPause();
  }

  void _syncPause() {
    if (_held || _paused) {
      _progress.stop();
      _sceneSeq++; // a speech that is cancelled by this must not advance the reel
      _speechPending = false;
      Voice.instance.stop(owner: this);
    } else if (widget.active && !_finished) {
      // Resume: the scene is spoken again from its start.
      if (!_progress.isCompleted) _progress.forward();
      _speak();
      if (_progress.isCompleted && !_speechPending) _next();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _unbind();
    Voice.instance.stop(owner: this);
    _progress.dispose();
    super.dispose();
  }

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _share() async {
    await Clipboard.setData(
      ClipboardData(text: '${widget.reel.title} — ${widget.reel.paperLink}'),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.linkCopied),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// A scene is one picture in ONE language: the reel's. A reel shown in English while the UI is
  /// another language (not translated yet, "EN" badge) draws its scenes in English, left to right,
  /// with the scenes' own labels in English too; the controls around it stay in the UI language.
  Widget _inReelLanguage(BuildContext context, Widget scene) {
    final lang = widget.reel.lang;
    if (lang == context.langCode ||
        !appLanguages.containsKey(lang) ||
        Localizations.maybeLocaleOf(context) == null) {
      return scene;
    }
    return Localizations.override(
      context: context,
      locale: Locale(lang),
      child: scene,
    );
  }

  /// "A. Lee, B. Chen +3 more" in the UI language.
  String _authorLine(AppLocalizations l, Reel reel) {
    final base = reel.authors.join(', ');
    return reel.moreAuthors > 0 ? l.authorsMore(base, reel.moreAuthors) : base;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final reel = widget.reel;
    final accent = _accent;
    // Swipe sideways = next / previous scene: towards the reading start goes back (right in Arabic).
    final rtl = isRtl(context);
    return Semantics(
      container: true,
      label: l.reelSemantics(reel.title, _authorLine(l, reel)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(inkBlack, accent, 0.14)!, inkBlack],
          ),
        ),
        child: Stack(
          children: [
            // Scene content: tap = pause / play, swipe sideways = scene, hold = pause while held.
            Positioned.fill(
              child: Semantics(
                // Screen-reader users get the gestures as actions.
                customSemanticsActions: {
                  CustomSemanticsAction(label: l.nextScene): _next,
                  CustomSemanticsAction(label: l.previousScene): _prev,
                  CustomSemanticsAction(label: _paused ? l.play : l.pause):
                      _togglePause,
                },
                child: GestureDetector(
                  key: const ValueKey('reel-tap-area'),
                  behavior: HitTestBehavior.opaque,
                  // TikTok / Instagram Reels: a tap pauses or plays (the play sign below shows it).
                  onTap: _togglePause,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v.abs() < 200) return;
                    final forward = rtl ? v > 0 : v < 0;
                    forward ? _next() : _prev();
                  },
                  onLongPressStart: (_) => _setHeld(true),
                  onLongPressEnd: (_) => _setHeld(false),
                  child: _scenes.isEmpty
                      ? const SizedBox.shrink()
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: KeyedSubtree(
                            key: ValueKey('${reel.paperId}-$_index'),
                            child: Semantics(
                              container: true,
                              label: l.sceneOf(_index + 1, _scenes.length),
                              child: _inReelLanguage(
                                context,
                                buildScene(_scenes[_index], accent),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            // Bottom: caption (start side), action column (end side), thin progress line.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _footer(l, reel, accent),
            ),
            if (_finished) _swipePrompt(l, accent),
            // Paused: a big play sign in the middle, like TikTok (it does not take taps).
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _held || _paused ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Semantics(
                    liveRegion: _held || _paused,
                    label: _held || _paused ? l.paused : null,
                    child: Center(
                      child: Container(
                        key: const ValueKey('reel-paused'),
                        width: 76,
                        height: 76,
                        decoration: const BoxDecoration(
                          color: Colors.black45,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 56,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "🧪 AI  EN  Hot on alphaXiv #5": the line above the title (like the @name line on TikTok).
  Widget _badgeLine(AppLocalizations l, Reel reel, Color accent) {
    final badge = reel.upvotes != null
        ? '▲ ${reel.upvotes}'
        : reel.feedRank != null
        ? l.hotRank(reel.feedRank! + 1)
        : null;
    final badgeLabel = reel.upvotes != null ? l.upvotes(reel.upvotes!) : badge;
    // The reel is in English while the UI is another language (not translated yet): say so.
    final inEnglish = reel.lang != context.langCode;
    return LayoutBuilder(
      builder: (context, c) {
        // Too narrow for the text pill (small phone + big font): icon only, label for screen readers.
        final iconOnly = c.maxWidth < 200;
        final trackLabel =
            widget.badgeLabel ??
            (reel.isArxiv
                ? trackTitle(l, reel.track)
                : reel.sourceName ?? l.sourcePaper);
        return Row(
          children: [
            Semantics(
              label: iconOnly ? trackLabel : null,
              excludeSemantics: iconOnly,
              child: Text(reel.emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 6),
            // The topic pill may take up to 55% (a long name like the Arabic for "AI");
            // the rank text gets the rest.
            if (!iconOnly)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * 0.55),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    trackLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body(12, color: accent, weight: FontWeight.w700),
                  ),
                ),
              ),
            if (inEnglish) ...[
              const SizedBox(width: 6),
              _languageBadge(l, reel.lang),
            ],
            const SizedBox(width: 8),
            Expanded(
              child: iconOnly
                  ? const SizedBox.shrink()
                  : Semantics(
                      label: badgeLabel,
                      excludeSemantics: true,
                      child: Text(
                        badge ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: body(
                          12,
                          color: Colors.white70,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  /// "EN": this reel is shown in English (not translated into the UI language yet). Text plus a
  /// border, not colour alone; screen readers hear "Shown in English" in the UI language.
  /// (Any other reel language would show its own code; the server only ever falls back to English.)
  Widget _languageBadge(AppLocalizations l, String lang) {
    final label = lang == 'en' ? l.reelInEnglish : appLanguages[lang] ?? lang;
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Container(
          key: const ValueKey('reel-en-badge'),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white54),
          ),
          child: Text(
            lang.toUpperCase(),
            textDirection: TextDirection.ltr,
            style: body(11, color: Colors.white, weight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _bar(double v, Color accent) => SizedBox(
    height: 3,
    child: LinearProgressIndicator(
      value: v,
      minHeight: 3,
      backgroundColor: Colors.white24,
      valueColor: AlwaysStoppedAnimation(accent),
    ),
  );

  /// The thin line at the very bottom: one segment per scene (the current one fills up).
  Widget _progressLine(AppLocalizations l, Color accent) => Semantics(
    label: l.sceneOf(_index + 1, _scenes.length),
    excludeSemantics: true,
    child: Row(
      key: const ValueKey('reel-progress'),
      children: [
        for (var i = 0; i < _scenes.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: i < _index || _finished
                    ? _bar(1, accent)
                    : i == _index
                    ? AnimatedBuilder(
                        animation: _progress,
                        builder: (_, _) => _bar(_progress.value, accent),
                      )
                    : _bar(0, accent),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _footer(AppLocalizations l, Reel reel, Color accent) {
    final narrow = MediaQuery.sizeOf(context).width < 330;
    final side = narrow ? 10.0 : 16.0;
    return Container(
      padding: const EdgeInsets.only(top: 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xE60A0A0F)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(side, 0, 2, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _caption(l, reel, accent)),
                const SizedBox(width: 4),
                _rail(l, reel, accent),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(side, 0, side, 6),
            child: _progressLine(l, accent),
          ),
        ],
      ),
    );
  }

  /// Start side: topic line, title, authors, notice, "Read on arXiv".
  Widget _caption(AppLocalizations l, Reel reel, Color accent) {
    final source = reel.sourceName ?? l.sourcePaper;
    return Column(
      key: const ValueKey('reel-caption'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _badgeLine(l, reel, accent),
        const SizedBox(height: 6),
        Text(
          reel.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: directionOfLanguage(reel.lang),
          textAlign: uiStartAlign(context),
          style: display(17, height: 1.2),
        ),
        const SizedBox(height: 4),
        Text(
          _authorLine(l, reel),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Author names are written in Latin letters (arXiv), whatever the UI language.
          textDirection: TextDirection.ltr,
          textAlign: uiStartAlign(context),
          style: body(13, color: Colors.white60),
        ),
        if (reel.notice.isNotEmpty) ...[
          const SizedBox(height: 6),
          // Plain readable line (icon + text, not colour alone); read out as "Notice: …".
          Semantics(
            label: l.noticeLabel(reel.notice),
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Colors.white70,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    reel.notice,
                    style: body(11.5, color: Colors.white70, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        _readButton(
          Icons.menu_book_rounded,
          l.readOn(source),
          () => _open(reel.paperLink),
          accent,
        ),
      ],
    );
  }

  /// End side, bottom up like TikTok: like, discuss (alphaXiv), save, share, voice.
  Widget _rail(AppLocalizations l, Reel reel, Color accent) => Column(
    key: const ValueKey('reel-actions'),
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.auth != null) _heart(l, reel, accent),
      // alphaXiv only knows arXiv papers.
      if (reel.isArxiv)
        _iconAction(
          Icons.forum_rounded,
          l.discussOnAlphaxiv,
          () => _open(reel.alphaxivUrl),
          Colors.white,
        ),
      ValueListenableBuilder<Set<String>>(
        valueListenable: widget.saved,
        builder: (_, ids, _) {
          final on = ids.contains(reel.paperId);
          return _iconAction(
            on ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            on ? l.unsave : l.save,
            () => widget.saved.toggle(reel.paperId),
            on ? accent : Colors.white,
          );
        },
      ),
      _iconAction(Icons.ios_share_rounded, l.share, _share, Colors.white),
      ValueListenableBuilder<bool>(
        valueListenable: Voice.instance.enabled,
        builder: (_, on, _) => _iconAction(
          on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          on ? l.voiceOn : l.voiceOff,
          _toggleVoice,
          on ? Colors.white : Colors.white70,
        ),
      ),
    ],
  );

  /// Like button. Works signed out too (kept on the device; uploaded when the user signs in).
  /// The state shows in the icon shape (filled heart vs outline) and in the label, not by colour alone.
  Widget _heart(AppLocalizations l, Reel reel, Color accent) {
    final auth = widget.auth!;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final liked = auth.isLiked(reel.paperId);
        return _iconAction(
          liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          liked ? l.unlike : l.like,
          () => auth.toggleLike(reel.paperId),
          liked ? accent : Colors.white,
        );
      },
    );
  }

  /// "Read on arXiv": a pill sized to its text (it shrinks the text, never overflows).
  Widget _readButton(
    IconData icon,
    String label,
    VoidCallback onTap,
    Color accent,
  ) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Tooltip(
      message: label,
      child: Material(
        key: const ValueKey('reel-read'),
        color: accent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48), // tap target
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: Colors.black),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: body(
                          14,
                          color: Colors.black,
                          weight: FontWeight.w700,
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
  );

  Widget _iconAction(
    IconData icon,
    String tooltip,
    VoidCallback onTap,
    Color color,
  ) => LabelledIconButton(
    label: tooltip,
    onPressed: onTap,
    icon: Icon(
      icon,
      color: color,
      size: 32, // + the button's 8 px padding = a 48 px target
      shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
    ),
  );

  Widget _swipePrompt(AppLocalizations l, Color accent) => Positioned(
    left: 0,
    right: 0,
    bottom: 290, // above the caption and the action column
    child: IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: l.endOfReel,
        child: Column(
          children: [
            Icon(Icons.keyboard_arrow_up_rounded, color: accent, size: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l.swipeUp,
                textAlign: TextAlign.center,
                style: body(15, color: Colors.white70, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
