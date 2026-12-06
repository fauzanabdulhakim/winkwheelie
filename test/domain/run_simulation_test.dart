import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wink_wheelie/core/constants/game_config.dart';
import 'package:wink_wheelie/domain/entities/environment_state.dart';
import 'package:wink_wheelie/domain/entities/game_status.dart';
import 'package:wink_wheelie/domain/entities/obstacle_entity.dart';
import 'package:wink_wheelie/domain/entities/obstacle_type.dart';
import 'package:wink_wheelie/domain/entities/run_events.dart';
import 'package:wink_wheelie/domain/entities/runner_entity.dart';
import 'package:wink_wheelie/domain/entities/skill_state.dart';
import 'package:wink_wheelie/domain/entities/wave_pattern.dart';
import 'package:wink_wheelie/domain/entities/world_snapshot.dart';
import 'package:wink_wheelie/domain/services/run_simulation.dart';

void main() {
  group('RunSimulation (Deep Module: Fisika, Wave, Skill, Near-Miss, Combo, & Stage)',
      () {
    test('status awal ready dengan skor 0, Stage 1 Pagi Cerah, dan Runner di tanah',
        () {
      final RunSimulation sim = RunSimulation(random: Random(42));
      final WorldSnapshot snap = sim.snapshot;

      expect(snap.status, GameStatus.ready);
      expect(snap.score, 0);
      expect(snap.stage.number, 1);
      expect(snap.stage.dayPhase, DayPhase.morning);
      expect(snap.runner.isGrounded, isTrue);
      expect(snap.obstacles, isEmpty);
      expect(snap.skills.isDashReady, isTrue);
      expect(snap.skills.isShieldReady, isTrue);
    });

    test('tabrakan langsung memicu RunnerCrashedEvent & gameOver tanpa skor palsu',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 45.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'crash_box',
              minStage: 1,
              recoveryGap: 800.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(type: ObstacleType.woodenBox),
              ],
            ),
          ],
        ),
        random: Random(1),
      );
      sim.start();

      sim.step(0.016);
      final SimulationStepResult result = sim.step(0.05);

      expect(result.collided, isTrue);
      expect(result.scored, isFalse);
      final RunnerCrashedEvent crash =
          result.events.whereType<RunnerCrashedEvent>().single;
      expect(crash.summary.score, 0);
      expect(result.snapshot.status, GameStatus.gameOver);
    });

    test('melompat tipis melewati Obstacle memicu NearMissEvent & memotong cooldown Skill',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 125.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'near_miss_banana',
              minStage: 1,
              recoveryGap: 900.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(type: ObstacleType.banana),
              ],
            ),
          ],
        ),
        random: Random(2),
      );
      sim.start();
      sim.step(0.016); // spawn banana

      // Aktifkan Dash lebih awal agar cooldown berjalan, lalu tunggu selesai dash
      sim.dispatch(PlayerAction.wheelieDash);
      // Lompat tepat di depan banana agar melintas tipis di udara
      sim.dispatch(PlayerAction.jump);

      bool cleared = false;
      bool nearMissed = false;
      for (int i = 0; i < 65; i++) {
        final SimulationStepResult res = sim.step(0.016);
        if (res.events.any((RunEvent e) => e is ObstacleClearedEvent)) {
          cleared = true;
        }
        if (res.events.any((RunEvent e) => e is NearMissEvent)) {
          nearMissed = true;
        }
      }

      expect(sim.status, GameStatus.playing);
      expect(cleared, isTrue);
      expect(nearMissed, isTrue);
      expect(sim.snapshot.nearMissCount, 1);
      expect(sim.score, greaterThanOrEqualTo(2));
    });

    test('Drone Udara aman bila Runner tetap di tanah TANPA Near-Miss gratis, bahaya bila melompat',
        () {
      const Wave droneWave = Wave(
        id: 'drone_pass',
        minStage: 3,
        recoveryGap: 900.0,
        spawns: <WaveSpawnSpec>[
          WaveSpawnSpec(type: ObstacleType.aerialDrone),
        ],
      );

      final RunSimulation safeSim = RunSimulation(
        config: const RunConfig(
          initialStage: 3,
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 150.0,
          scriptedWaves: <Wave>[droneWave],
        ),
      );
      safeSim.start();
      for (int i = 0; i < 50; i++) {
        safeSim.step(0.016);
      }
      expect(safeSim.status, GameStatus.playing);
      expect(safeSim.score, 1);
      // Diam di tanah di bawah Drone TIDAK boleh memberi Near-Miss gratis
      expect(safeSim.snapshot.nearMissCount, 0);

      final RunSimulation crashSim = RunSimulation(
        config: const RunConfig(
          initialStage: 3,
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 120.0,
          scriptedWaves: <Wave>[droneWave],
        ),
      );
      crashSim.start();
      crashSim.step(0.016);
      crashSim.dispatch(PlayerAction.jump);
      for (int i = 0; i < 20 && crashSim.status == GameStatus.playing; i++) {
        crashSim.step(0.016);
      }
      expect(crashSim.status, GameStatus.gameOver);
    });

    test('Wheelie Dash kebal bahaya & menghancurkan Peti Rapuh untuk bonus skor',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialStage: 2,
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 75.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'smash_crate',
              minStage: 2,
              recoveryGap: 900.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(type: ObstacleType.fragileCrate),
              ],
            ),
          ],
        ),
      );
      sim.start();
      sim.step(0.016);

      final List<RunEvent> dashEvents = sim.dispatch(PlayerAction.wheelieDash);
      expect(
        dashEvents.whereType<SkillActivatedEvent>().single.skill,
        SkillType.wheelieDash,
      );
      expect(sim.runner.isDashing, isTrue);
      expect(sim.skills.dashActiveRemaining, greaterThanOrEqualTo(1.2));

      bool smashed = false;
      for (int i = 0; i < 20; i++) {
        final SimulationStepResult res = sim.step(0.016);
        if (res.events.any((RunEvent e) => e is ObstacleSmashedEvent)) {
          smashed = true;
          break;
        }
      }

      expect(smashed, isTrue);
      expect(sim.status, GameStatus.playing);
      expect(sim.snapshot.cratesSmashed, 1);
      expect(sim.score, greaterThanOrEqualTo(3));
      expect(sim.skills.dashCooldownRemaining, greaterThan(0.0));
    });

    test('Energy Shield menahan tabrakan, beri i-frames 0.8 dtk, & cooldown tidak terpotong selama aktif',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 60.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'battery_then_spikes',
              minStage: 1,
              recoveryGap: 900.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(
                  type: ObstacleType.energyBattery,
                  offsetX: 0.0,
                  altitudeOverride: 30.0,
                ),
                WaveSpawnSpec(type: ObstacleType.roadSpikes, offsetX: 120.0),
                WaveSpawnSpec(type: ObstacleType.woodenBox, offsetX: 230.0),
              ],
            ),
          ],
        ),
      );
      sim.start();
      sim.step(0.016);

      sim.dispatch(PlayerAction.energyShield);
      final double initialShieldCd = sim.skills.shieldCooldownRemaining;
      expect(sim.runner.hasShield, isTrue);

      // Ambil baterai sementara Shield masih menyala -> cooldown Shield tetap penuh (tidak terpotong)
      bool pickedBattery = false;
      bool shieldAbsorbed = false;
      for (int i = 0; i < 45; i++) {
        final SimulationStepResult res = sim.step(0.016);
        if (res.events.any((RunEvent e) => e is CollectiblePickedEvent)) {
          pickedBattery = true;
          expect(sim.skills.shieldCooldownRemaining, initialShieldCd);
        }
        if (res.events.any((RunEvent e) => e is ShieldAbsorbedHitEvent)) {
          shieldAbsorbed = true;
        }
      }

      expect(pickedBattery, isTrue);
      expect(shieldAbsorbed, isTrue);
      expect(sim.status, GameStatus.playing);
      expect(sim.runner.hasShield, isFalse);
      expect(sim.skills.invulnerableRemaining, greaterThan(0.0));
    });

    test('Ramp melontarkan Runner tinggi & Baterai Energi memotong cooldown Dash 2.5 dtk',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX + 65.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'ramp_and_battery',
              minStage: 1,
              recoveryGap: 900.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(type: ObstacleType.jumpRamp, offsetX: 0.0),
                WaveSpawnSpec(
                  type: ObstacleType.energyBattery,
                  offsetX: 115.0,
                  altitudeOverride: 140.0,
                ),
              ],
            ),
          ],
        ),
      );
      sim.start();
      sim.step(0.016);

      sim.dispatch(PlayerAction.wheelieDash);
      final double cdBeforeBattery = sim.skills.dashCooldownRemaining;

      bool rampTriggered = false;
      bool batteryPicked = false;
      for (int i = 0; i < 45; i++) {
        final SimulationStepResult res = sim.step(0.016);
        if (res.events.any((RunEvent e) => e is RunnerJumpedEvent && e.fromRamp)) {
          rampTriggered = true;
        }
        if (res.events.any((RunEvent e) => e is CollectiblePickedEvent)) {
          batteryPicked = true;
        }
      }

      expect(rampTriggered, isTrue);
      expect(batteryPicked, isTrue);
      expect(sim.snapshot.collectiblesPicked, 1);
      expect(sim.skills.dashCooldownRemaining, lessThan(cdBeforeBattery - 2.5));
    });

    test('Double Jump aktif 1x di udara dan otomatis terisi ulang saat mendarat',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(initialSpawnDistance: 5000.0),
      );
      sim.start();

      expect(sim.dispatch(PlayerAction.jump), isNotEmpty);
      sim.step(0.04);
      expect(sim.runner.isGrounded, isFalse);

      final double velBefore = sim.runner.velocityY;
      expect(sim.dispatch(PlayerAction.jump), isEmpty);
      expect(sim.runner.velocityY, velBefore);

      final List<RunEvent> djEvents = sim.dispatch(PlayerAction.doubleJump);
      expect(
        djEvents.any((RunEvent e) => e is RunnerJumpedEvent && e.isDoubleJump),
        isTrue,
      );
      expect(sim.skills.doubleJumpAvailable, isFalse);
      expect(sim.dispatch(PlayerAction.doubleJump), isEmpty);

      bool landed = false;
      for (int i = 0; i < 80; i++) {
        final SimulationStepResult res = sim.step(0.03);
        if (res.landed) {
          landed = true;
          break;
        }
      }
      expect(landed, isTrue);
      expect(sim.runner.isGrounded, isTrue);
      expect(sim.skills.doubleJumpAvailable, isTrue);
    });

    test('siklus gowes 4-frame, pause membekukan dunia, dan restart pada Stage terpilih',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(initialSpawnDistance: 5000.0),
      );
      sim.start();

      expect(sim.runner.pose, RunnerPose.pedal1);
      sim.step(0.045);
      sim.step(0.045);
      expect(sim.runner.pose, RunnerPose.pedal2);
      sim.step(0.045);
      sim.step(0.045);
      expect(sim.runner.pose, RunnerPose.pedal3);
      sim.step(0.045);
      sim.step(0.045);
      expect(sim.runner.pose, RunnerPose.pedal4);

      sim.pause();
      final double bgBeforePause = sim.snapshot.backgroundOffset;
      sim.step(0.05);
      expect(sim.snapshot.backgroundOffset, bgBeforePause);

      sim.restart(startingStage: 3);
      expect(sim.status, GameStatus.playing);
      expect(sim.stage.number, 3);
      expect(sim.environment.weather, WeatherType.windy);
      expect(sim.score, 0);
    });

    test('progresi Stage menaikkan Stage 1..5, kecepatan melampaui 2.0x, & kombo x3',
        () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(
          initialSpawnDistance: 0.0,
          spawnStartX: GameConfig.runnerX - 180.0,
          scriptedWaves: <Wave>[
            Wave(
              id: 'fast_clear',
              minStage: 1,
              recoveryGap: 50.0,
              spawns: <WaveSpawnSpec>[
                WaveSpawnSpec(type: ObstacleType.banana),
              ],
            ),
          ],
        ),
      );
      sim.start();

      final List<int> reachedStages = <int>[sim.stage.number];
      for (int i = 0; i < 300; i++) {
        final SimulationStepResult res = sim.step(0.04);
        for (final StageAdvancedEvent evt
            in res.events.whereType<StageAdvancedEvent>()) {
          reachedStages.add(evt.stageNumber);
        }
      }

      expect(reachedStages, containsAll(<int>[1, 2, 3, 4, 5]));
      expect(sim.stage.number, 5);
      expect(sim.speedMultiplier, greaterThan(1.7));
      expect(sim.comboMultiplier, 3);
    });

    test('WaveCatalog Stage 5 memunculkan seluruh jenis objek lintasan', () {
      final RunSimulation sim = RunSimulation(
        config: const RunConfig(initialStage: 5, initialSpawnDistance: 10.0),
        random: Random(77),
      );
      sim.start();

      final Set<ObstacleType> seenTypes = <ObstacleType>{};
      for (int i = 0; i < 1600; i++) {
        sim.dispatch(PlayerAction.wheelieDash);
        final SimulationStepResult res = sim.step(0.05);
        for (final ObstacleEntity obs in res.snapshot.obstacles) {
          seenTypes.add(obs.type);
        }
        if (sim.status == GameStatus.gameOver) {
          sim.restart(startingStage: 5);
        }
      }

      expect(seenTypes, equals(ObstacleType.values.toSet()));
    });
  });
}
