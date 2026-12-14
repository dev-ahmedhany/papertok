import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A moving wave of the named shape on labelled axes; frequency and amplitude are written out.
class WaveScene extends SceneBase {
  const WaveScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final shape = scene.str('shape');
    final f = scene.data['frequency'] == null
        ? null
        : fmtNum(scene.data['frequency']);
    final a = scene.data['amplitude'] == null
        ? null
        : fmtNum(scene.data['amplitude']);
    final unit = scene.str('unit');
    final l = context.l10n;
    // the painted labels, e.g. "frequency 50 Hz" (also part of what a screen reader hears)
    final freq = f == null
        ? null
        : l.sciFrequency(unit.isEmpty ? f : '$f $unit');
    final amp = a == null ? null : l.sciAmplitude(a);
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.5,
      loop: true,
      summary: [waveName(l, shape), ?freq, ?amp].join(', '),
      painter: (t, loop) => _WavePainter(t, loop, accent, shape, freq, amp),
    );
  }
}

/// What a screen reader calls the wave (unknown shapes: just "Wave").
String waveName(AppLocalizations l, String shape) => switch (shape) {
  'sine' => l.sciWaveSine,
  'square' => l.sciWaveSquare,
  'sawtooth' => l.sciWaveSawtooth,
  'pulse' => l.sciWavePulse,
  'decay' => l.sciWaveDecay,
  'chirp' => l.sciWaveChirp,
  _ => l.sciWaveOther,
};

class _WavePainter extends SciencePainter {
  _WavePainter(
    super.t,
    super.loop,
    super.accent,
    this.shape,
    this.freq,
    this.amp,
  );
  final String shape;

  /// Localized labels ("frequency 50 Hz", "amplitude 2"); null when the scene has no such value.
  final String? freq, amp;

  double v(double x) {
    final u = x - x.floorToDouble(); // 0..1 within a cycle
    return switch (shape) {
      'square' => u < 0.5 ? 1.0 : -1.0,
      'sawtooth' => 2 * u - 1,
      'pulse' => u < 0.12 ? 1.0 : -0.15,
      'decay' => math.exp(-x * 0.55) * math.sin(2 * math.pi * x),
      'chirp' => math.sin(2 * math.pi * (x * 0.6 + 0.12 * x * x)),
      _ => math.sin(2 * math.pi * x),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final left = 18.0,
        right = size.width - 18,
        mid = size.height * 0.46,
        amplitude = size.height * 0.3;
    final axis = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(left, mid), Offset(right, mid), axis);
    canvas.drawLine(
      Offset(left, mid - amplitude - 12),
      Offset(left, mid + amplitude + 12),
      axis,
    );
    const cycles = 3.0;
    final path = Path();
    final shift = loop; // one cycle of drift per loop
    final n = 240;
    for (var i = 0; i <= n; i++) {
      final f = i / n;
      if (f > t) break;
      final x = f * cycles - shift;
      final y =
          mid -
          amplitude * v(shape == 'decay' || shape == 'chirp' ? f * cycles : x);
      final p = Offset(left + (right - left) * f, y);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final amp = this.amp, freq = this.freq;
    if (amp != null && t >= 0.9) {
      final top = Offset(left + 16, mid - amplitude);
      final p = Paint()
        ..color = Colors.white
        ..strokeWidth = 2;
      canvas.drawLine(top, Offset(left + 16, mid), p);
      canvas.drawLine(top + const Offset(-5, 0), top + const Offset(5, 0), p);
      paintText(
        canvas,
        amp,
        Offset(left + 26, mid - amplitude / 2),
        size: 14,
        align: TextAlign.left,
        maxWidth: 120,
        weight: FontWeight.w700,
        chip: true,
      );
    }
    if (freq != null && t >= 0.9) {
      paintText(
        canvas,
        freq,
        Offset(size.width / 2, size.height * 0.93),
        size: 16,
        maxWidth: size.width - 30,
        weight: FontWeight.w700,
      );
    }
  }
}
