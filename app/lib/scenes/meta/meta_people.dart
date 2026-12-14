import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/models.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'meta_common.dart';

/// Who wrote it: a short list of names.
class AuthorsScene extends SceneBase {
  const AuthorsScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final names = metaStrs(scene, 'names');
    final team = scene.str('team');
    // Names slide in from the reading start side.
    final from = Directionality.of(context) == TextDirection.rtl ? 0.1 : -0.1;
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: names.join(', '),
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < names.length; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: animateIn(
                  context,
                  MetaText(
                    names[i],
                    style: display(
                      metaSz(context, i == 0 ? 30 : 24),
                      color: i == 0
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  [
                    FadeEffect(duration: 400.ms),
                    SlideEffect(
                      begin: Offset(from, 0),
                      end: Offset.zero,
                      duration: 400.ms,
                    ),
                  ],
                  delay: (200 * i).ms,
                ),
              ),
            if (team.isNotEmpty) ...[
              const SizedBox(height: 16),
              MetaText(
                team,
                style: body(metaSz(context, 17), color: metaTextAccent(accent)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Where it was published, and what kind of review it had (the kind is written out, never just a colour).
class VenueScene extends SceneBase {
  const VenueScene({super.key, required super.scene, required super.accent});

  /// The kind of review, written out (an unknown kind is shown as the server sent it).
  static String kindText(AppLocalizations l, String kind) => switch (kind) {
    'peer_reviewed' => l.metaVenuePeerReviewed,
    'preprint' => l.metaVenuePreprint,
    'conference' => l.metaVenueConference,
    'thesis' => l.metaVenueThesis,
    _ => kind,
  };

  @override
  Widget build(BuildContext context) {
    final name = scene.str('name');
    final kind = kindText(context.l10n, scene.str('kind'));
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$name. $kind',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(name, style: display(metaSz(context, 26))),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('●', style: body(16, color: metaTextAccent(accent))),
                const SizedBox(width: 8),
                Expanded(
                  child: MetaText(
                    kind,
                    style: body(
                      17,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A link to the paper's code. Tapping opens it in the system browser.
class CodeLinkScene extends SceneBase {
  const CodeLinkScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final url = scene.str('url');
    final label = scene.str('label');
    return _LinkFrame(
      scene: scene,
      accent: accent,
      url: url,
      label: label,
      symbol: '</>',
    );
  }
}

/// The full paper as a PDF.
class ReadPdfScene extends SceneBase {
  const ReadPdfScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final url = scene.str('url');
    final label = scene.str('label');
    return _LinkFrame(
      scene: scene,
      accent: accent,
      url: url,
      label: label,
      symbol: 'PDF',
      note: scene.str('note'),
    );
  }
}

class _LinkFrame extends StatelessWidget {
  const _LinkFrame({
    required this.scene,
    required this.accent,
    required this.url,
    required this.label,
    required this.symbol,
    this.note = '',
  });

  final Scene scene;
  final Color accent;
  final String url;
  final String label;
  final String symbol;
  final String note;

  @override
  Widget build(BuildContext context) => MetaFrame(
    scene: scene,
    accent: accent,
    interactive: true,
    summary: '$label. $url',
    child: Semantics(
      button: true,
      label: context.l10n.metaLinkLabel(label),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: url.isEmpty
              ? null
              : () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
          child: MetaCard(
            accent: accent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    symbol,
                    style: display(
                      metaSz(context, 18),
                      color: metaTextAccent(accent),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MetaText(label, style: display(20)),
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        MetaText(
                          note,
                          style: body(
                            16,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      MetaText(
                        context.l10n.metaOpensInBrowser,
                        style: body(
                          15,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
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

/// The paper's dataset: its name, its size (from the abstract) and how to get it.
class DatasetScene extends SceneBase {
  const DatasetScene({super.key, required super.scene, required super.accent});

  /// How to get the data, written out (an unknown value is shown as the server sent it).
  static String accessText(AppLocalizations l, String access) =>
      switch (access) {
        'public' => l.metaDatasetPublic,
        'on_request' => l.metaDatasetOnRequest,
        'private' => l.metaDatasetPrivate,
        _ => access,
      };

  @override
  Widget build(BuildContext context) {
    final size = scene.str('size');
    final access = accessText(context.l10n, scene.str('access'));
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '${scene.str('name')}. $size. $access',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(scene.str('name'), style: display(metaSz(context, 26))),
            if (size.isNotEmpty) ...[
              const SizedBox(height: 10),
              MetaText(size, style: display(22, color: accent)),
            ],
            const SizedBox(height: 10),
            MetaText(
              access,
              style: body(16, color: Colors.white.withValues(alpha: 0.85)),
            ),
          ],
        ),
      ),
    );
  }
}
