import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The ARB files: every language has every key of English, with the same placeholders and the
/// same plural/select structure; the rules the owner set hold in every language.
Map<String, dynamic> arb(String code) =>
    jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
        as Map<String, dynamic>;

List<String> messages(Map<String, dynamic> a) => [
  for (final k in a.keys)
    if (!k.startsWith('@')) k,
];

/// The argument names used in an ICU message: {name} and the {name, plural|select, ...} heads.
/// A one-word select branch (`up{gestiegen}`) follows its selector directly: not an argument.
Set<String> argsOf(String msg) => {
  for (final m in RegExp(r'(?<![A-Za-z0-9_=])\{(\w+)\}').allMatches(msg))
    m.group(1)!,
  for (final m in RegExp(r'\{(\w+)\s*,\s*(?:plural|select)').allMatches(msg))
    m.group(1)!,
};

/// The branches of the first plural/select in [msg]: selector -> text.
Map<String, String> branchesOf(String msg, String kind) {
  final head = RegExp(r'\{(\w+)\s*,\s*' + kind + r'\s*,').firstMatch(msg);
  if (head == null) return const {};
  var i = head.end, depth = 1;
  while (i < msg.length && depth > 0) {
    if (msg[i] == '{') depth++;
    if (msg[i] == '}') depth--;
    i++;
  }
  final body = msg.substring(head.end, i - 1);
  final out = <String, String>{};
  var j = 0;
  while (j < body.length) {
    final sel = RegExp(r'\s*(=?\w+)\s*\{').matchAsPrefix(body, j);
    if (sel == null) break;
    var k = sel.end, d = 1;
    while (k < body.length && d > 0) {
      if (body[k] == '{') d++;
      if (body[k] == '}') d--;
      k++;
    }
    out[sel.group(1)!] = body.substring(sel.end, k - 1);
    j = k;
  }
  return out;
}

/// The words the store listings use for "reels" (coordinator, wave 9).
const reelWord = {
  'ar': ['مقط', 'مقاط'], // مقطع، المقاطع، مقاطع
  'zh': ['短片'],
  'ja': ['リール'],
  'hi': ['रील'],
  'it': ['reel'],
  'es': ['reel'],
  'fr': ['reel'],
  'pt': ['reel'],
  'de': ['reel'],
};

void main() {
  final en = arb('en');
  final keys = messages(en);

  test('the ten languages, with English as the template', () {
    expect(appLanguages.keys, [
      'en',
      'es',
      'fr',
      'pt',
      'it',
      'de',
      'hi',
      'ja',
      'zh',
      'ar',
    ]);
    expect(
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
      appLanguages.keys.toSet(),
    );
    expect(keys.length, greaterThan(300));
    for (final k in keys) {
      expect(en['@$k'], isA<Map>(), reason: '$k has no @$k description');
      expect(
        ((en['@$k'] as Map)['description'] as String? ?? '').trim(),
        isNotEmpty,
        reason: '$k has no description for translators',
      );
    }
  });

  for (final code in appLanguages.keys.where((c) => c != 'en')) {
    group('app_$code.arb', () {
      final tr = arb(code);

      test('has exactly the English keys', () {
        expect(tr['@@locale'], code);
        expect(messages(tr).toSet(), keys.toSet());
      });

      test('every message has the same placeholders and ICU structure', () {
        for (final k in keys) {
          final e = en[k] as String, t = tr[k] as String;
          expect(t.trim(), isNotEmpty, reason: '$code $k is empty');
          expect(argsOf(t), argsOf(e), reason: '$code $k placeholders');
          for (final kind in ['plural', 'select']) {
            final eb = branchesOf(e, kind), tb = branchesOf(t, kind);
            expect(tb.isEmpty, eb.isEmpty, reason: '$code $k $kind');
            if (tb.isEmpty) continue;
            expect(tb.keys, contains('other'), reason: '$code $k other');
            if (kind == 'select') {
              expect(tb.keys.toSet(), eb.keys.toSet(), reason: '$code $k');
            } else {
              for (final MapEntry(:key, :value) in tb.entries) {
                // `=1{}` IS the "one" slot (21, 31... in some languages): never a literal number.
                expect(
                  value.replaceAll(RegExp(r'\{\w+\}'), ''),
                  isNot(matches(RegExp('[0-9]'))),
                  reason: '$code $k: branch $key has a literal digit',
                );
              }
            }
          }
        }
      });

      test('owner rules: PaperReels, English digits, the reels word', () {
        for (final k in keys) {
          final e = en[k] as String, t = tr[k] as String;
          if (e.contains('PaperReels')) {
            expect(t, contains('PaperReels'), reason: '$code $k');
          }
          expect(
            t,
            isNot(matches(RegExp('[٠-٩۰-۹०-९]'))),
            reason: '$code $k: numbers stay in English digits',
          );
          expect(t.toLowerCase(), isNot(contains('tiktok')));
          final plain = e.replaceAll('PaperReels', '');
          if (RegExp(r'\breels?\b', caseSensitive: false).hasMatch(plain)) {
            final text = t.replaceAll('PaperReels', '').toLowerCase();
            expect(
              reelWord[code]!.any(text.contains),
              isTrue,
              reason: '$code $k: "reels" is ${reelWord[code]} (store listings)',
            );
          }
        }
      });
    });
  }

  group('device locale -> UI language', () {
    test('a supported language wins, whatever its region or script', () {
      expect(resolveAppLocale([const Locale('pt', 'PT')]), const Locale('pt'));
      expect(resolveAppLocale([const Locale('pt', 'BR')]), const Locale('pt'));
      expect(
        resolveAppLocale([
          const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
            countryCode: 'TW',
          ),
        ]),
        const Locale('zh'),
      );
      expect(resolveAppLocale([const Locale('ar', 'EG')]), const Locale('ar'));
      expect(resolveAppLocale([const Locale('fr', 'CA')]), const Locale('fr'));
    });

    test('unsupported -> the next preferred language, else English', () {
      expect(
        resolveAppLocale([const Locale('ru'), const Locale('de')]),
        const Locale('de'),
      );
      expect(resolveAppLocale([const Locale('ru')]), const Locale('en'));
      expect(resolveAppLocale(const []), const Locale('en'));
      expect(resolveAppLocale(null), const Locale('en'));
    });
  });

  group('LanguageController', () {
    test(
      'follows the device until a language is picked; the pick is stored',
      () async {
        SharedPreferences.setMockInitialValues({});
        final c = LanguageController();
        await c.load();
        expect(c.value, isNull);
        await c.select('ja');
        expect(c.value, 'ja');
        final p = await SharedPreferences.getInstance();
        expect(p.getString(LanguageController.prefsKey), 'ja');
        final again = LanguageController();
        await again.load();
        expect(again.value, 'ja');
      },
    );

    test('an unknown stored or picked code is ignored', () async {
      SharedPreferences.setMockInitialValues({
        LanguageController.prefsKey: 'xx',
      });
      final c = LanguageController();
      await c.load();
      expect(c.value, isNull);
      await c.select('ru');
      expect(c.value, isNull);
    });
  });

  test(
    'known tracks and archives use our words; unknown ids the server name',
    () {
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(trackTitle(ar, 'robotics'), ar.trackRobotics);
      expect(trackTitle(ar, 'quantum', 'Quantum'), 'Quantum');
      expect(trackTitle(ar, 'quantum'), 'quantum');
      expect(archiveTitle(ar, 'q-bio'), ar.archiveQBio);
      expect(archiveTitle(ar, 'nlin', 'Nonlinear'), 'Nonlinear');
    },
  );

  test('right-to-left only for Arabic text', () {
    for (final code in appLanguages.keys) {
      expect(
        directionOfLanguage(code),
        code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    }
  });
}
