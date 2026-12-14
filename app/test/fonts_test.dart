import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/l10n/l10n.dart';

import 'support/cmap.dart';
import 'support/script_fonts.dart';

/// No tofu in any language: every character of every UI string has a glyph in a font that will
/// draw it. Latin text is drawn by the bundled Space Grotesk (headings) and Inter (body); Arabic,
/// Devanagari, Chinese and Japanese by the platform's script fonts (Noto on Android and on the web;
/// tests use the machine's Noto fonts, see support/script_fonts.dart).
const latinLanguages = {'en', 'es', 'fr', 'pt', 'it', 'de'};

/// Characters that are only layout (no glyph needed): spaces, joiners, direction marks.
bool layoutOnly(int c) =>
    c == 0x20 ||
    c == 0x0A ||
    c == 0xA0 ||
    c == 0x202F ||
    (c >= 0x200B && c <= 0x200F) ||
    (c >= 0x2066 && c <= 0x2069);

Set<int> charsOf(String code) {
  final arb = jsonDecode(
    File('lib/l10n/app_$code.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in arb.entries)
      if (!key.startsWith('@') && value is String) ...value.runes,
  };
}

String show(Iterable<int> cs) => [
  for (final c in cs)
    '${String.fromCharCode(c)} U+${c.toRadixString(16).toUpperCase()}',
].join(', ');

void main() {
  final bundled = {
    for (final f in [
      'SpaceGrotesk-Bold',
      'SpaceGrotesk-Medium',
      'Inter-Regular',
      'Inter-Bold',
    ])
      f: FontCoverage.file('assets/google_fonts/$f.ttf'),
  };
  final scripts = {
    for (final MapEntry(key: family, value: path)
        in scriptFontRegularFiles().entries)
      family: FontCoverage.file(path),
  };

  for (final code in latinLanguages) {
    test(
      '$code: every character is in BOTH bundled fonts (no mixed fonts mid-word)',
      () {
        final missing = <String, List<int>>{};
        for (final c in charsOf(code)) {
          if (layoutOnly(c)) continue;
          for (final MapEntry(key: name, value: font) in bundled.entries) {
            if (!font.has(c)) (missing[name] ??= []).add(c);
          }
        }
        expect(
          missing.map((k, v) => MapEntry(k, show(v))),
          isEmpty,
          reason: 'characters a bundled font lacks',
        );
      },
    );
  }

  for (final MapEntry(key: family, value: codes)
      in scriptFontLanguages.entries) {
    for (final code in codes) {
      test('$code: every character is in the bundled fonts or $family', () {
        final font = scripts[family];
        if (font == null) {
          markTestSkipped(
            '$family is not installed (apt install fonts-noto-core fonts-noto-cjk)',
          );
          return;
        }
        final missing = [
          for (final c in charsOf(code))
            if (!layoutOnly(c) &&
                !font.has(c) &&
                !bundled.values.every((f) => f.has(c)))
              c,
        ];
        expect(show(missing), isEmpty);
      });
    }
  }

  test('the language list: every native name has its glyphs', () {
    if (scripts.length < scriptFontFiles.length) {
      markTestSkipped('script fonts are not installed');
      return;
    }
    final missing = [
      for (final name in appLanguages.values)
        for (final c in name.runes)
          if (!layoutOnly(c) &&
              !bundled.values.every((f) => f.has(c)) &&
              !scripts.values.any((f) => f.has(c)))
            c,
    ];
    expect(show(missing), isEmpty);
  });

  test('the parser reads the bundled fonts right', () {
    final inter = bundled['Inter-Regular']!;
    expect(inter.has('A'.runes.first), isTrue);
    expect(inter.has('ß'.runes.first), isTrue);
    expect(inter.has('م'.runes.first), isFalse);
    expect(inter.has(0xE000), isFalse);
  });
}
