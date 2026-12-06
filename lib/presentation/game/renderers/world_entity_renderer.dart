import 'dart:math';

import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/asset_paths.dart';
import '../../../core/constants/game_config.dart';
import '../../../domain/entities/obstacle_entity.dart';
import '../../../domain/entities/obstacle_type.dart';
import '../../../domain/entities/run_events.dart';
import '../../../domain/entities/runner_entity.dart';
import '../../../domain/entities/world_snapshot.dart';

/// Popup teks dinamis hasil event gameplay (skor, near-miss, smash, stage up).
class _FloatingFeedback {
  _FloatingFeedback({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
    this.fontSize = 30.0,
    this.duration = 0.78,
  });

  final String text;
  double x;
  double y;
  final Color color;
  final double fontSize;
  final double duration;
  double age = 0.0;

  bool get isExpired => age >= duration;
}

class _FxParticle {
  _FxParticle({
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

/// Sub-renderer internal untuk lintasan, 9 tipe objek, Runner + aura Skill, partikel, & popup event.
class WorldEntityRenderer {
  WorldEntityRenderer({Random? random}) : _random = random ?? Random();

  final Random _random;
  final Paint _fillPaint = Paint();
  final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  final TextPainter _textPainter = TextPainter(textDirection: TextDirection.ltr);

  final List<_FloatingFeedback> _popups = <_FloatingFeedback>[];
  final List<_FxParticle> _particles = <_FxParticle>[];

  double _shakeRemaining = 0.0;
  double _jumpStretchRemaining = 0.0;

  double get shakeRemaining => _shakeRemaining;

  /// Pemetaan tunggal `ObstacleType -> AssetPaths` di lapisan tampilan (bebas bocor ke domain).
  static String spriteKeyForObstacle(ObstacleType type) {
    return switch (type) {
      ObstacleType.woodenBox => AssetPaths.obstacleWoodenBox,
      ObstacleType.banana => AssetPaths.obstacleBanana,
      ObstacleType.trafficCone => AssetPaths.obstacleTrafficCone,
      ObstacleType.roadSpikes => AssetPaths.obstacleRoadSpikes,
      ObstacleType.aerialDrone => AssetPaths.obstacleAerialDrone,
      ObstacleType.rollingTire => AssetPaths.obstacleRollingTire,
      ObstacleType.fragileCrate => AssetPaths.obstacleFragileCrate,
      ObstacleType.jumpRamp => AssetPaths.obstacleJumpRamp,
      ObstacleType.energyBattery => AssetPaths.collectibleEnergyBattery,
    };
  }

  /// Menyalurkan daftar [RunEvent] dari simulasi menjadi efek partikel, getar layar, & popup teks.
  void consumeEvents(List<RunEvent> events, RunnerEntity runner) {
    for (final RunEvent event in events) {
      switch (event) {
        case RunnerJumpedEvent(isDoubleJump: final bool dj, fromRamp: final bool ramp):
          _jumpStretchRemaining = 0.14;
          _spawnDust(
            runner,
            count: ramp ? 10 : 6,
            color: dj
                ? const Color(0xFF38BDF8)
                : (ramp ? const Color(0xFF4ADE80) : const Color(0xFFE2E8F0)),
          );
          if (ramp) {
            _popups.add(
              _FloatingFeedback(
                text: 'BOOST!',
                x: runner.centerX,
                y: runner.topY - 24.0,
                color: const Color(0xFF4ADE80),
                fontSize: 28.0,
              ),
            );
          }
        case RunnerLandedEvent():
          _spawnDust(runner, count: 7, color: const Color(0xFFF1F5F9));
        case SkillActivatedEvent():
          _spawnBurst(
            x: runner.centerX,
            y: runner.centerY,
            count: 10,
            colorA: const Color(0xFF38BDF8),
            colorB: const Color(0xFFFDE047),
          );
        case ObstacleClearedEvent(
            points: final int pts,
            x: final double x,
            y: final double y,
            comboMultiplier: final int mult,
          ):
          _popups.add(
            _FloatingFeedback(
              text: mult > 1 ? '+$pts (x$mult)' : '+$pts',
              x: x,
              y: y,
              color: mult > 1
                  ? const Color(0xFFFACC15)
                  : const Color(0xFF4ADE80),
              fontSize: mult > 1 ? 30.0 : 28.0,
            ),
          );
        case NearMissEvent(
            bonusPoints: final int bonus,
            x: final double x,
            y: final double y,
          ):
          _popups.add(
            _FloatingFeedback(
              text: 'NEAR MISS +$bonus',
              x: x,
              y: y,
              color: const Color(0xFF38BDF8),
              fontSize: 24.0,
              duration: 0.90,
            ),
          );
        case ObstacleSmashedEvent(
            bonusPoints: final int bonus,
            x: final double x,
            y: final double y,
          ):
          _shakeRemaining = 0.14;
          _spawnBurst(
            x: x,
            y: y,
            count: 12,
            colorA: const Color(0xFFF59E0B),
            colorB: const Color(0xFF38BDF8),
          );
          _popups.add(
            _FloatingFeedback(
              text: 'SMASH +$bonus!',
              x: x,
              y: y - 28.0,
              color: const Color(0xFFFB923C),
              fontSize: 30.0,
            ),
          );
        case CollectiblePickedEvent(
            bonusPoints: final int bonus,
            x: final double x,
            y: final double y,
          ):
          _spawnBurst(
            x: x,
            y: y,
            count: 10,
            colorA: const Color(0xFF22D3EE),
            colorB: const Color(0xFFFDE047),
          );
          _popups.add(
            _FloatingFeedback(
              text: 'ENERGI +$bonus',
              x: x,
              y: y - 22.0,
              color: const Color(0xFF22D3EE),
              fontSize: 26.0,
            ),
          );
        case ShieldAbsorbedHitEvent(x: final double x, y: final double y):
          _shakeRemaining = 0.18;
          _spawnBurst(
            x: x,
            y: y,
            count: 14,
            colorA: const Color(0xFF38BDF8),
            colorB: Colors.white,
          );
          _popups.add(
            _FloatingFeedback(
              text: 'SHIELD!',
              x: runner.centerX,
              y: runner.topY - 26.0,
              color: const Color(0xFF38BDF8),
              fontSize: 30.0,
            ),
          );
        case StageAdvancedEvent(
            stageNumber: final int num,
            stageName: final String name,
          ):
          _popups.add(
            _FloatingFeedback(
              text: 'STAGE $num · ${name.toUpperCase()}',
              x: GameConfig.worldWidth * 0.5,
              y: 190.0,
              color: const Color(0xFFFDE047),
              fontSize: 34.0,
              duration: 1.5,
            ),
          );
        case RunnerCrashedEvent():
          _shakeRemaining = 0.28;
          _spawnBurst(
            x: runner.centerX,
            y: runner.bottomY - 36.0,
            count: 14,
            colorA: const Color(0xFFFACC15),
            colorB: const Color(0xFFF87171),
          );
      }
    }
  }

  void updateFx(double dt) {
    if (_shakeRemaining > 0) {
      _shakeRemaining = max(0.0, _shakeRemaining - dt);
    }
    if (_jumpStretchRemaining > 0) {
      _jumpStretchRemaining = max(0.0, _jumpStretchRemaining - dt);
    }
    for (final _FloatingFeedback popup in _popups) {
      popup.age += dt;
      popup.y -= 68.0 * dt;
    }
    _popups.removeWhere((_FloatingFeedback p) => p.isExpired);

    for (final _FxParticle p in _particles) {
      p.age += dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 420.0 * dt;
    }
    _particles.removeWhere((_FxParticle p) => p.isExpired);
  }

  Offset computeShakeOffset() {
    if (_shakeRemaining <= 0) {
      return Offset.zero;
    }
    final double intensity = (_shakeRemaining / 0.28) * 10.0;
    return Offset(
      (_random.nextDouble() * 2 - 1) * intensity,
      (_random.nextDouble() * 2 - 1) * intensity,
    );
  }

  void renderForeground(
    Canvas canvas, {
    required Size screenSize,
    required double startY,
    required double availableHeight,
    required double uniformScale,
    required double foregroundOffset,
    required Map<String, Sprite> sprites,
  }) {
    if (startY >= screenSize.height) {
      return;
    }
    _fillPaint.color = const Color(0xFF407014);
    canvas.drawRect(
      Rect.fromLTRB(0, startY, screenSize.width, screenSize.height + 12.0),
      _fillPaint,
    );

    final Sprite? fgSprite = sprites[AssetPaths.backgroundRoadForeground];
    if (fgSprite == null) {
      return;
    }

    final double tileWidth =
        max(screenSize.width, GameConfig.worldWidth * uniformScale);
    final double tileHeight =
        max(availableHeight, tileWidth * (340.0 / 1024.0));
    final double normalizedOffset =
        (foregroundOffset / GameConfig.worldWidth) * tileWidth;

    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(0, startY, screenSize.width, screenSize.height + 12.0),
    );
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

  void renderWorld(
    Canvas canvas, {
    required WorldSnapshot snapshot,
    required double ambientTime,
    required Map<String, Sprite> sprites,
  }) {
    _renderScrollingRoad(canvas, snapshot.backgroundOffset, sprites);
    _renderObstacles(canvas, snapshot.obstacles, ambientTime, sprites);
    _renderParticles(canvas);
    _renderRunner(
      canvas,
      runner: snapshot.runner,
      nightIntensity: snapshot.environment.nightIntensity,
      ambientTime: ambientTime,
      sprites: sprites,
    );
    _renderPopups(canvas);
  }

  void _renderScrollingRoad(
    Canvas canvas,
    double offset,
    Map<String, Sprite> sprites,
  ) {
    final Sprite? bgSprite = sprites[AssetPaths.backgroundRoad];
    if (bgSprite == null) {
      return;
    }
    canvas.save();
    canvas.clipRect(
      const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
    );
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

  void _renderObstacles(
    Canvas canvas,
    List<ObstacleEntity> obstacles,
    double ambientTime,
    Map<String, Sprite> sprites,
  ) {
    for (final ObstacleEntity obstacle in obstacles) {
      final Sprite? sprite = sprites[spriteKeyForObstacle(obstacle.type)];
      if (sprite == null) {
        continue;
      }

      // Bayangan di tanah mengecil secara proporsional untuk objek melayang
      final double altitudeScale =
          (1.0 - (obstacle.altitude / 280.0)).clamp(0.35, 1.0);
      _fillPaint.color = Colors.black.withValues(alpha: 0.28 * altitudeScale);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(obstacle.centerX, GameConfig.groundY - 4),
          width: obstacle.width * 0.76 * altitudeScale,
          height: 13.0 * altitudeScale,
        ),
        _fillPaint,
      );

      // Efek animasi gerak khusus untuk Drone (melayang), Baterai (berdenyut), & Ban (berputar)
      if (obstacle.type == ObstacleType.rollingTire) {
        canvas.save();
        canvas.translate(obstacle.centerX, obstacle.centerY);
        canvas.rotate(-ambientTime * 11.0);
        sprite.render(
          canvas,
          position: Vector2(-obstacle.width * 0.5, -obstacle.height * 0.5),
          size: Vector2(obstacle.width, obstacle.height),
        );
        canvas.restore();
        continue;
      }

      final double bobY = (obstacle.type == ObstacleType.aerialDrone ||
              obstacle.type == ObstacleType.energyBattery)
          ? sin(ambientTime * 6.0 + obstacle.id) * 6.0
          : 0.0;

      // Halo pemindai tipis agar Drone Udara selalu mencolok di semua kondisi cuaca & malam
      if (obstacle.type == ObstacleType.aerialDrone) {
        final Offset droneCenter =
            Offset(obstacle.centerX, obstacle.centerY + bobY);
        _fillPaint.color = const Color(0xFFFEF08A).withValues(alpha: 0.22);
        canvas.drawOval(
          Rect.fromCenter(
            center: droneCenter,
            width: obstacle.width * 1.18,
            height: obstacle.height * 1.18,
          ),
          _fillPaint,
        );
      }

      sprite.render(
        canvas,
        position: Vector2(obstacle.x, obstacle.topY + bobY),
        size: Vector2(obstacle.width, obstacle.height),
      );
    }
  }

  void _renderParticles(Canvas canvas) {
    for (final _FxParticle p in _particles) {
      final double alpha = (1.0 - (p.age / p.maxAge)).clamp(0.0, 1.0);
      _fillPaint.color = p.color.withValues(alpha: alpha * 0.80);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, _fillPaint);
    }
  }

  void _renderRunner(
    Canvas canvas, {
    required RunnerEntity runner,
    required double nightIntensity,
    required double ambientTime,
    required Map<String, Sprite> sprites,
  }) {
    final String spriteKey = switch (runner.pose) {
      RunnerPose.pedal1 => AssetPaths.cyclistPedal1,
      RunnerPose.pedal2 => AssetPaths.cyclistPedal2,
      RunnerPose.pedal3 => AssetPaths.cyclistPedal3,
      RunnerPose.pedal4 => AssetPaths.cyclistPedal4,
      RunnerPose.jumping => AssetPaths.cyclistJump,
      RunnerPose.landing => AssetPaths.cyclistLand,
    };
    final Sprite? sprite = sprites[spriteKey];
    if (sprite == null) {
      return;
    }

    // Bayangan dinamis
    final double altitude = (GameConfig.groundY - runner.bottomY).clamp(0, 260);
    final double shadowScale =
        (1.0 - (altitude / 320.0) + runner.landingProgress * 0.16)
            .clamp(0.35, 1.18);
    _fillPaint.color =
        Colors.black.withValues(alpha: 0.34 * shadowScale.clamp(0.3, 1.0));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(runner.centerX, GameConfig.groundY - 12),
        width: runner.width * 0.74 * shadowScale,
        height: 16.0 * shadowScale,
      ),
      _fillPaint,
    );

    // Jejak kecepatan neon saat Wheelie Dash aktif
    if (runner.isDashing) {
      for (int i = 1; i <= 3; i++) {
        _fillPaint.color =
            const Color(0xFF38BDF8).withValues(alpha: 0.34 - (i * 0.09));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              runner.x - (i * 26.0),
              runner.topY + 18.0 + (i * 5.0),
              54.0,
              14.0,
            ),
            const Radius.circular(8),
          ),
          _fillPaint,
        );
      }
    }

    // Sorot lampu depan saat senja/malam
    if (nightIntensity > 0.12) {
      final Offset lamp = Offset(
        runner.x + runner.width * 0.74,
        runner.bottomY - runner.height * 0.42,
      );
      final Path beam = Path()
        ..moveTo(lamp.dx, lamp.dy - 5)
        ..lineTo(lamp.dx + 270, lamp.dy - 52)
        ..lineTo(lamp.dx + 270, lamp.dy + 58)
        ..lineTo(lamp.dx, lamp.dy + 7)
        ..close();
      _fillPaint.shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          const Color(0xFFFEF08A).withValues(alpha: 0.55 * nightIntensity),
          const Color(0xFFFEF08A).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(lamp.dx, lamp.dy - 60, 270, 120));
      canvas.drawPath(beam, _fillPaint);
      _fillPaint.shader = null;
      _fillPaint.color =
          const Color(0xFFFEF9C3).withValues(alpha: 0.9 * nightIntensity);
      canvas.drawCircle(lamp, 6.0, _fillPaint);
    }

    // Kedip halus saat invulnerability pasca Shield pecah
    final bool hideForBlink =
        runner.isInvulnerable && ((ambientTime * 18.0).floor().isEven);
    if (!hideForBlink) {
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

      final double tiltAngle = runner.isDashing
          ? -0.14
          : (runner.isGrounded
              ? 0.0
              : (runner.velocityY / 6200.0).clamp(-0.10, 0.16));

      canvas.save();
      canvas.translate(runner.centerX, runner.bottomY);
      canvas.rotate(tiltAngle);
      canvas.scale(scaleX, scaleY);
      sprite.render(
        canvas,
        position: Vector2(-runner.width * 0.5, -runner.height),
        size: Vector2(runner.width, runner.height),
      );
      canvas.restore();
    }

    // Gelembung aura Energy Shield berdenyut
    if (runner.hasShield) {
      final double pulse = 1.0 + sin(ambientTime * 7.0) * 0.04;
      final double r = 70.0 * pulse;
      final Offset c = Offset(runner.centerX, runner.centerY);
      _fillPaint.color = const Color(0xFF38BDF8).withValues(alpha: 0.18);
      canvas.drawCircle(c, r, _fillPaint);
      _strokePaint
        ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.85)
        ..strokeWidth = 3.5;
      canvas.drawCircle(c, r, _strokePaint);
    }
  }

  void _renderPopups(Canvas canvas) {
    for (final _FloatingFeedback popup in _popups) {
      final double progress = (popup.age / popup.duration).clamp(0.0, 1.0);
      final double opacity = (1.0 - progress).clamp(0.0, 1.0);
      _textPainter.text = TextSpan(
        text: popup.text,
        style: TextStyle(
          color: popup.color.withValues(alpha: opacity),
          fontSize: popup.fontSize,
          fontWeight: FontWeight.w900,
          shadows: <Shadow>[
            Shadow(
              color: Colors.black.withValues(alpha: 0.78 * opacity),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      );
      _textPainter.layout();
      _textPainter.paint(
        canvas,
        Offset(popup.x - (_textPainter.width * 0.5), popup.y),
      );
    }
  }

  void _spawnDust(RunnerEntity runner, {required int count, required Color color}) {
    for (int i = 0; i < count; i++) {
      _particles.add(
        _FxParticle(
          x: runner.x + 24.0 + (_random.nextDouble() * 48.0),
          y: runner.bottomY - 10.0,
          vx: -90.0 + ((_random.nextDouble() - 0.5) * 140.0),
          vy: -45.0 - (_random.nextDouble() * 65.0),
          radius: 4.5 + (_random.nextDouble() * 4.0),
          maxAge: 0.28 + (_random.nextDouble() * 0.14),
          color: color,
        ),
      );
    }
  }

  void _spawnBurst({
    required double x,
    required double y,
    required int count,
    required Color colorA,
    required Color colorB,
  }) {
    for (int i = 0; i < count; i++) {
      final double angle = _random.nextDouble() * pi * 2;
      final double speed = 80.0 + (_random.nextDouble() * 150.0);
      _particles.add(
        _FxParticle(
          x: x,
          y: y,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 40.0,
          radius: 5.0 + (_random.nextDouble() * 4.5),
          maxAge: 0.34 + (_random.nextDouble() * 0.16),
          color: i.isEven ? colorA : colorB,
        ),
      );
    }
  }
}
