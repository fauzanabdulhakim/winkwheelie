import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/constants/game_config.dart';
import '../../domain/entities/environment_state.dart';
import '../../domain/entities/game_status.dart';
import '../../domain/entities/obstacle_entity.dart';
import '../../domain/entities/runner_entity.dart';
import '../../domain/services/game_engine.dart';
import '../viewmodels/game_viewmodel.dart';

/// Efek teks melayang singkat ("+1") saat pemain berhasil melewati rintangan.
class _ScorePopup {
  _ScorePopup({required this.x, required this.y});

  double x;
  double y;
  double age = 0.0;
  static const double duration = 0.65;

  bool get isExpired => age >= duration;
}

/// Partikel debu ban ringan saat pesepeda melompat (takeoff) dan mendarat (landing).
class _DustParticle {
  _DustParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.maxAge,
    required this.color,
  });

  double x;
  double y;
  double vx;
  double vy;
  double radius;
  double maxAge;
  Color color;
  double age = 0.0;

  bool get isExpired => age >= maxAge;
}

/// Palet warna langit dan atmosfer untuk masing-masing 5 fase waktu harian.
class _DayPalette {
  const _DayPalette({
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

  static _DayPalette forPhase(DayPhase phase) {
    return switch (phase) {
      DayPhase.morning => const _DayPalette(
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
      DayPhase.noon => const _DayPalette(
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
      DayPhase.afternoon => const _DayPalette(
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
      DayPhase.dusk => const _DayPalette(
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
      DayPhase.night => const _DayPalette(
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

  static _DayPalette lerp(_DayPalette a, _DayPalette b, double t) {
    final double k = t.clamp(0.0, 1.0);
    return _DayPalette(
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

/// Renderer game 2D berbasis Flame Engine yang memvisualisasikan state dari [GameViewModel].
///
/// Mendukung:
/// - Transisi halus 5 fase waktu (Pagi → Siang → Sore → Senja → Malam) + sorot lampu sepeda malam.
/// - 5 kondisi cuaca dinamis (Cerah, Berangin + daun, Hujan + kilat/cipratan, Salju, Badai Pasir).
/// - Mode AR ON (facecam full-screen di langit transparan) & Mode AR OFF (langit tematik penuh).
class WinkWheelieFlameGame extends FlameGame with TapCallbacks {
  WinkWheelieFlameGame({required this.viewModel});

  final GameViewModel viewModel;

  final Map<String, Sprite> _sprites = <String, Sprite>{};
  final List<_ScorePopup> _scorePopups = <_ScorePopup>[];
  final List<_DustParticle> _dustParticles = <_DustParticle>[];
  final Random _fxRandom = Random();

  double _shakeRemaining = 0.0;
  double _jumpStretchRemaining = 0.0;
  double _ambientTime = 0.0;
  double _cloudScroll = 0.0;
  double _hillScroll = 0.0;
  double _lightningAlpha = 0.0;
  double _nextLightningIn = 4.5;
  bool _assetsLoaded = false;

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'assets/images/';
    for (final String path in AssetPaths.allGameSprites) {
      _sprites[path] = await loadSprite(path);
    }
    _assetsLoaded = true;
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (viewModel.status == GameStatus.playing) {
      viewModel.triggerManualJump();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final double safeDt = dt.clamp(0.0, 0.05);
    _ambientTime += safeDt;

    final EnvironmentState env = viewModel.environment;
    final bool isPlaying = viewModel.status == GameStatus.playing;
    final double activeSpeed = isPlaying ? viewModel.engine.scrollSpeed : 0.0;

    // Angin & badai pasir mempercepat gerak awan secara realistis
    final double windBoost =
        1.0 + (env.intensityOf(WeatherType.windy) * 1.6) + (env.intensityOf(WeatherType.sandstorm) * 2.0);
    _cloudScroll += (16.0 * windBoost + (activeSpeed * 0.045)) * safeDt;
    _hillScroll += (activeSpeed * 0.16) * safeDt;

    // Efek kilat halus sesekali saat hujan lebat
    final double rainIntensity = env.intensityOf(WeatherType.rain);
    if (rainIntensity > 0.45 && isPlaying) {
      _nextLightningIn -= safeDt;
      if (_nextLightningIn <= 0) {
        _lightningAlpha = 0.32 * rainIntensity;
        _nextLightningIn = 4.0 + (_fxRandom.nextDouble() * 5.0);
      }
    }
    if (_lightningAlpha > 0) {
      _lightningAlpha = max(0.0, _lightningAlpha - (safeDt * 1.8));
    }

    final GameStepResult step = viewModel.tick(dt);
    final RunnerEntity runner = viewModel.engine.runner;

    if (step.jumped) {
      _jumpStretchRemaining = 0.14;
      _spawnTakeoffDust(runner);
    }
    if (step.landed) {
      _spawnLandingDust(runner);
    }
    if (step.scored) {
      _scorePopups.add(
        _ScorePopup(
          x: runner.x + (runner.width * 0.5),
          y: runner.topY - 12.0,
        ),
      );
    }
    if (step.collided) {
      _shakeRemaining = 0.28;
      _spawnCrashDust(runner);
    }

    if (_shakeRemaining > 0) {
      _shakeRemaining = max(0.0, _shakeRemaining - dt);
    }
    if (_jumpStretchRemaining > 0) {
      _jumpStretchRemaining = max(0.0, _jumpStretchRemaining - dt);
    }

    for (final _ScorePopup popup in _scorePopups) {
      popup.age += dt;
      popup.y -= 75.0 * dt;
    }
    _scorePopups.removeWhere((_ScorePopup p) => p.isExpired);

    for (final _DustParticle p in _dustParticles) {
      p.age += dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 180.0 * dt;
      p.radius += 14.0 * dt;
    }
    _dustParticles.removeWhere((_DustParticle p) => p.isExpired);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!_assetsLoaded || size.x <= 0 || size.y <= 0) {
      return;
    }

    final bool isArFullBackground = viewModel.showArCameraBackground;
    final EnvironmentState env = viewModel.environment;
    final _DayPalette palette = _DayPalette.lerp(
      _DayPalette.forPhase(env.currentPhase),
      _DayPalette.forPhase(env.nextPhase),
      env.phaseProgress,
    );

    final double scaleX = size.x / GameConfig.worldWidth;
    final double scaleY = size.y / GameConfig.worldHeight;
    final double uniformScale = min(scaleX, scaleY);

    final double scaledWidth = GameConfig.worldWidth * uniformScale;
    final double scaledHeight = GameConfig.worldHeight * uniformScale;
    final double offsetX = (size.x - scaledWidth) / 2.0;

    final double extraVerticalSpace = max(0.0, size.y - scaledHeight);
    final double bottomRoadExtension =
        size.y > size.x ? min(extraVerticalSpace * 0.34, size.y * 0.22) : 0.0;
    final double offsetY = size.y - scaledHeight - bottomRoadExtension;

    canvas.save();
    if (!isArFullBackground) {
      _drawScenicSky(
        canvas,
        horizonY: offsetY + (scaledHeight * 0.48),
        env: env,
        palette: palette,
      );
    }

    double shakeX = 0.0;
    double shakeY = 0.0;
    if (_shakeRemaining > 0) {
      final double intensity = (_shakeRemaining / 0.28) * 10.0;
      shakeX = (_fxRandom.nextDouble() * 2 - 1) * intensity;
      shakeY = (_fxRandom.nextDouble() * 2 - 1) * intensity;
    }

    if (bottomRoadExtension > 0) {
      _drawForegroundScenery(
        canvas,
        startY: offsetY + scaledHeight - 1.0 + shakeY,
        availableHeight: size.y - (offsetY + scaledHeight - 1.0) + 12.0,
        uniformScale: uniformScale,
      );
    }

    canvas.save();
    canvas.translate(offsetX + shakeX, offsetY + shakeY);
    canvas.scale(uniformScale, uniformScale);

    _drawScrollingBackground(canvas);
    _drawObstacles(canvas);
    _drawDustParticles(canvas);
    _drawRunner(canvas, nightIntensity: env.nightIntensity);
    _drawScorePopups(canvas);
    canvas.restore();

    // Lapisan tint suasana halus pada jalan/pohon (pada mode AR hanya di bagian jalan agar wajah tetap jernih)
    _drawAmbientWorldTint(
      canvas,
      palette: palette,
      env: env,
      isArMode: isArFullBackground,
      roadStartY: offsetY + (scaledHeight * 0.44),
    );

    // Lapisan efek cuaca aktif (Hujan, Angin+Daun, Salju, Badai Pasir, & Kilat)
    _drawWeatherEffects(
      canvas,
      env: env,
      groundScreenY: offsetY + (GameConfig.groundY * uniformScale),
      isArMode: isArFullBackground,
    );

    canvas.restore();
  }

  /// Menggambar langit 5 fase waktu (Pagi → Siang → Sore → Senja → Malam) dengan
  /// transisi halus, matahari/bulan sabit, bintang berkelip, awan parallax, burung, & bukit.
  void _drawScenicSky(
    Canvas canvas, {
    required double horizonY,
    required EnvironmentState env,
    required _DayPalette palette,
  }) {
    final Rect fullRect = Offset.zero & Size(size.x, size.y);

    // Sedikit redupkan warna langit saat hujan atau badai pasir
    final double rain = env.intensityOf(WeatherType.rain);
    final double sand = env.intensityOf(WeatherType.sandstorm);
    Color topCol = Color.lerp(palette.skyTop, const Color(0xFF334155), rain * 0.55)!;
    Color midCol = Color.lerp(palette.skyMid, const Color(0xFF475569), rain * 0.50)!;
    Color horCol = Color.lerp(palette.skyHorizon, const Color(0xFF94A3B8), rain * 0.45)!;
    topCol = Color.lerp(topCol, const Color(0xFF92400E), sand * 0.48)!;
    midCol = Color.lerp(midCol, const Color(0xFFD97706), sand * 0.42)!;
    horCol = Color.lerp(horCol, const Color(0xFFFDE68A), sand * 0.45)!;

    final Paint skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[topCol, midCol, horCol],
        stops: const <double>[0.0, 0.48, 1.0],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, skyPaint);

    // 1. Bintang berkelip halus saat senja menuju malam
    if (env.nightIntensity > 0.05) {
      _drawTwinklingStars(canvas, horizonY: horizonY, intensity: env.nightIntensity * (1.0 - rain * 0.6));
    }

    // 2. Matahari (Pagi → Siang → Sore → Senja) & Bulan Sabit (Malam)
    final double sunRadius = min(size.x, size.y) * 0.082;
    final double sunVisibility = (1.0 - env.nightIntensity).clamp(0.0, 1.0) * (1.0 - rain * 0.55);
    if (sunVisibility > 0.04) {
      // Busur matahari dari kanan (pagi, pos=0) ke atas tengah (siang, pos=1.5) turun ke kiri (senja, pos=3.6)
      final double sunT = (env.cyclePosition / 3.8).clamp(0.0, 1.0);
      final double sunX = size.x * (0.84 - (sunT * 0.62));
      final double sunY = max(86.0, horizonY * (0.64 - sin(sunT * pi) * 0.44));
      _drawSun(canvas, Offset(sunX, sunY), sunRadius, palette.sunColor, sunVisibility);
    }

    if (env.nightIntensity > 0.05) {
      final double moonX = size.x * 0.78;
      final double moonY = max(92.0, horizonY * 0.30);
      _drawCrescentMoon(canvas, Offset(moonX, moonY), sunRadius * 0.88, env.nightIntensity, topCol);
    }

    // 3. Awan kartun berlapis melayang halus kontinyu tanpa lompatan modulo
    final Color cloudMain = Color.lerp(palette.cloudMain, const Color(0xFF94A3B8), rain * 0.55)!;
    final Color cloudShadow = Color.lerp(palette.cloudShadow, const Color(0xFF475569), rain * 0.55)!;
    final double cloudWrapWidth = size.x + 220.0;
    const List<(double, double, double)> clouds = <(double, double, double)>[
      (0.12, 0.24, 1.05),
      (0.46, 0.18, 0.85),
      (0.74, 0.44, 0.95),
      (0.28, 0.56, 0.78),
      (0.92, 0.32, 0.90),
    ];
    for (final (double seedX, double relY, double scale) in clouds) {
      final double rawX =
          (seedX * cloudWrapWidth - _cloudScroll) % cloudWrapWidth;
      final double cx = rawX - 110.0;
      final double cy = max(72.0, horizonY * relY);
      _drawCartoonCloud(
        canvas,
        Offset(cx, cy),
        scale * (size.x / 380.0).clamp(0.8, 1.35),
        cloudMain: cloudMain,
        cloudShadow: cloudShadow,
      );
    }

    // 4. Siluet burung melintas saat hari cerah/berangin & bukan malam
    final double birdAlpha =
        (1.0 - env.nightIntensity) * (1.0 - rain) * (1.0 - sand);
    if (birdAlpha > 0.15) {
      final double birdDrift = (_ambientTime * 34.0) % (size.x + 160.0);
      for (int i = 0; i < 3; i++) {
        final double bx =
            (size.x + 80.0 - birdDrift + (i * 38.0)) % (size.x + 140.0) - 60.0;
        final double by = max(95.0, horizonY * (0.38 + i * 0.06)) +
            sin(_ambientTime * 3.5 + i) * 5.0;
        _drawBirdSilhouette(
          canvas,
          Offset(bx, by),
          _ambientTime * 7.0 + i * 1.4,
          alpha: 0.42 * birdAlpha,
        );
      }
    }

    // 5. Siluet perbukitan kejauhan (mengikuti warna waktu)
    _drawDistantHills(
      canvas,
      baseY: horizonY + 34.0,
      hillHeight: max(56.0, size.y * 0.095),
      color: palette.hillFar.withValues(alpha: 0.72),
      scrollOffset: _hillScroll * 0.65,
      waveCount: 2.0,
    );
    _drawDistantHills(
      canvas,
      baseY: horizonY + 46.0,
      hillHeight: max(42.0, size.y * 0.072),
      color: palette.hillNear.withValues(alpha: 0.56),
      scrollOffset: _hillScroll + 90.0,
      waveCount: 3.0,
    );
  }

  void _drawTwinklingStars(
    Canvas canvas, {
    required double horizonY,
    required double intensity,
  }) {
    for (int i = 0; i < 28; i++) {
      final double sx = ((i * 137.5) % 100.0) / 100.0 * size.x;
      final double sy = 28.0 + (((i * 73.1) % 100.0) / 100.0) * max(80.0, horizonY * 0.85);
      final double twinkle = 0.45 + 0.55 * sin(_ambientTime * (2.2 + (i % 4) * 0.7) + i);
      final double radius = 1.2 + (i % 3) * 0.65;
      canvas.drawCircle(
        Offset(sx, sy),
        radius,
        Paint()..color = Colors.white.withValues(alpha: intensity * twinkle * 0.9),
      );
    }
  }

  void _drawSun(
    Canvas canvas,
    Offset center,
    double radius,
    Color sunColor,
    double visibility,
  ) {
    canvas.drawCircle(
      center,
      radius * 2.3,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            sunColor.withValues(alpha: 0.45 * visibility),
            sunColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 2.3)),
    );

    final Paint rayPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.48 * visibility)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    const int rayCount = 12;
    for (int i = 0; i < rayCount; i++) {
      final double angle = (_ambientTime * 0.22) + (i * (2 * pi / rayCount));
      canvas.drawLine(
        Offset(
          center.dx + cos(angle) * (radius * 1.18),
          center.dy + sin(angle) * (radius * 1.18),
        ),
        Offset(
          center.dx + cos(angle) * (radius * 1.56),
          center.dy + sin(angle) * (radius * 1.56),
        ),
        rayPaint,
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = sunColor.withValues(alpha: visibility),
    );
    canvas.drawCircle(
      Offset(center.dx - radius * 0.16, center.dy - radius * 0.16),
      radius * 0.58,
      Paint()..color = const Color(0xFFFEF9C3).withValues(alpha: 0.62 * visibility),
    );
  }

  void _drawCrescentMoon(
    Canvas canvas,
    Offset center,
    double radius,
    double intensity,
    Color skyMaskColor,
  ) {
    canvas.drawCircle(
      center,
      radius * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFE0F2FE).withValues(alpha: 0.30 * intensity),
            const Color(0xFFE0F2FE).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 2.4)),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = const Color(0xFFF8FAFC).withValues(alpha: intensity),
    );
    // Potongan sabit menyatu warna langit malam
    canvas.drawCircle(
      Offset(center.dx + radius * 0.36, center.dy - radius * 0.14),
      radius * 0.84,
      Paint()..color = skyMaskColor.withValues(alpha: intensity),
    );
  }

  void _drawCartoonCloud(
    Canvas canvas,
    Offset center,
    double scale, {
    required Color cloudMain,
    required Color cloudShadow,
  }) {
    final Paint shadowPaint = Paint()
      ..color = cloudShadow.withValues(alpha: 0.85);
    final Paint cloudPaint = Paint()..color = cloudMain.withValues(alpha: 0.94);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + 10 * scale),
          width: 92 * scale,
          height: 28 * scale,
        ),
        Radius.circular(16 * scale),
      ),
      shadowPaint,
    );
    canvas.drawCircle(
      Offset(center.dx - 24 * scale, center.dy + 4 * scale),
      19 * scale,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + 24 * scale, center.dy + 5 * scale),
      18 * scale,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(center.dx - 4 * scale, center.dy - 7 * scale),
      25 * scale,
      cloudPaint,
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
      cloudPaint,
    );
  }

  void _drawBirdSilhouette(
    Canvas canvas,
    Offset pos,
    double wingPhase, {
    required double alpha,
  }) {
    final double flap = sin(wingPhase) * 5.0;
    final Paint birdPaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final Path path = Path()
      ..moveTo(pos.dx - 9, pos.dy - flap)
      ..quadraticBezierTo(pos.dx - 4, pos.dy - 5 - flap * 0.4, pos.dx, pos.dy)
      ..quadraticBezierTo(pos.dx + 4, pos.dy - 5 - flap * 0.4, pos.dx + 9, pos.dy - flap);
    canvas.drawPath(path, birdPaint);
  }

  void _drawDistantHills(
    Canvas canvas, {
    required double baseY,
    required double hillHeight,
    required Color color,
    required double scrollOffset,
    required double waveCount,
  }) {
    final Path path = Path()..moveTo(0, baseY + 60);
    const int steps = 40;
    for (int i = 0; i <= steps; i++) {
      final double x = (size.x / steps) * i;
      final double angle =
          ((x + scrollOffset) / max(size.x, 300.0)) * waveCount * pi * 2;
      final double y = baseY - (sin(angle) * 0.5 + 0.5) * hillHeight;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.x, baseY + 60)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Tint atmosfer halus agar jalan, pohon, dan foreground ikut berubah nuansa saat sore/senja/malam.
  void _drawAmbientWorldTint(
    Canvas canvas, {
    required _DayPalette palette,
    required EnvironmentState env,
    required bool isArMode,
    required double roadStartY,
  }) {
    final Rect tintRect = isArMode
        ? Rect.fromLTRB(0, roadStartY, size.x, size.y)
        : Offset.zero & Size(size.x, size.y);

    if (palette.worldTint.a > 0.01) {
      canvas.drawRect(tintRect, Paint()..color = palette.worldTint);
    }

    // Kabut atmosfer halus saat badai pasir atau salju
    final double sand = env.intensityOf(WeatherType.sandstorm);
    if (sand > 0.02) {
      canvas.drawRect(
        Offset.zero & Size(size.x, size.y),
        Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.22 * sand),
      );
    }
    final double snow = env.intensityOf(WeatherType.snow);
    if (snow > 0.02) {
      canvas.drawRect(
        Offset.zero & Size(size.x, size.y),
        Paint()..color = const Color(0xFFDBEAFE).withValues(alpha: 0.14 * snow),
      );
    }
  }

  /// Menggambar partikel cuaca aktif (Hujan, Angin+Daun, Salju, Badai Pasir, & Kilat).
  void _drawWeatherEffects(
    Canvas canvas, {
    required EnvironmentState env,
    required double groundScreenY,
    required bool isArMode,
  }) {
    // 1. Hujan (tetesan miring berlapis + percikan kecil di aspal + kilat sesekali)
    final double rain = env.intensityOf(WeatherType.rain);
    if (rain > 0.02) {
      final Paint dropPaint = Paint()
        ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.65 * rain)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      final Paint splashPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45 * rain)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;

      const int dropCount = 52;
      for (int i = 0; i < dropCount; i++) {
        final double speed = 520.0 + (i % 5) * 95.0;
        final double len = 14.0 + (i % 4) * 5.0;
        final double x0 = ((i * 97.3) - _ambientTime * 190.0) % (size.x + 120.0) - 40.0;
        final double y0 = ((i * 61.7) + _ambientTime * speed) % (size.y + 40.0) - 20.0;
        canvas.drawLine(Offset(x0, y0), Offset(x0 - len * 0.35, y0 + len), dropPaint);
      }

      // Percikan tipis di permukaan aspal
      for (int i = 0; i < 10; i++) {
        final double phase = (_ambientTime * 4.2 + i * 0.73) % 1.0;
        final double sx = ((i * 113.0 + _ambientTime * 90.0) % size.x);
        final double sy = groundScreenY + ((i % 3) - 1) * 14.0;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(sx, sy), width: 14.0 * phase, height: 5.0 * phase),
          splashPaint,
        );
      }

      if (_lightningAlpha > 0.01 && !isArMode) {
        canvas.drawRect(
          Offset.zero & Size(size.x, size.y),
          Paint()..color = Colors.white.withValues(alpha: _lightningAlpha),
        );
      }
    }

    // 2. Berangin (garis angin cepat + daun-daun hijau & oranye berputar melayang)
    final double windy = env.intensityOf(WeatherType.windy);
    if (windy > 0.02) {
      final Paint streakPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.34 * windy)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 14; i++) {
        final double speed = 420.0 + (i % 4) * 110.0;
        final double len = 46.0 + (i % 3) * 28.0;
        final double x = size.x + 80.0 - ((i * 149.0 + _ambientTime * speed) % (size.x + 180.0));
        final double y = 40.0 + ((i * 83.0) % max(120.0, size.y - 80.0)) +
            sin(_ambientTime * 3.0 + i) * 10.0;
        canvas.drawLine(Offset(x, y), Offset(x + len, y - 4.0), streakPaint);
      }

      for (int i = 0; i < 16; i++) {
        final double speed = 260.0 + (i % 4) * 55.0;
        final double lx = size.x + 40.0 - ((i * 127.0 + _ambientTime * speed) % (size.x + 80.0));
        final double ly = ((i * 71.0 + _ambientTime * 68.0) % size.y) +
            sin(_ambientTime * 4.5 + i) * 18.0;
        final Color leafColor = i % 3 == 0
            ? const Color(0xFFFB923C)
            : (i % 3 == 1 ? const Color(0xFF84CC16) : const Color(0xFFFACC15));
        canvas.save();
        canvas.translate(lx, ly);
        canvas.rotate(_ambientTime * (3.0 + i % 3) + i);
        canvas.drawOval(
          const Rect.fromLTWH(-7, -3.5, 14, 7),
          Paint()..color = leafColor.withValues(alpha: 0.85 * windy),
        );
        canvas.restore();
      }
    }

    // 3. Salju (kepingan putih jatuh melayang sinusoidal lembut)
    final double snow = env.intensityOf(WeatherType.snow);
    if (snow > 0.02) {
      for (int i = 0; i < 48; i++) {
        final double speedY = 68.0 + (i % 5) * 24.0;
        final double sway = sin(_ambientTime * (1.8 + (i % 3) * 0.6) + i) * 24.0;
        final double sx = (((i * 89.3) - _ambientTime * 35.0 + sway) % (size.x + 40.0)) - 20.0;
        final double sy = ((i * 53.1) + _ambientTime * speedY) % (size.y + 20.0) - 10.0;
        final double r = 2.2 + (i % 4) * 1.1;
        canvas.drawCircle(
          Offset(sx, sy),
          r,
          Paint()..color = Colors.white.withValues(alpha: (0.55 + (i % 3) * 0.14) * snow),
        );
      }
    }

    // 4. Badai Pasir (garis debu kencang & butiran pasir keemasan melesat mendatar)
    final double sand = env.intensityOf(WeatherType.sandstorm);
    if (sand > 0.02) {
      final Paint sandStreak = Paint()
        ..color = const Color(0xFFFDE68A).withValues(alpha: 0.36 * sand)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 18; i++) {
        final double speed = 560.0 + (i % 4) * 130.0;
        final double len = 54.0 + (i % 3) * 32.0;
        final double x = size.x + 90.0 - ((i * 131.0 + _ambientTime * speed) % (size.x + 200.0));
        final double y = ((i * 67.0) % size.y) + sin(_ambientTime * 5.0 + i) * 8.0;
        canvas.drawLine(Offset(x, y), Offset(x + len, y + 6.0), sandStreak);
      }

      for (int i = 0; i < 52; i++) {
        final double speed = 420.0 + (i % 5) * 85.0;
        final double px = size.x + 30.0 - ((i * 93.7 + _ambientTime * speed) % (size.x + 60.0));
        final double py = ((i * 59.3) + _ambientTime * 45.0) % size.y;
        final Color grainCol = i.isEven ? const Color(0xFFF59E0B) : const Color(0xFFFEF3C7);
        canvas.drawCircle(
          Offset(px, py),
          1.8 + (i % 3) * 0.8,
          Paint()..color = grainCol.withValues(alpha: 0.65 * sand),
        );
      }
    }
  }

  /// Menggambar lapisan foreground trotoar & taman rumput scrolling parallax di area bawah.
  void _drawForegroundScenery(
    Canvas canvas, {
    required double startY,
    required double availableHeight,
    required double uniformScale,
  }) {
    if (startY >= size.y) {
      return;
    }

    canvas.drawRect(
      Rect.fromLTRB(0, startY, size.x, size.y + 12.0),
      Paint()..color = const Color(0xFF407014),
    );

    final Sprite? fgSprite = _sprites[AssetPaths.backgroundRoadForeground];
    if (fgSprite == null) {
      return;
    }

    final double tileWidth = max(size.x, GameConfig.worldWidth * uniformScale);
    final double tileHeight = max(availableHeight, tileWidth * (340.0 / 1024.0));
    final double normalizedOffset =
        (viewModel.engine.foregroundOffset / GameConfig.worldWidth) * tileWidth;

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, startY, size.x, size.y + 12.0));
    fgSprite.render(
      canvas,
      position: Vector2(-normalizedOffset, startY),
      size: Vector2(tileWidth + 2.0, tileHeight),
    );
    fgSprite.render(
      canvas,
      position: Vector2(tileWidth - normalizedOffset, startY),
      size: Vector2(tileWidth + 2.0, tileHeight),
    );
    canvas.restore();
  }

  void _drawScrollingBackground(Canvas canvas) {
    final Sprite? bgSprite = _sprites[AssetPaths.backgroundRoad];
    if (bgSprite == null) {
      return;
    }

    canvas.save();
    canvas.clipRect(
      const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
    );

    final double offset = viewModel.engine.backgroundOffset;
    bgSprite.render(
      canvas,
      position: Vector2(-offset, 0),
      size: Vector2(GameConfig.worldWidth + 2, GameConfig.worldHeight),
    );
    bgSprite.render(
      canvas,
      position: Vector2(GameConfig.worldWidth - offset, 0),
      size: Vector2(GameConfig.worldWidth + 2, GameConfig.worldHeight),
    );

    canvas.restore();
  }

  void _drawObstacles(Canvas canvas) {
    for (final ObstacleEntity obstacle in viewModel.engine.obstacles) {
      final Sprite? sprite = _sprites[obstacle.type.assetPath];
      if (sprite == null) {
        continue;
      }

      final Paint shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.30);
      canvas.drawOval(
        Rect.fromLTWH(
          obstacle.x + (obstacle.width * 0.12),
          GameConfig.groundY - 7,
          obstacle.width * 0.76,
          14,
        ),
        shadowPaint,
      );

      sprite.render(
        canvas,
        position: Vector2(obstacle.x, obstacle.topY),
        size: Vector2(obstacle.width, obstacle.height),
      );
    }
  }

  void _drawDustParticles(Canvas canvas) {
    for (final _DustParticle p in _dustParticles) {
      final double alpha = (1.0 - (p.age / p.maxAge)).clamp(0.0, 1.0);
      final Paint paint = Paint()
        ..color = p.color.withValues(alpha: alpha * 0.78);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
    }
  }

  void _drawRunner(Canvas canvas, {required double nightIntensity}) {
    final RunnerEntity runner = viewModel.engine.runner;
    final String spriteKey = switch (runner.pose) {
      RunnerPose.pedal1 => AssetPaths.cyclistPedal1,
      RunnerPose.pedal2 => AssetPaths.cyclistPedal2,
      RunnerPose.pedal3 => AssetPaths.cyclistPedal3,
      RunnerPose.pedal4 => AssetPaths.cyclistPedal4,
      RunnerPose.jumping => AssetPaths.cyclistJump,
      RunnerPose.landing => AssetPaths.cyclistLand,
    };
    final Sprite? sprite = _sprites[spriteKey];
    if (sprite == null) {
      return;
    }

    final double altitude = (GameConfig.groundY - runner.bottomY).clamp(0, 260);
    final double landingBoost = runner.landingProgress * 0.16;
    final double shadowScale =
        (1.0 - (altitude / 320.0) + landingBoost).clamp(0.35, 1.18);
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.34 * shadowScale.clamp(0.3, 1.0));
    final double shadowW = runner.width * 0.74 * shadowScale;
    final double shadowH = 16.0 * shadowScale;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(runner.x + runner.width * 0.5, GameConfig.groundY - 12),
        width: shadowW,
        height: shadowH,
      ),
      shadowPaint,
    );

    // Sorot lampu depan sepeda menyala otomatis saat senja akhir / malam hari!
    if (nightIntensity > 0.12) {
      final Offset lampOrigin = Offset(
        runner.x + runner.width * 0.74,
        runner.bottomY - runner.height * 0.42,
      );
      final Path beamPath = Path()
        ..moveTo(lampOrigin.dx, lampOrigin.dy - 5)
        ..lineTo(lampOrigin.dx + 270, lampOrigin.dy - 52)
        ..lineTo(lampOrigin.dx + 270, lampOrigin.dy + 58)
        ..lineTo(lampOrigin.dx, lampOrigin.dy + 7)
        ..close();
      final Paint beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            const Color(0xFFFEF08A).withValues(alpha: 0.55 * nightIntensity),
            const Color(0xFFFEF08A).withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromLTWH(lampOrigin.dx, lampOrigin.dy - 60, 270, 120),
        );
      canvas.drawPath(beamPath, beamPaint);
      canvas.drawCircle(
        lampOrigin,
        6.0,
        Paint()..color = const Color(0xFFFEF9C3).withValues(alpha: 0.9 * nightIntensity),
      );
    }

    double scaleX = 1.0;
    double scaleY = 1.0;
    if (_jumpStretchRemaining > 0 && !runner.isGrounded) {
      final double t = (_jumpStretchRemaining / 0.14).clamp(0.0, 1.0);
      scaleX = 1.0 - (0.08 * t);
      scaleY = 1.0 + (0.10 * t);
    } else if (runner.landingProgress > 0) {
      final double t = runner.landingProgress;
      scaleX = 1.0 + (0.10 * t);
      scaleY = 1.0 - (0.09 * t);
    }

    final double tiltAngle = runner.isGrounded
        ? 0.0
        : (runner.velocityY / 6200.0).clamp(-0.10, 0.16);

    canvas.save();
    final double pivotX = runner.x + (runner.width * 0.5);
    final double pivotY = runner.bottomY;
    canvas.translate(pivotX, pivotY);
    canvas.rotate(tiltAngle);
    canvas.scale(scaleX, scaleY);
    sprite.render(
      canvas,
      position: Vector2(-runner.width * 0.5, -runner.height),
      size: Vector2(runner.width, runner.height),
    );
    canvas.restore();
  }

  void _drawScorePopups(Canvas canvas) {
    for (final _ScorePopup popup in _scorePopups) {
      final double progress = (popup.age / _ScorePopup.duration).clamp(0.0, 1.0);
      final double opacity = (1.0 - progress).clamp(0.0, 1.0);
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: '+1',
          style: TextStyle(
            color: const Color(0xFF4ADE80).withValues(alpha: opacity),
            fontSize: 32,
            fontWeight: FontWeight.w900,
            shadows: <Shadow>[
              Shadow(
                color: Colors.black.withValues(alpha: 0.75 * opacity),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(popup.x - tp.width / 2, popup.y));
    }
  }

  void _spawnTakeoffDust(RunnerEntity runner) {
    for (int i = 0; i < 6; i++) {
      _dustParticles.add(
        _DustParticle(
          x: runner.x + 24.0 + (_fxRandom.nextDouble() * 44.0),
          y: GameConfig.groundY - 12.0,
          vx: -110.0 - (_fxRandom.nextDouble() * 90.0),
          vy: -45.0 - (_fxRandom.nextDouble() * 65.0),
          radius: 5.0 + (_fxRandom.nextDouble() * 4.0),
          maxAge: 0.28 + (_fxRandom.nextDouble() * 0.14),
          color: const Color(0xFFE2E8F0),
        ),
      );
    }
  }

  void _spawnLandingDust(RunnerEntity runner) {
    for (int i = 0; i < 8; i++) {
      final double dir = i.isEven ? -1.0 : 1.0;
      _dustParticles.add(
        _DustParticle(
          x: runner.x + (runner.width * 0.5) + (dir * 12.0),
          y: GameConfig.groundY - 11.0,
          vx: dir * (70.0 + _fxRandom.nextDouble() * 95.0) - 45.0,
          vy: -55.0 - (_fxRandom.nextDouble() * 60.0),
          radius: 5.5 + (_fxRandom.nextDouble() * 4.5),
          maxAge: 0.32 + (_fxRandom.nextDouble() * 0.14),
          color: const Color(0xFFF1F5F9),
        ),
      );
    }
  }

  void _spawnCrashDust(RunnerEntity runner) {
    for (int i = 0; i < 10; i++) {
      final double angle = _fxRandom.nextDouble() * pi * 2;
      final double speed = 80.0 + (_fxRandom.nextDouble() * 140.0);
      _dustParticles.add(
        _DustParticle(
          x: runner.x + (runner.width * 0.55),
          y: runner.bottomY - 36.0,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 40.0,
          radius: 6.0 + (_fxRandom.nextDouble() * 5.0),
          maxAge: 0.36 + (_fxRandom.nextDouble() * 0.16),
          color: i.isEven ? const Color(0xFFFACC15) : const Color(0xFFF87171),
        ),
      );
    }
  }
}
