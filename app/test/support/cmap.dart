import 'dart:io';
import 'dart:typed_data';

/// The Unicode code points a TrueType/OpenType font (or the first font of a .ttc collection) has
/// glyphs for, read from its `cmap` table (formats 4 and 12, which every modern font has).
class FontCoverage {
  FontCoverage._(this._chars);

  /// The covered code points (glyph id != 0).
  final Set<int> _chars;

  factory FontCoverage.file(String path) =>
      FontCoverage.bytes(File(path).readAsBytesSync());

  factory FontCoverage.bytes(Uint8List data) {
    final b = ByteData.sublistView(data);
    var font = 0;
    if (b.getUint32(0) == 0x74746366) {
      font = b.getUint32(12); // 'ttcf': the first font of the collection
    }
    final numTables = b.getUint16(font + 4);
    int? cmap;
    for (var i = 0; i < numTables; i++) {
      final rec = font + 12 + i * 16;
      if (b.getUint32(rec) == 0x636d6170) cmap = b.getUint32(rec + 8); // 'cmap'
    }
    if (cmap == null) throw FormatException('no cmap table');
    final chars = <int>{};
    final n = b.getUint16(cmap + 2);
    for (var i = 0; i < n; i++) {
      final rec = cmap + 4 + i * 8;
      final platform = b.getUint16(rec), encoding = b.getUint16(rec + 2);
      final unicode =
          platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
      if (!unicode) continue;
      final sub = cmap + b.getUint32(rec + 4);
      switch (b.getUint16(sub)) {
        case 4:
          chars.addAll(_format4(b, sub));
        case 12:
          final groups = b.getUint32(sub + 12);
          for (var g = 0; g < groups; g++) {
            final at = sub + 16 + g * 12;
            final start = b.getUint32(at), end = b.getUint32(at + 4);
            final glyph = b.getUint32(at + 8);
            for (var c = glyph == 0 ? start + 1 : start; c <= end; c++) {
              chars.add(c);
            }
          }
      }
    }
    return FontCoverage._(chars);
  }

  static List<int> _format4(ByteData b, int sub) {
    final segs = b.getUint16(sub + 6) ~/ 2;
    final ends = sub + 14, starts = ends + segs * 2 + 2;
    final deltas = starts + segs * 2, offsets = deltas + segs * 2;
    final out = <int>[];
    for (var s = 0; s < segs; s++) {
      final end = b.getUint16(ends + s * 2),
          start = b.getUint16(starts + s * 2);
      final delta = b.getUint16(deltas + s * 2);
      final ro = b.getUint16(offsets + s * 2);
      if (start == 0xFFFF) continue;
      for (var c = start; c <= end; c++) {
        int glyph;
        if (ro == 0) {
          glyph = (c + delta) & 0xFFFF;
        } else {
          final at = offsets + s * 2 + ro + (c - start) * 2;
          final g = b.getUint16(at);
          glyph = g == 0 ? 0 : (g + delta) & 0xFFFF;
        }
        if (glyph != 0) out.add(c);
      }
    }
    return out;
  }

  bool has(int codePoint) => _chars.contains(codePoint);
}
