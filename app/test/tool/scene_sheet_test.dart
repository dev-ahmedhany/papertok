// Screenshot sheets of a scene family — no web build, no browser, runs in ~1 minute.
//
//   tool/scene_sheet.sh story            # -> ~/coord/wave6-shots/story/story-text1.0.png and -text2.0.png
//
// It draws every sample (and max sample) of the family's catalog types in a grid of 360x640 phones,
// with the real fonts (Space Grotesk, Inter, Roboto, Material icons), then saves the grid as PNG.
// Without SHEET_FAMILY this file does nothing, so the normal test run skips it.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/scenes/scene_view.dart';
import 'package:papertok/theme/theme.dart';

import '../support/scene_harness.dart';



/// Registers a font file under every family name google_fonts will ask for.
Future<void> _loadFont(String family, File file) async {
  final bytes = file.readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final material = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await _loadFont('MaterialIcons', File('$material/MaterialIcons-Regular.otf'));
  await _loadFont('Roboto', File('$material/Roboto-Regular.ttf'));
  final emoji = File('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf');
  if (emoji.existsSync()) await _loadFont('NotoColorEmoji', emoji); // optional: emoji instead of boxes
  final cache = '${Platform.environment['HOME']}/.cache/papertok-fonts';
  for (final entry in {
    'SpaceGrotesk': '$cache/SpaceGrotesk%5Bwght%5D.ttf',
    'Inter': '$cache/Inter%5Bopsz%2Cwght%5D.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) {
      fail(
        'Missing ${entry.value}. Download SpaceGrotesk[wght].ttf and Inter[opsz,wght].ttf '
        'from github.com/google/fonts (ofl/spacegrotesk, ofl/inter) into $cache, '
        'keeping the %5B...%5D names.',
      );
    }
    // google_fonts asks for "<Family>_<weight>" (w400 is "regular").
    for (final v in ['100', '200', '300', 'regular', '500', '600', '700', '800', '900', 'italic']) {
      await _loadFont('${entry.key}_$v', file);
    }
  }
}

final _family = Platform.environment['SHEET_FAMILY'];
// SHEET_LOCALE=ar draws the scenes' own labels in that UI language (Arabic right to left).
final _locale = Platform.environment['SHEET_LOCALE'];

void main() {
  final family = _family;
  if (family == null) return;

  final out =
      Platform.environment['SHEET_OUT'] ??
      '${Platform.environment['HOME']}/coord/wave6-shots/$family';

  testWidgets('screenshot sheets for family "$family"', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false; // the fonts below are loaded from disk
    await tester.runAsync(_loadFonts);
    final types = [
      for (final s
          in (jsonDecode(File('../catalog/scenes/$family.json').readAsStringSync())
                  as Map<String, dynamic>)['scenes']
              as List)
        (s as Map<String, dynamic>)['type'] as String,
    ];
    expect(types, isNotEmpty, reason: 'no types in catalog/scenes/$family.json yet');
    Directory(out).createSync(recursive: true);

    // SHEET_SIZE=280x560 draws smaller phones; each PNG holds one page (2 rows) so it can be looked at.
    final size = (Platform.environment['SHEET_SIZE'] ?? '360x640').split('x');
    final pw = double.parse(size[0]), ph = double.parse(size[1]);
    final cols = pw < 300 ? 5 : 4;
    const rowsPerPage = 2;
    final scales = (Platform.environment['SHEET_SCALES'] ?? '1.0,2.0')
        .split(',')
        .map(double.parse);
    for (final scale in scales) {
      final cells = <Widget>[];
      for (final type in types) {
        final samples = SceneHarness.samples(type);
        for (var n = 0; n < samples.length; n++) {
          cells.add(_cell('$type${n == 0 ? '' : ' (max)'}', samples[n], scale, pw, ph));
        }
      }
      final perPage = cols * rowsPerPage;
      final pages = (cells.length / perPage).ceil();
      for (var page = 0; page < pages; page++) {
        final slice = cells.skip(page * perPage).take(perPage).toList();
        final rows = (slice.length / cols).ceil();
        final key = GlobalKey();
        final width = cols * (pw + 20);
        final height = rows * (ph + 50);
        tester.view.physicalSize = Size(width, height);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: _locale == null ? null : Locale(_locale!),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            // a phone has emoji and Greek fallback fonts; the test machine needs them named
            theme: ThemeData(fontFamilyFallback: const ['NotoColorEmoji', 'Roboto']),
            home: RepaintBoundary(
              key: key,
              child: Container(
                color: const Color(0xFF202028),
                child: Wrap(children: slice),
              ),
            ),
          ),
        );
        // Let every entrance animation finish (and the "reveal when the voice ends" timers fire).
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final file = File(
          '$out/$family${_locale == null ? '' : '-$_locale'}-${pw.toInt()}x${ph.toInt()}-text${scale.toStringAsFixed(1)}-p${page + 1}.png',
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          file.writeAsBytesSync(png!.buffer.asUint8List());
        });
        // ignore: avoid_print
        print('wrote ${file.path}  (${slice.length} phones, text scale $scale)');
        await tester.pumpWidget(const SizedBox()); // unmount: stops animation timers
        await tester.pump(const Duration(seconds: 5));
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Widget _cell(String label, Map<String, dynamic> sample, double scale, double pw, double ph) {
  return SizedBox(
    width: pw + 20,
    height: ph + 50,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 30,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 18, fontFamily: 'Roboto', decoration: TextDecoration.none),
            ),
          ),
          Container(
            width: pw,
            height: ph - 20,
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(color: Color(0xFF0A0A0F)),
            child: MediaQuery(
              data: MediaQueryData(
                size: Size(pw, ph - 20),
                textScaler: TextScaler.linear(scale),
              ),
              child: Material(
                color: Colors.transparent,
                child: buildScene(Scene.fromJson(sample), accentColors['violet']!),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
