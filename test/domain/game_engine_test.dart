import 'dart:math';

import 'package:wink_wheelie/core/constants/game_config.dart';
import 'package:wink_wheelie/domain/entities/game_status.dart';
import 'package:wink_wheelie/domain/entities/obstacle_entity.dart';
import 'package:wink_wheelie/domain/entities/obstacle_type.dart';
import 'package:wink_wheelie/domain/entities/runner_entity.dart';
import 'package:wink_wheelie/domain/services/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameEngine (Fisika, Collision, Skor, Randomizer, & State Machine)', () {
    test('status awal adalah ready dengan skor 0 dan karakter di tanah', () {
      final GameEngine engine = GameEngine(random: Random(42));

      expect(engine.status, GameStatus.ready);
      expect(engine.score, 0);
      expect(engine.runner.isGrounded, isTrue);
      expect(engine.obstacles, isEmpty);
    });

    test('BUG-01 Fix: tabrakan langsung memicu gameOver tanpa skor palsu', () {
      final GameEngine engine = GameEngine(random: Random(1));
      engine.start();

      // Letakkan rintangan tepat bertabrakan dengan pesepeda yang sedang di tanah
      engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 1,
          type: ObstacleType.woodenBox,
          x: GameConfig.runnerX + 20.0,
          groundY: GameConfig.groundY,
        ),
      ]);

      final GameStepResult result = engine.update(0.016);

      expect(result.collided, isTrue);
      expect(result.scored, isFalse);
      expect(engine.status, GameStatus.gameOver);
      expect(engine.score, 0);
    });

    test('melompat melewati rintangan menambah skor tepat 1x tanpa tabrakan', () {
      final GameEngine engine = GameEngine(random: Random(2));
      engine.start();

      // Tempatkan rintangan sedikit di depan pesepeda
      engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 1,
          type: ObstacleType.banana,
          x: GameConfig.runnerX + 120.0,
          groundY: GameConfig.groundY,
        ),
      ]);

      // Picu lompatan tepat sebelum rintangan tiba
      expect(engine.triggerJump(), isTrue);

      int totalScoredEvents = 0;
      for (int i = 0; i < 60; i++) {
        final GameStepResult res = engine.update(0.016);
        if (res.scored) {
          totalScoredEvents++;
        }
      }

      expect(engine.status, GameStatus.playing);
      expect(totalScoredEvents, 1);
      expect(engine.score, 1);
    });

    test('BUG-02 Fix: skor dapat melampaui batas 5 tanpa wrap-around ke 0', () {
      final GameEngine engine = GameEngine(random: Random(3));
      engine.start();

      for (int i = 1; i <= 12; i++) {
        // Rintangan sudah melewati sisi kiri pesepeda -> sah mendapat skor
        engine.injectObstaclesForTesting(<ObstacleEntity>[
          ObstacleEntity(
            id: i,
            type: ObstacleType.banana,
            x: GameConfig.runnerX - 150.0,
            groundY: GameConfig.groundY,
          ),
        ]);
        engine.update(0.016);
      }

      expect(engine.score, 12);
    });

    test('BUG-03 Fix: randomizer memilih seluruh 4 tipe rintangan secara merata', () {
      final GameEngine engine = GameEngine(random: Random(99));
      engine.start();

      final Set<ObstacleType> seenTypes = <ObstacleType>{};
      for (int step = 0; step < 500; step++) {
        // Jaga agar pesepeda melompat/hindari tabrakan dengan membersihkan obstacle dekat
        engine.update(0.04);
        for (final ObstacleEntity obstacle in engine.obstacles) {
          seenTypes.add(obstacle.type);
        }
        if (engine.status == GameStatus.gameOver) {
          engine.restart();
        }
      }

      expect(seenTypes, equals(ObstacleType.values.toSet()));
    });

    test('BUG-04 Fix: loop berhenti total saat paused & gameOver, restart cukup 1x',
        () {
      final GameEngine engine = GameEngine(random: Random(4));
      engine.start();
      engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 10,
          type: ObstacleType.trafficCone,
          x: 700.0,
          groundY: GameConfig.groundY,
        ),
      ]);

      engine.pause();
      final double bgBeforePause = engine.backgroundOffset;
      final double obstacleXBeforePause = engine.obstacles.first.x;
      engine.update(0.05);

      expect(engine.backgroundOffset, bgBeforePause);
      expect(engine.obstacles.first.x, obstacleXBeforePause);

      // Simulasikan tabrakan -> gameOver -> update tidak boleh menggeser latar
      engine.resume();
      engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 11,
          type: ObstacleType.roadSpikes,
          x: GameConfig.runnerX + 10.0,
          groundY: GameConfig.groundY,
        ),
      ]);
      engine.update(0.016);
      expect(engine.status, GameStatus.gameOver);

      final double bgAtGameOver = engine.backgroundOffset;
      engine.update(0.05);
      expect(engine.backgroundOffset, bgAtGameOver);

      // 1x restart langsung siap bermain dari awal
      engine.restart();
      expect(engine.status, GameStatus.playing);
      expect(engine.score, 0);
      expect(engine.obstacles, isEmpty);
      expect(engine.runner.isGrounded, isTrue);
    });

    test(
        'BUG-05 Fix: double-blink tidak memotong lompatan, siklus gowes 4-frame, lompat, & mendarat',
        () {
      final GameEngine engine = GameEngine(random: Random(5));
      engine.start();

      // Verifikasi siklus gowes 4 frame (pedal1 -> pedal2 -> pedal3 -> pedal4)
      expect(engine.runner.pose, RunnerPose.pedal1);
      for (int i = 0; i < 2; i++) {
        engine.update(0.045); // total 0.09s -> pedal2
      }
      expect(engine.runner.pose, RunnerPose.pedal2);

      for (int i = 0; i < 2; i++) {
        engine.update(0.045); // total 0.18s -> pedal3
      }
      expect(engine.runner.pose, RunnerPose.pedal3);

      for (int i = 0; i < 2; i++) {
        engine.update(0.045); // total 0.27s -> pedal4
      }
      expect(engine.runner.pose, RunnerPose.pedal4);

      // Mulai melompat
      expect(engine.triggerJump(), isTrue);
      engine.update(0.04);
      expect(engine.runner.isGrounded, isFalse);
      expect(engine.runner.pose, RunnerPose.jumping);

      final double velocityMidAir = engine.runner.velocityY;
      // Kedipan kedua saat naik di udara tidak mereset velocityY
      expect(engine.triggerJump(), isFalse);
      expect(engine.runner.velocityY, velocityMidAir);

      // Jalankan simulasi hingga menyentuh tanah kembali -> memicu landed & pose landing
      bool detectedLand = false;
      for (int i = 0; i < 40; i++) {
        final GameStepResult step = engine.update(0.03);
        if (step.landed) {
          detectedLand = true;
          break;
        }
      }
      expect(detectedLand, isTrue);
      expect(engine.runner.isGrounded, isTrue);
      expect(engine.runner.pose, RunnerPose.landing);

      // Setelah melewati durasi pose mendarat (0.15s), kembali ke siklus gowes
      for (int i = 0; i < 5; i++) {
        engine.update(0.04);
      }
      expect(
        engine.runner.pose,
        isNot(anyOf(RunnerPose.jumping, RunnerPose.landing)),
      );
    });

    test('difficulty scaling meningkatkan kecepatan gulir sesuai skor hingga batas max',
        () {
      final GameEngine engine = GameEngine(random: Random(6));
      engine.start();
      final double speedAtZero = engine.scrollSpeed;

      for (int i = 1; i <= 40; i++) {
        engine.injectObstaclesForTesting(<ObstacleEntity>[
          ObstacleEntity(
            id: i,
            type: ObstacleType.woodenBox,
            x: GameConfig.runnerX - 150.0,
            groundY: GameConfig.groundY,
          ),
        ]);
        engine.update(0.016);
      }

      expect(engine.scrollSpeed, greaterThan(speedAtZero));
      expect(engine.scrollSpeed, lessThanOrEqualTo(GameConfig.maxScrollSpeed));
    });
  });
}
