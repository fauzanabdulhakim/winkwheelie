import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/environment_state.dart';

/// Sub-renderer internal untuk efek partikel cuaca aktif (Hujan, Angin, Salju, Badai Pasir, & Kilat).
class WeatherFxRenderer {
  WeatherFxRenderer({Random? random}) : _random = random ?? Random();

  final Random _random;
  final Paint _fillPaint = Paint();
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  double _lightningAlpha = 0.0;
  double _nextLightningIn = 4.5;

  void update(double dt, {required EnvironmentState env, required bool isPlaying}) {
    final double rain = env.intensityOf(WeatherType.rain);
    if (rain > 0.45 && isPlaying) {
      _nextLightningIn -= dt;
      if (_nextLightningIn <= 0) {
        _lightningAlpha = 0.32 * rain;
        _nextLightningIn = 4.0 + (_random.nextDouble() * 5.0);
      }
    }
    if (_lightningAlpha > 0) {
      _lightningAlpha = max(0.0, _lightningAlpha - (dt * 1.8));
    }
  }

  void render(
    Canvas canvas, {
    required Size screenSize,
    required double ambientTime,
    required EnvironmentState env,
    required double groundScreenY,
    required bool isArMode,
  }) {
    final double w = screenSize.width;
    final double h = screenSize.height;

    // 1. Hujan + percikan + kilat
    final double rain = env.intensityOf(WeatherType.rain);
    if (rain > 0.02) {
      _strokePaint
        ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.65 * rain)
        ..strokeWidth = 1.8;
      for (int i = 0; i < 52; i++) {
        final double speed = 520.0 + (i % 5) * 95.0;
        final double len = 14.0 + (i % 4) * 5.0;
        final double x0 = ((i * 97.3) - ambientTime * 190.0) % (w + 120.0) - 40.0;
        final double y0 = ((i * 61.7) + ambientTime * speed) % (h + 40.0) - 20.0;
        canvas.drawLine(
          Offset(x0, y0),
          Offset(x0 - len * 0.35, y0 + len),
          _strokePaint,
        );
      }

      _strokePaint
        ..color = Colors.white.withValues(alpha: 0.45 * rain)
        ..strokeWidth = 1.4;
      for (int i = 0; i < 10; i++) {
        final double phase = (ambientTime * 4.2 + i * 0.73) % 1.0;
        final double sx = ((i * 113.0 + ambientTime * 90.0) % w);
        final double sy = groundScreenY + ((i % 3) - 1) * 14.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(sx, sy),
            width: 14.0 * phase,
            height: 5.0 * phase,
          ),
          _strokePaint,
        );
      }

      if (_lightningAlpha > 0.01 && !isArMode) {
        _fillPaint.color = Colors.white.withValues(alpha: _lightningAlpha);
        canvas.drawRect(Offset.zero & screenSize, _fillPaint);
      }
    }

    // 2. Berangin + daun berputar
    final double windy = env.intensityOf(WeatherType.windy);
    if (windy > 0.02) {
      _strokePaint
        ..color = Colors.white.withValues(alpha: 0.34 * windy)
        ..strokeWidth = 2.0;
      for (int i = 0; i < 14; i++) {
        final double speed = 420.0 + (i % 4) * 110.0;
        final double len = 46.0 + (i % 3) * 28.0;
        final double x = w + 80.0 - ((i * 149.0 + ambientTime * speed) % (w + 180.0));
        final double y = 40.0 +
            ((i * 83.0) % max(120.0, h - 80.0)) +
            sin(ambientTime * 3.0 + i) * 10.0;
        canvas.drawLine(Offset(x, y), Offset(x + len, y - 4.0), _strokePaint);
      }

      for (int i = 0; i < 16; i++) {
        final double speed = 260.0 + (i % 4) * 55.0;
        final double lx = w + 40.0 - ((i * 127.0 + ambientTime * speed) % (w + 80.0));
        final double ly = ((i * 71.0 + ambientTime * 68.0) % h) +
            sin(ambientTime * 4.5 + i) * 18.0;
        final Color leafColor = i % 3 == 0
            ? const Color(0xFFFB923C)
            : (i % 3 == 1 ? const Color(0xFF84CC16) : const Color(0xFFFACC15));
        _fillPaint.color = leafColor.withValues(alpha: 0.85 * windy);
        canvas.save();
        canvas.translate(lx, ly);
        canvas.rotate(ambientTime * (3.0 + i % 3) + i);
        canvas.drawOval(const Rect.fromLTWH(-7, -3.5, 14, 7), _fillPaint);
        canvas.restore();
      }
    }

    // 3. Salju
    final double snow = env.intensityOf(WeatherType.snow);
    if (snow > 0.02) {
      for (int i = 0; i < 48; i++) {
        final double speedY = 68.0 + (i % 5) * 24.0;
        final double sway = sin(ambientTime * (1.8 + (i % 3) * 0.6) + i) * 24.0;
        final double sx =
            (((i * 89.3) - ambientTime * 35.0 + sway) % (w + 40.0)) - 20.0;
        final double sy = ((i * 53.1) + ambientTime * speedY) % (h + 20.0) - 10.0;
        _fillPaint.color =
            Colors.white.withValues(alpha: (0.55 + (i % 3) * 0.14) * snow);
        canvas.drawCircle(Offset(sx, sy), 2.2 + (i % 4) * 1.1, _fillPaint);
      }
    }

    // 4. Badai Pasir
    final double sand = env.intensityOf(WeatherType.sandstorm);
    if (sand > 0.02) {
      _strokePaint
        ..color = const Color(0xFFFDE68A).withValues(alpha: 0.36 * sand)
        ..strokeWidth = 2.4;
      for (int i = 0; i < 18; i++) {
        final double speed = 560.0 + (i % 4) * 130.0;
        final double len = 54.0 + (i % 3) * 32.0;
        final double x = w + 90.0 - ((i * 131.0 + ambientTime * speed) % (w + 200.0));
        final double y = ((i * 67.0) % h) + sin(ambientTime * 5.0 + i) * 8.0;
        canvas.drawLine(Offset(x, y), Offset(x + len, y + 6.0), _strokePaint);
      }

      for (int i = 0; i < 52; i++) {
        final double speed = 420.0 + (i % 5) * 85.0;
        final double px = w + 30.0 - ((i * 93.7 + ambientTime * speed) % (w + 60.0));
        final double py = ((i * 59.3) + ambientTime * 45.0) % h;
        final Color grain =
            i.isEven ? const Color(0xFFF59E0B) : const Color(0xFFFEF3C7);
        _fillPaint.color = grain.withValues(alpha: 0.65 * sand);
        canvas.drawCircle(Offset(px, py), 1.8 + (i % 3) * 0.8, _fillPaint);
      }
    }
  }
}
