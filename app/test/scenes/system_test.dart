import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/l10n/app_localizations_en.dart';
import 'package:papertok/scenes/families/system.dart';
import 'package:papertok/scenes/catalog.g.dart';
import 'package:papertok/scenes/scene_view.dart';
import 'package:papertok/scenes/system/update_required_scene.dart';
import 'package:papertok/update/update_action.dart';

import '../support/scene_harness.dart';

Scene scene() => Scene.fromJson({
  'type': 'update_required',
  'ms': 5000,
  'title': 'Update PaperReels',
  'text': 'This reel needs the latest version of the app.',
  'caption': 'This reel needs the latest version of PaperReels.',
});

/// The system family: update_required through the shared harness, plus the button.
void main() {
  for (final type in systemScenes.keys) {
    group(type, () {
      SceneHarness.run(type);
    });
  }

  test('update_required is registered and is the newest level (3)', () {
    expect(sceneRegistry.containsKey('update_required'), isTrue);
    expect(kSceneTypeLevel['update_required'], 3);
    expect(kSceneLevel, 3);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('the Update button opens the ${platform.name} store page', (
      tester,
    ) async {
      final opened = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateRequiredScene(
              scene: scene(),
              accent: Colors.purple,
              platform: platform,
              open: (u) async => opened.add(u),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      expect(opened, [defaultStoreUrl(platform)]);
      expect(
        opened.single,
        platform == TargetPlatform.iOS
            ? contains('apps.apple.com/app/id6845496455')
            : contains('id=com.zadcode.paperreels'),
      );
    });
  }

  testWidgets('screen readers get the message and a labelled button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: buildScene(scene(), Colors.purple))),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.bySemanticsLabel(RegExp('Update PaperReels. This reel needs')),
      findsOneWidget,
    );
    expect(find.text(updateLabel(AppLocalizationsEn())), findsOneWidget);
    semantics.dispose();
  });
}
