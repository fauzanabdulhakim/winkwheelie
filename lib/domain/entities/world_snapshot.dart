import 'environment_state.dart';
import 'game_status.dart';
import 'obstacle_entity.dart';
import 'run_events.dart';
import 'runner_entity.dart';
import 'skill_state.dart';
import 'stage_definition.dart';

/// Potret read-only seluruh kondisi dunia pada satu frame simulasi.
class WorldSnapshot {
  const WorldSnapshot({
    required this.status,
    required this.runner,
    required this.obstacles,
    required this.score,
    required this.comboCount,
    required this.comboMultiplier,
    required this.stage,
    required this.scrollSpeed,
    required this.speedMultiplier,
    required this.backgroundOffset,
    required this.foregroundOffset,
    required this.environment,
    required this.skills,
    required this.cratesSmashed,
    required this.nearMissCount,
    required this.collectiblesPicked,
  });

  final GameStatus status;
  final RunnerEntity runner;
  final List<ObstacleEntity> obstacles;
  final int score;
  final int comboCount;
  final int comboMultiplier;
  final StageDefinition stage;
  final double scrollSpeed;
  final double speedMultiplier;
  final double backgroundOffset;
  final double foregroundOffset;
  final EnvironmentState environment;
  final SkillLoadoutState skills;
  final int cratesSmashed;
  final int nearMissCount;
  final int collectiblesPicked;
}

/// Hasil satu langkah simulasi `RunSimulation.step(dt)`.
class SimulationStepResult {
  const SimulationStepResult({
    required this.snapshot,
    this.events = const <RunEvent>[],
  });

  final WorldSnapshot snapshot;
  final List<RunEvent> events;

  bool get jumped => events.any((RunEvent e) => e is RunnerJumpedEvent);
  bool get landed => events.any((RunEvent e) => e is RunnerLandedEvent);
  bool get scored => events.any(
        (RunEvent e) =>
            e is ObstacleClearedEvent ||
            e is NearMissEvent ||
            e is ObstacleSmashedEvent ||
            e is CollectiblePickedEvent,
      );
  bool get collided => events.any((RunEvent e) => e is RunnerCrashedEvent);
}
