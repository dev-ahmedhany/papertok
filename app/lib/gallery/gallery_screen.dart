import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../scenes/scene_view.dart';
import '../theme/theme.dart';
import 'fallback.dart';

/// Workshop / QA tool, opened at /gallery (not linked from the app).
/// Plays every catalog scene from its sample next to its fallback rendering.
/// The data is app/assets/catalog/gallery.json, made by `python3 tool/sync_gallery.py`.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    this.assetPath = 'assets/catalog/gallery.json',
  });
  final String assetPath;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  late final Future<List<dynamic>> _families = rootBundle
      .loadString(widget.assetPath)
      .then((s) => (jsonDecode(s) as Map<String, dynamic>)['families'] as List);

  double _textScale = 1.0;
  bool _reduceMotion = false;
  int _replay = 0; // bumping it restarts every animation

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: inkBlack,
      appBar: AppBar(
        backgroundColor: inkSoft,
        title: const Text('Scene gallery'),
        actions: [
          IconButton(
            tooltip: 'Replay all',
            icon: const Icon(Icons.replay),
            onPressed: () => setState(() => _replay++),
          ),
        ],
      ),
      body: Column(
        children: [
          _controls(),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _families,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Text('Could not load the catalog: ${snap.error}'),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final f in snap.data!)
                      ..._family(f as Map<String, dynamic>),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls() => Material(
    color: inkSoft,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 24,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Text scale'),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(value: 1.0, label: Text('1.0')),
              ButtonSegment(value: 2.0, label: Text('2.0')),
            ],
            selected: {_textScale},
            onSelectionChanged: (v) => setState(() {
              _textScale = v.first;
              _replay++;
            }),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Reduced motion'),
              Switch(
                value: _reduceMotion,
                onChanged: (v) => setState(() {
                  _reduceMotion = v;
                  _replay++;
                }),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  List<Widget> _family(Map<String, dynamic> family) {
    final scenes = (family['scenes'] as List).cast<Map<String, dynamic>>();
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          '${family['family']} · ${scenes.length} scene${scenes.length == 1 ? '' : 's'}'
              .toUpperCase(),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final s in scenes) _sceneRow(s),
    ];
  }

  Widget _sceneRow(Map<String, dynamic> entry) {
    final samples = (entry['samples'] as Map<String, dynamic>)
        .cast<String, Map<String, dynamic>>();
    final fallback = entry['fallback'] as Map<String, dynamic>?;
    return Card(
      key: ValueKey('gallery-${entry['type']}'),
      color: inkSoft,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${entry['type']}  ·  level ${entry['level']}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (entry['summary'] != null) Text('${entry['summary']}'),
            const SizedBox(height: 8),
            for (final v in samples.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _phone(
                      v.key == 'sample' ? 'Scene' : 'Scene (max length)',
                      v.value,
                    ),
                    _phone(
                      'Fallback',
                      fallback == null
                          ? null
                          : renderFallback(
                              fallback,
                              v.value,
                              maxLengths: level0Max,
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// One 360x640 phone-sized preview with the chosen text scale and motion setting.
  Widget _phone(String label, Map<String, dynamic>? json) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Container(
          width: 360,
          height: 640,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: inkBlack,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: json == null
              ? const Center(
                  child: Text(
                    'No fallback (level 0:\nevery app version draws it)',
                    textAlign: TextAlign.center,
                  ),
                )
              : MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(_textScale),
                    disableAnimations: _reduceMotion,
                  ),
                  // A new key restarts the scene's animations.
                  child: KeyedSubtree(
                    key: ValueKey('$label-$_replay-${json.hashCode}'),
                    child: buildScene(
                      Scene.fromJson(json),
                      accentFor('violet'),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
