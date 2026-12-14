import 'package:material_ui/material_ui.dart';

import '../accounts/auth_state.dart';
import '../api/client.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../player/reel_keyboard.dart';
import '../player/reel_player.dart';
import '../theme/labelled_icon_button.dart';
import '../theme/theme.dart';
import 'saved_store.dart';

/// List of bookmarked reels. Tapping one opens it full screen.
class SavedScreen extends StatefulWidget {
  const SavedScreen({
    super.key,
    required this.api,
    required this.saved,
    this.auth,
  });
  final PaperApi api;
  final SavedStore saved;
  final AuthState? auth;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late final Future<List<Reel>> _reels = widget.api.reelsByIds(
    widget.saved.value,
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: inkBlack,
        title: Text(l.savedTitle, style: display(24)),
      ),
      body: FutureBuilder<List<Reel>>(
        future: _reels,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Center(
              child: Semantics(
                label: l.loadingReels,
                liveRegion: true,
                child: const CircularProgressIndicator(),
              ),
            );
          }
          return ValueListenableBuilder<Set<String>>(
            valueListenable: widget.saved,
            builder: (context, ids, _) {
              final reels = [
                for (final r in snap.data ?? const <Reel>[])
                  if (ids.contains(r.paperId)) r,
              ];
              if (reels.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l.savedEmpty,
                      textAlign: TextAlign.center,
                      style: body(16, color: Colors.white70),
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: reels.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _tile(context, reels[i]),
              );
            },
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, Reel r) {
    final l = context.l10n;
    final accent = accentFor(r.accent);
    return Semantics(
      button: true,
      label: l.openReel(r.title),
      excludeSemantics: true,
      child: Tooltip(
        message: l.openReel(r.title),
        child: Material(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ReelScreen(reel: r, saved: widget.saved, auth: widget.auth),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(r.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: directionOfLanguage(r.lang),
                          textAlign: uiStartAlign(context),
                          style: display(17, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${trackTitle(l, r.track).toUpperCase()} · ${r.published}',
                          style: body(
                            12,
                            color: Colors.white60,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One reel on its own screen (opened from Saved).
class ReelScreen extends StatefulWidget {
  const ReelScreen({
    super.key,
    required this.reel,
    required this.saved,
    this.auth,
    this.backLabel,
  });
  final Reel reel;
  final SavedStore saved;
  final AuthState? auth;

  /// The back button's label; default "Back to saved reels" in the UI language.
  final String? backLabel;

  @override
  State<ReelScreen> createState() => _ReelScreenState();
}

class _ReelScreenState extends State<ReelScreen> {
  final ReelController _ctl = ReelController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ReelKeyboard(
          controller: _ctl,
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LabelledIconButton(
                  label: widget.backLabel ?? context.l10n.backToSaved,
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: ReelPlayer(
                  reel: widget.reel,
                  active: true,
                  saved: widget.saved,
                  auth: widget.auth,
                  controller: _ctl,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
