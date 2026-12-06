import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/environment_state.dart';

/// Palet warna langit dan atmosfer untuk masing-masing 5 fase waktu harian.
class DayPalette {
  const DayPalette({
    required this.skyTop,
    required this.skyMid,
    required this.skyHorizon,
    required this.cloudMain,
    required this.cloudShadow,
    required this.hillFar,
    required this.hillNear,
    required this.sunColor,
    required this.worldTint,
  });

  final Color skyTop;
  final Color skyMid;
  final Color skyHorizon;
  final Color cloudMain;
  final Color cloudShadow;
  final Color hillFar;
  final Color hillNear;
  final Color sunColor;
  final Color worldTint;

  static DayPalette forPhase(DayPhase phase) {
    return switch (phase) {
      DayPhase.morning => const DayPalette(
          skyTop: Color(0xFF0EA5E9),
          skyMid: Color(0xFF7DD3FC),
          skyHorizon: Color(0xFFFDE68A),
          cloudMain: Color(0xFFFFFBEB),
          cloudShadow: Color(0xFFBAE6FD),
          hillFar: Color(0xFF67E8F9),
          hillNear: Color(0xFF6EE7B7),
          sunColor: Color(0xFFFDE047),
          worldTint: Color(0x10FEF3C7),
        ),
      DayPhase.noon => const DayPalette(
          skyTop: Color(0xFF0284C7),
          skyMid: Color(0xFF38BDF8),
          skyHorizon: Color(0xFFBAE6FD),
          cloudMain: Color(0xFFFFFFFF),
          cloudShadow: Color(0xFFBAE6FD),
          hillFar: Color(0xFF7DD3FC),
          hillNear: Color(0xFF4ADE80),
          sunColor: Color(0xFFFACC15),
          worldTint: Color(0x00000000),
        ),
      DayPhase.afternoon => const DayPalette(
          skyTop: Color(0xFF1D4ED8),
          skyMid: Color(0xFF60A5FA),
          skyHorizon: Color(0xFFFDBA74),
          cloudMain: Color(0xFFFFF7ED),
          cloudShadow: Color(0xFFFED7AA),
          hillFar: Color(0xFF93C5FD),
          hillNear: Color(0xFF84CC16),
          sunColor: Color(0xFFFB923C),
          worldTint: Color(0x18F97316),
        ),
      DayPhase.dusk => const DayPalette(
          skyTop: Color(0xFF312E81),
          skyMid: Color(0xFF9D174D),
          skyHorizon: Color(0xFFFB923C),
          cloudMain: Color(0xFFFDA4AF),
          cloudShadow: Color(0xFF6B21A8),
          hillFar: Color(0xFF581C87),
          hillNear: Color(0xFF4C1D95),
          sunColor: Color(0xFFEF4444),
          worldTint: Color(0x287C2D12),
        ),
      DayPhase.night => const DayPalette(
          skyTop: Color(0xFF030712),
          skyMid: Color(0xFF0F172A),
          skyHorizon: Color(0xFF1E293B),
          cloudMain: Color(0xFF334155),
          cloudShadow: Color(0xFF0F172A),
          hillFar: Color(0xFF1E293B),
          hillNear: Color(0xFF0F172A),
          sunColor: Color(0xFFE2E8F0),
          worldTint: Color(0x45020617),
        ),
    };
  }

  static DayPalette lerp(DayPalette a, DayPalette b, double t) {
    final double k = t.clamp(0.0, 1.0);
    return DayPalette(
      skyTop: Color.lerp(a.skyTop, b.skyTop, k)!,
      skyMid: Color.lerp(a.skyMid, b.skyMid, k)!,
      skyHorizon: Color.lerp(a.skyHorizon, b.skyHorizon, k)!,
      cloudMain: Color.lerp(a.cloudMain, b.cloudMain, k)!,
      cloudShadow: Color.lerp(a.cloudShadow, b.cloudShadow, k)!,
      hillFar: Color.lerp(a.hillFar, b.hillFar, k)!,
      hillNear: Color.lerp(a.hillNear, b.hillNear, k)!,
      sunColor: Color.lerp(a.sunColor, b.sunColor, k)!,
      worldTint: Color.lerp(a.worldTint, b.worldTint, k)!,
    );
  }
}

/// Sub-renderer internal untuk langit 5 fase waktu, matahari/bulan, bintang, awan, & bukit.
class BackdropSkyRenderer {
  final Paint _fillPaint = Paint();
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  double _cloudScroll = 0.0;
  double _hillScroll = 0.0;

  void update(double dt, {required EnvironmentState env, required double speed}) {
    final double windBoost = 1.0 +
        (env.intensityOf(WeatherType.windy) * 1.6) +
        (env.intensityOf(WeatherType.sandstorm) * 2.0);
    _cloudScroll += (16.0 * windBoost + (speed * 0.045)) * dt;
    _hillScroll += (speed * 0.16) * dt;
  }

  void renderSky(
    Canvas canvas, {
    required Size screenSize,
    required double horizonY,
    required double ambientTime,
    required EnvironmentState env,
    required DayPalette palette,
  }) {
    final Rect fullRect = Offset.zero & screenSize;
    final double rain = env.intensityOf(WeatherType.rain);
    final double sand = env.intensityOf(WeatherType.sandstorm);

    Color topCol =
        Color.lerp(palette.skyTop, const Color(0xFF334155), rain * 0.55)!;
    Color midCol =
        Color.lerp(palette.skyMid, const Color(0xFF475569), rain * 0.50)!;
    Color horCol =
        Color.lerp(palette.skyHorizon, const Color(0xFF94A3B8), rain * 0.45)!;
    topCol = Color.lerp(topCol, const Color(0xFF92400E), sand * 0.48)!;
    midCol = Color.lerp(midCol, const Color(0xFFD97706), sand * 0.42)!;
    horCol = Color.lerp(horCol, const Color(0xFFFDE68A), sand * 0.45)!;

    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[topCol, midCol, horCol],
      stops: const <double>[0.0, 0.48, 1.0],
    ).createShader(fullRect);
    canvas.drawRect(fullRect, _fillPaint);
    _fillPaint.shader = null;

    if (env.nightIntensity > 0.05) {
      _drawStars(
        canvas,
        screenSize: screenSize,
        horizonY: horizonY,
        ambientTime: ambientTime,
        intensity: env.nightIntensity * (1.0 - rain * 0.6),
      );
    }

    final double sunRadius = min(screenSize.width, screenSize.height) * 0.082;
    final double sunVis =
        (1.0 - env.nightIntensity).clamp(0.0, 1.0) * (1.0 - rain * 0.55);
    if (sunVis > 0.04) {
      final double sunT = (env.cyclePosition / 3.8).clamp(0.0, 1.0);
      final double sunX = screenSize.width * (0.84 - (sunT * 0.62));
      final double sunY =
          max(86.0, horizonY * (0.64 - sin(sunT * pi) * 0.44));
      _drawSun(
        canvas,
        Offset(sunX, sunY),
        sunRadius,
        palette.sunColor,
        sunVis,
        ambientTime,
      );
    }

    if (env.nightIntensity > 0.05) {
      final double moonX = screenSize.width * 0.78;
      final double moonY = max(92.0, horizonY * 0.30);
      _drawCrescentMoon(
        canvas,
        Offset(moonX, moonY),
        sunRadius * 0.88,
        env.nightIntensity,
        topCol,
      );
    }

    final Color cloudMain =
        Color.lerp(palette.cloudMain, const Color(0xFF94A3B8), rain * 0.55)!;
    final Color cloudShadow =
        Color.lerp(palette.cloudShadow, const Color(0xFF475569), rain * 0.55)!;
    final double cloudWrap = screenSize.width + 220.0;
    const List<(double, double, double)> clouds = <(double, double, double)>[
      (0.12, 0.24, 1.05),
      (0.46, 0.18, 0.85),
      (0.74, 0.44, 0.95),
      (0.28, 0.56, 0.78),
      (0.92, 0.32, 0.90),
    ];
    for (final (double seedX, double relY, double scale) in clouds) {
      final double rawX = (seedX * cloudWrap - _cloudScroll) % cloudWrap;
      final double cx = rawX - 110.0;
      final double cy = max(72.0, horizonY * relY);
      _drawCartoonCloud(
        canvas,
        Offset(cx, cy),
        scale * (screenSize.width / 380.0).clamp(0.8, 1.35),
        cloudMain: cloudMain,
        cloudShadow: cloudShadow,
      );
    }

    final double birdAlpha =
        (1.0 - env.nightIntensity) * (1.0 - rain) * (1.0 - sand);
    if (birdAlpha > 0.15) {
      final double drift = (ambientTime * 34.0) % (screenSize.width + 160.0);
      for (int i = 0; i < 3; i++) {
        final double bx =
            (screenSize.width + 80.0 - drift + (i * 38.0)) %
                    (screenSize.width + 140.0) -
                60.0;
        final double by = max(95.0, horizonY * (0.38 + i * 0.06)) +
            sin(ambientTime * 3.5 + i) * 5.0;
        _drawBird(
          canvas,
          Offset(bx, by),
          ambientTime * 7.0 + i * 1.4,
          alpha: 0.42 * birdAlpha,
        );
      }
    }

    _drawHills(
      canvas,
      width: screenSize.width,
      baseY: horizonY + 34.0,
      hillHeight: max(56.0, screenSize.height * 0.095),
      color: palette.hillFar.withValues(alpha: 0.72),
      scrollOffset: _hillScroll * 0.65,
      waveCount: 2.0,
    );
    _drawHills(
      canvas,
      width: screenSize.width,
      baseY: horizonY + 46.0,
      hillHeight: max(42.0, screenSize.height * 0.072),
      color: palette.hillNear.withValues(alpha: 0.56),
      scrollOffset: _hillScroll + 90.0,
      waveCount: 3.0,
    );
  }

  void renderWorldTint(
    Canvas canvas, {
    required Size screenSize,
    required DayPalette palette,
    required EnvironmentState env,
    bool isNightFogStage = false,
  }) {
    final Rect fullRect = Offset.zero & screenSize;

    if (palette.worldTint.a > 0.01) {
      _fillPaint.color = palette.worldTint;
      canvas.drawRect(fullRect, _fillPaint);
    }

    // Lapisan kabut malam tipis pada Stage 4 (Malam Berkabut)
    if (isNightFogStage || env.nightIntensity > 0.65) {
      final double fogStrength = isNightFogStage ? 0.34 : 0.14;
      _fillPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          const Color(0xFF94A3B8).withValues(alpha: 0.04),
          const Color(0xFFCBD5E1).withValues(alpha: fogStrength),
          const Color(0xFF64748B).withValues(alpha: fogStrength * 0.65),
        ],
        stops: const <double>[0.0, 0.58, 1.0],
      ).createShader(fullRect);
      canvas.drawRect(fullRect, _fillPaint);
      _fillPaint.shader = null;
    }

    final double sand = env.intensityOf(WeatherType.sandstorm);
    if (sand > 0.02) {
      _fillPaint.color = const Color(0xFFD97706).withValues(alpha: 0.22 * sand);
      canvas.drawRect(fullRect, _fillPaint);
    }
    final double snow = env.intensityOf(WeatherType.snow);
    if (snow > 0.02) {
      _fillPaint.color = const Color(0xFFDBEAFE).withValues(alpha: 0.14 * snow);
      canvas.drawRect(fullRect, _fillPaint);
    }
  }

  void _drawStars(
    Canvas canvas, {
    required Size screenSize,
    required double horizonY,
    required double ambientTime,
    required double intensity,
  }) {
    for (int i = 0; i < 28; i++) {
      final double sx = ((i * 137.5) % 100.0) / 100.0 * screenSize.width;
      final double sy = 28.0 +
          (((i * 73.1) % 100.0) / 100.0) * max(80.0, horizonY * 0.85);
      final double twinkle =
          0.45 + 0.55 * sin(ambientTime * (2.2 + (i % 4) * 0.7) + i);
      _fillPaint.color = Colors.white.withValues(alpha: intensity * twinkle * 0.9);
      canvas.drawCircle(Offset(sx, sy), 1.2 + (i % 3) * 0.65, _fillPaint);
    }
  }

  void _drawSun(
    Canvas canvas,
    Offset center,
    double radius,
    Color sunColor,
    double visibility,
    double ambientTime,
  ) {
    _fillPaint.shader = RadialGradient(
      colors: <Color>[
        sunColor.withValues(alpha: 0.45 * visibility),
        sunColor.withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromCircle(center: center, radius: radius * 2.3));
    canvas.drawCircle(center, radius * 2.3, _fillPaint);
    _fillPaint.shader = null;

    _strokePaint
      ..color = sunColor.withValues(alpha: 0.48 * visibility)
      ..strokeWidth = 3.0;
    const int rayCount = 12;
    for (int i = 0; i < rayCount; i++) {
      final double angle = (ambientTime * 0.22) + (i * (2 * pi / rayCount));
      canvas.drawLine(
        Offset(
          center.dx + cos(angle) * (radius * 1.18),
          center.dy + sin(angle) * (radius * 1.18),
        ),
        Offset(
          center.dx + cos(angle) * (radius * 1.56),
          center.dy + sin(angle) * (radius * 1.56),
        ),
        _strokePaint,
      );
    }

    _fillPaint.color = sunColor.withValues(alpha: visibility);
    canvas.drawCircle(center, radius, _fillPaint);
    _fillPaint.color =
        const Color(0xFFFEF9C3).withValues(alpha: 0.62 * visibility);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.16, center.dy - radius * 0.16),
      radius * 0.58,
      _fillPaint,
    );
  }

  void _drawCrescentMoon(
    Canvas canvas,
    Offset center,
    double radius,
    double intensity,
    Color skyMaskColor,
  ) {
    _fillPaint.shader = RadialGradient(
      colors: <Color>[
        const Color(0xFFE0F2FE).withValues(alpha: 0.30 * intensity),
        const Color(0xFFE0F2FE).withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromCircle(center: center, radius: radius * 2.4));
    canvas.drawCircle(center, radius * 2.4, _fillPaint);
    _fillPaint.shader = null;

    _fillPaint.color = const Color(0xFFF8FAFC).withValues(alpha: intensity);
    canvas.drawCircle(center, radius, _fillPaint);
    _fillPaint.color = skyMaskColor.withValues(alpha: intensity);
    canvas.drawCircle(
      Offset(center.dx + radius * 0.36, center.dy - radius * 0.14),
      radius * 0.84,
      _fillPaint,
    );
  }

  void _drawCartoonCloud(
    Canvas canvas,
    Offset center,
    double scale, {
    required Color cloudMain,
    required Color cloudShadow,
  }) {
    _fillPaint.color = cloudShadow.withValues(alpha: 0.85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + 10 * scale),
          width: 92 * scale,
          height: 28 * scale,
        ),
        Radius.circular(16 * scale),
      ),
      _fillPaint,
    );

    _fillPaint.color = cloudMain.withValues(alpha: 0.94);
    canvas.drawCircle(
      Offset(center.dx - 24 * scale, center.dy + 4 * scale),
      19 * scale,
      _fillPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + 24 * scale, center.dy + 5 * scale),
      18 * scale,
      _fillPaint,
    );
    canvas.drawCircle(
      Offset(center.dx - 4 * scale, center.dy - 7 * scale),
      25 * scale,
      _fillPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + 7 * scale),
          width: 88 * scale,
          height: 24 * scale,
        ),
        Radius.circular(14 * scale),
      ),
      _fillPaint,
    );
  }

  void _drawBird(
    Canvas canvas,
    Offset pos,
    double wingPhase, {
    required double alpha,
  }) {
    final double flap = sin(wingPhase) * 5.0;
    _strokePaint
      ..color = const Color(0xFF0F172A).withValues(alpha: alpha)
      ..strokeWidth = 2.0;
    final Path path = Path()
      ..moveTo(pos.dx - 9, pos.dy - flap)
      ..quadraticBezierTo(pos.dx - 4, pos.dy - 5 - flap * 0.4, pos.dx, pos.dy)
      ..quadraticBezierTo(
        pos.dx + 4,
        pos.dy - 5 - flap * 0.4,
        pos.dx + 9,
        pos.dy - flap,
      );
    canvas.drawPath(path, _strokePaint);
  }

  void _drawHills(
    Canvas canvas, {
    required double width,
    required double baseY,
    required double hillHeight,
    required Color color,
    required double scrollOffset,
    required double waveCount,
  }) {
    final Path path = Path()..moveTo(0, baseY + 60);
    const int steps = 40;
    for (int i = 0; i <= steps; i++) {
      final double x = (width / steps) * i;
      final double angle =
          ((x + scrollOffset) / max(width, 300.0)) * waveCount * pi * 2;
      final double y = baseY - (sin(angle) * 0.5 + 0.5) * hillHeight;
      path.lineTo(x, y);
    }
    path
      ..lineTo(width, baseY + 60)
      ..close();
    _fillPaint.color = color;
    canvas.drawPath(path, _fillPaint);
  }
}
