import 'dart:io';

import 'package:flutter/services.dart';

/// Real fonts for the scripts the bundled Latin fonts (Space Grotesk, Inter) do not cover. In the
/// app the platform supplies them (Android, iOS, the web engine's Noto fallback); `flutter test`
/// has no platform fallback, so they are taken from the machine's Noto fonts
/// (Debian/Ubuntu: `apt install fonts-noto-core fonts-noto-cjk`; or a folder in
/// PAPERREELS_TEST_FONTS). The family name -> its files, regular first.
const scriptFontFiles = {
  'Noto Sans Arabic': ['NotoSansArabic-Regular.ttf', 'NotoSansArabic-Bold.ttf'],
  'Noto Sans Devanagari': [
    'NotoSansDevanagari-Regular.ttf',
    'NotoSansDevanagari-Bold.ttf',
  ],
  // One collection covers Japanese and Simplified Chinese (all CJK ideographs, kana).
  'Noto Sans CJK': ['NotoSansCJK-Regular.ttc', 'NotoSansCJK-Bold.ttc'],
};

/// The language codes each family is needed for.
const scriptFontLanguages = {
  'Noto Sans Arabic': ['ar'],
  'Noto Sans Devanagari': ['hi'],
  'Noto Sans CJK': ['ja', 'zh'],
};

/// The families that were found and registered (empty on a machine without Noto fonts).
final Set<String> loadedScriptFonts = {};

Map<String, String> _index() {
  // PAPERREELS_NO_SCRIPT_FONTS=1: behave like a machine without Noto fonts (a bare CI runner).
  if (Platform.environment['PAPERREELS_NO_SCRIPT_FONTS'] == '1') return const {};
  final home = Platform.environment['HOME'] ?? '';
  final dirs = [
    ...?Platform.environment['PAPERREELS_TEST_FONTS']?.split(':'),
    '/usr/share/fonts',
    '/usr/local/share/fonts',
    '$home/.local/share/fonts',
    '$home/.fonts',
  ];
  final found = <String, String>{};
  for (final d in dirs) {
    final dir = Directory(d);
    if (d.isEmpty || !dir.existsSync()) continue;
    for (final f in dir.listSync(recursive: true, followLinks: true)) {
      if (f is File) {
        found.putIfAbsent(f.uri.pathSegments.last, () => f.path);
      }
    }
  }
  return found;
}

/// Material's own text (dialogs, buttons) asks for Roboto, which tests do not have: the test font
/// would stand in, and it has box glyphs for some CJK characters that win over the fallback. The
/// bundled Inter is registered as Roboto, so that text is drawn with real glyphs too.
Future<void> _loadRoboto() async {
  final loader = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final f = File('assets/google_fonts/Inter-$w.ttf');
    if (f.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await loader.load();
}

/// family -> the path of its regular file, for the families found on this machine.
Map<String, String> scriptFontRegularFiles() {
  final files = _index();
  return {
    for (final MapEntry(key: family, value: names) in scriptFontFiles.entries)
      if (files[names.first] != null) family: files[names.first]!,
  };
}

/// Registers every script family whose regular file exists; returns the registered names.
Future<List<String>> loadScriptFonts() async {
  await _loadRoboto();
  final files = _index();
  for (final MapEntry(key: family, value: names) in scriptFontFiles.entries) {
    final paths = [
      for (final n in names)
        if (files[n] != null) files[n]!,
    ];
    if (paths.isEmpty || files[names.first] == null) continue;
    final loader = FontLoader(family);
    for (final p in paths) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
      );
    }
    await loader.load();
    loadedScriptFonts.add(family);
  }
  return [
    for (final f in scriptFontFiles.keys)
      if (loadedScriptFonts.contains(f)) f,
  ];
}
