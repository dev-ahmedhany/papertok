# Rules for the agent
- Read SPEC.md first. It is the contract.
- Only the packages listed in SPEC.md. Ask before adding any other.
- Import package:material_ui/material_ui.dart, not package:flutter/material.dart (deprecated in Flutter 3.50).
- Keep files small and readable: lib/api, lib/feed, lib/player, lib/scenes.
- Widget tests with flutter_animate: use bounded tester.pump(Duration) calls, never pumpAndSettle on a
  repeating animation, and end every animated test with:
      await tester.pumpWidget(const SizedBox());       // unmount
      await tester.pump(const Duration(seconds: 10));  // flush flutter_animate timers
- Before you say "done": run `flutter analyze` and `flutter test`, fix everything, and paste the output.
- Never print or commit secrets.
