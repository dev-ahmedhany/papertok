import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'reel_player.dart';

/// Keyboard shortcuts for a laptop / projector demo:
/// Left/Right = previous/next scene, Space = pause, Up/Down/PageUp/PageDown = previous/next reel.
class ReelKeyboard extends StatelessWidget {
  const ReelKeyboard({
    super.key,
    required this.controller,
    required this.child,
    this.onPrevReel,
    this.onNextReel,
  });
  final ReelController controller;
  final Widget child;
  final VoidCallback? onPrevReel;
  final VoidCallback? onNextReel;

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: (_, e) {
      if (e is KeyUpEvent) return KeyEventResult.ignored;
      final k = e.logicalKey;
      if (k == LogicalKeyboardKey.arrowRight) {
        controller.next?.call();
      } else if (k == LogicalKeyboardKey.arrowLeft) {
        controller.prev?.call();
      } else if (k == LogicalKeyboardKey.space) {
        controller.togglePause?.call();
      } else if (k == LogicalKeyboardKey.arrowDown ||
          k == LogicalKeyboardKey.pageDown) {
        onNextReel?.call();
      } else if (k == LogicalKeyboardKey.arrowUp ||
          k == LogicalKeyboardKey.pageUp) {
        onPrevReel?.call();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    },
    child: child,
  );
}
