import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../api/client.dart';
import '../api/models.dart';
import '../player/reel_player.dart';
import '../theme/theme.dart';
import 'saved_store.dart';

/// Full-screen vertical PageView of reels, with feed tabs and track chips on top.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, this.api});
  final PaperApi? api;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late final PaperApi _api = widget.api ?? PaperApi();
  final SavedStore _saved = SavedStore();
  PageController _pages = PageController();

  String _feed = 'hot';
  String? _track;
  List<Reel> _reels = [];
  int? _next;
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _saved.load();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _reels = [];
      _page = 0;
    });
    final page = await _api.feed(_feed, track: _track);
    if (!mounted) return;
    _pages.dispose();
    _pages = PageController();
    setState(() {
      _reels = page.items;
      _next = page.nextCursor;
      _loading = false;
    });
  }

  Future<void> _more() async {
    if (_next == null || _loadingMore) return;
    _loadingMore = true;
    final page = await _api.feed(_feed, track: _track, cursor: _next!);
    if (!mounted) return;
    setState(() {
      _reels = [..._reels, ...page.items];
      _next = page.nextCursor;
    });
    _loadingMore = false;
  }

  @override
  void dispose() {
    _pages.dispose();
    _saved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _tabs(),
          _chips(),
          if (_api.offline)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('Offline demo — showing sample reels', style: body(12, color: Colors.white54)),
            ),
          Expanded(child: _content()),
        ]),
      ),
    );
  }

  Widget _tabs() => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final f in defaultFeeds)
            Semantics(
              button: true,
              selected: f.id == _feed,
              label: f.subtitle,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  if (f.id == _feed) return;
                  _feed = f.id;
                  _reload();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(f.title, style: display(20, color: f.id == _feed ? Colors.white : Colors.white38)),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: f.id == _feed ? 24 : 0,
                      height: 3,
                      decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(2)),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      );

  Widget _chips() => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          children: [
            _chip('For you', null),
            for (final t in defaultTracks) _chip(t.title, t.id),
          ],
        ),
      );

  Widget _chip(String label, String? id) {
    final on = _track == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (on) return;
            _track = id;
            _reload();
          },
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: on ? Colors.white : Colors.white10, borderRadius: BorderRadius.circular(20)),
            child: Text(label, style: body(13, color: on ? Colors.black : Colors.white70, weight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_reels.isEmpty) {
      return Center(child: Text('No reels here yet.', style: body(16, color: Colors.white60)));
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad}),
      child: PageView.builder(
        controller: _pages,
        scrollDirection: Axis.vertical,
        itemCount: _reels.length,
        onPageChanged: (i) {
          setState(() => _page = i);
          if (i >= _reels.length - 3) _more();
        },
        itemBuilder: (_, i) => ReelPlayer(key: ValueKey('${_feed}_${_track}_${_reels[i].paperId}'), reel: _reels[i], active: i == _page, saved: _saved),
      ),
    );
  }
}
