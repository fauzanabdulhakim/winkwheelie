import 'dart:collection';
import 'dart:math';

import '../../core/constants/game_config.dart';
import '../entities/environment_state.dart';
import '../entities/game_status.dart';
import '../entities/obstacle_entity.dart';
import '../entities/player_profile.dart';
import '../entities/run_events.dart';
import '../entities/runner_entity.dart';
import '../entities/skill_state.dart';
import '../entities/stage_definition.dart';
import '../entities/wave_pattern.dart';
import '../entities/world_snapshot.dart';
import 'environment_director.dart';

/// Konfigurasi deterministik untuk menjalankan satu modul [RunSimulation].
class RunConfig {
  const RunConfig({
    this.worldWidth = GameConfig.worldWidth,
    this.groundY = GameConfig.groundY,
    this.runnerX = GameConfig.runnerX,
    this.gravity = GameConfig.gravity,
    this.jumpVelocity = GameConfig.jumpVelocity,
    this.doubleJumpVelocity = -980.0,
    this.rampLaunchVelocity = -1380.0,
    this.jumpBufferDuration = GameConfig.jumpBufferDuration,
    this.dashDurationSeconds = 1.25,
    this.dashSpeedMultiplier = 1.55,
    this.dashCooldownSeconds = 6.5,
    this.shieldCooldownSeconds = 10.0,
    this.postShieldInvulnerableSeconds = 0.80,
    this.batteryCooldownReductionSeconds = 2.5,
    this.nearMissCooldownReductionSeconds = 0.8,
    this.nearMissThresholdDistance = 42.0,
    this.initialSpawnDistance = 260.0,
    this.spawnStartX = GameConfig.worldWidth + GameConfig.obstacleSpawnOffsetX,
    this.initialStage = 1,
    this.maxDeltaTime = GameConfig.maxDeltaTime,
    this.scriptedWaves,
  });

  final double worldWidth;
  final double groundY;
  final double runnerX;
  final double gravity;
  final double jumpVelocity;
  final double doubleJumpVelocity;
  final double rampLaunchVelocity;
  final double jumpBufferDuration;
  final double dashDurationSeconds;
  final double dashSpeedMultiplier;
  final double dashCooldownSeconds;
  final double shieldCooldownSeconds;
  final double postShieldInvulnerableSeconds;
  final double batteryCooldownReductionSeconds;
  final double nearMissCooldownReductionSeconds;
  final double nearMissThresholdDistance;
  final double initialSpawnDistance;
  final double spawnStartX;
  final int initialStage;
  final double maxDeltaTime;

  /// Antrean Wave deterministik opsional (bila diisi, dipakai berurutan).
  final List<Wave>? scriptedWaves;
}

/// Deep module inti simulasi Run (100% pure Dart, in-process).
class RunSimulation {
  RunSimulation({
    this._config = const RunConfig(),
    Random? random,
    EnvironmentDirector? environmentDirector,
  })  : _random = random ?? Random(),
        _environmentDirector = environmentDirector ?? EnvironmentDirector() {
    _startingStage = StageCatalog.clampStageNumber(_config.initialStage);
    _stage = StageCatalog.byNumber(_startingStage);
    _runner = RunnerEntity.initial(
      x: _config.runnerX,
      groundY: _config.groundY,
    );
    _skills = SkillLoadoutState.initial(
      dashDurationTotal: _config.dashDurationSeconds,
      dashCooldownTotal: _config.dashCooldownSeconds,
      shieldCooldownTotal: _config.shieldCooldownSeconds,
    );
    _distanceUntilNextSpawn = _config.initialSpawnDistance;
    _environmentDirector.syncToStage(
      phase: _stage.dayPhase,
      weather: _stage.weather,
      immediate: true,
    );
  }

  final RunConfig _config;
  final Random _random;
  final EnvironmentDirector _environmentDirector;

  GameStatus _status = GameStatus.ready;
  late int _startingStage;
  late StageDefinition _stage;
  late RunnerEntity _runner;
  late SkillLoadoutState _skills;
  final List<ObstacleEntity> _obstacles = <ObstacleEntity>[];

  int _score = 0;
  int _comboCount = 0;
  int _cratesSmashed = 0;
  int _nearMissCount = 0;
  int _collectiblesPicked = 0;
  int _nextObstacleId = 1;
  double _backgroundOffset = 0.0;
  double _foregroundOffset = 0.0;
  double _distanceUntilNextSpawn = 260.0;
  double _jumpBufferRemaining = 0.0;
  String? _lastWaveId;
  int _scriptedWaveCursor = 0;

  /// Potret lengkap dan immutable dari seluruh keadaan dunia saat ini.
  WorldSnapshot get snapshot => WorldSnapshot(
        status: _status,
        runner: _runner,
        obstacles: UnmodifiableListView<ObstacleEntity>(
          List<ObstacleEntity>.of(_obstacles),
        ),
        score: _score,
        comboCount: _comboCount,
        comboMultiplier: comboMultiplier,
        stage: _stage,
        scrollSpeed: scrollSpeed,
        speedMultiplier: speedMultiplier,
        backgroundOffset: _backgroundOffset,
        foregroundOffset: _foregroundOffset,
        environment: _environmentDirector.state,
        skills: _skills,
        cratesSmashed: _cratesSmashed,
        nearMissCount: _nearMissCount,
        collectiblesPicked: _collectiblesPicked,
      );

  GameStatus get status => _status;
  int get score => _score;
  int get comboCount => _comboCount;
  int get comboMultiplier => _computeComboMultiplier(_comboCount);
  StageDefinition get stage => _stage;
  RunnerEntity get runner => _runner;
  SkillLoadoutState get skills => _skills;
  EnvironmentState get environment => _environmentDirector.state;

  /// Kecepatan gulir efektif (termasuk progresi Stage dan dorongan Wheelie Dash).
  double get scrollSpeed {
    final int scoreWithinStage = max(0, _score - _stage.unlockScoreThreshold);
    final double stageSpeed =
        (_stage.baseSpeed + (scoreWithinStage * 10.0))
            .clamp(_stage.baseSpeed, _stage.maxSpeed);
    return _skills.isDashing
        ? stageSpeed * _config.dashSpeedMultiplier
        : stageSpeed;
  }

  /// Rasio kecepatan relatif terhadap kecepatan dasar Stage 1 (`1.0x` .. `2.5x+`).
  double get speedMultiplier => scrollSpeed / GameConfig.baseScrollSpeed;

  /// Memulai Run dari status `ready`, opsional memilih [startingStage] (1..5).
  void start({int? startingStage}) {
    if (startingStage != null) {
      _applyStartingStage(startingStage);
    }
    if (_status == GameStatus.ready) {
      _status = GameStatus.playing;
    }
  }

  /// Menjeda Run yang sedang berlangsung.
  void pause() {
    if (_status == GameStatus.playing) {
      _status = GameStatus.paused;
    }
  }

  /// Melanjutkan Run yang dijeda.
  void resume() {
    if (_status == GameStatus.paused) {
      _status = GameStatus.playing;
    }
  }

  /// Mengulang Run secara bersih langsung ke status `playing`.
  void restart({int? startingStage}) {
    if (startingStage != null) {
      _startingStage = StageCatalog.clampStageNumber(startingStage);
    }
    _resetInternalState();
    _status = GameStatus.playing;
  }

  /// Kembali ke status `ready` (Lobi) dalam keadaan bersih.
  void resetToReady({int? startingStage}) {
    if (startingStage != null) {
      _startingStage = StageCatalog.clampStageNumber(startingStage);
    }
    _resetInternalState();
    _status = GameStatus.ready;
  }

  /// Menerima satu perintah [PlayerAction] dan mengembalikan daftar [RunEvent] yang terjadi.
  List<RunEvent> dispatch(PlayerAction action) {
    if (_status != GameStatus.playing) {
      return const <RunEvent>[];
    }

    switch (action) {
      case PlayerAction.jump:
        if (_runner.isGrounded) {
          _executeJump(velocity: _config.jumpVelocity);
          return const <RunEvent>[RunnerJumpedEvent()];
        }
        if (_runner.velocityY > 0) {
          _jumpBufferRemaining = _config.jumpBufferDuration;
        }
        return const <RunEvent>[];

      case PlayerAction.doubleJump:
        if (_runner.isGrounded) {
          _executeJump(velocity: _config.jumpVelocity);
          return const <RunEvent>[RunnerJumpedEvent()];
        }
        if (_skills.doubleJumpAvailable) {
          _skills = _skills.copyWith(doubleJumpAvailable: false);
          _executeJump(velocity: _config.doubleJumpVelocity);
          return const <RunEvent>[
            SkillActivatedEvent(skill: SkillType.doubleJump),
            RunnerJumpedEvent(isDoubleJump: true),
          ];
        }
        return const <RunEvent>[];

      case PlayerAction.wheelieDash:
        if (!_skills.isDashReady) {
          return const <RunEvent>[];
        }
        _skills = _skills.copyWith(
          dashActiveRemaining: _config.dashDurationSeconds,
          dashCooldownRemaining: _config.dashCooldownSeconds,
        );
        _syncRunnerBuffFlags();
        return const <RunEvent>[
          SkillActivatedEvent(skill: SkillType.wheelieDash),
        ];

      case PlayerAction.energyShield:
        if (!_skills.isShieldReady) {
          return const <RunEvent>[];
        }
        _skills = _skills.copyWith(
          shieldActive: true,
          shieldCooldownRemaining: _config.shieldCooldownSeconds,
        );
        _syncRunnerBuffFlags();
        return const <RunEvent>[
          SkillActivatedEvent(skill: SkillType.energyShield),
        ];
    }
  }

  /// Memajukan seluruh simulasi dunia sebesar [dt] detik dan mengembalikan snapshot + event.
  SimulationStepResult step(double dt) {
    if (_status != GameStatus.playing || dt <= 0) {
      return SimulationStepResult(snapshot: snapshot);
    }

    final double safeDt = dt.clamp(0.0, _config.maxDeltaTime);
    final List<RunEvent> events = <RunEvent>[];

    // 1. Update timer Skill & buff aktif
    _updateSkillTimers(safeDt);

    final double currentSpeed = scrollSpeed;
    final double stepDistance = currentSpeed * safeDt;

    // 2. Perbarui lingkungan & gulir latar
    _environmentDirector.update(safeDt);
    _backgroundOffset =
        (_backgroundOffset + stepDistance) % _config.worldWidth;
    _foregroundOffset =
        (_foregroundOffset + (stepDistance * 1.15)) % _config.worldWidth;

    // 3. Perbarui fisika Runner (gravitasi terpengaruh Stage/angin + jump buffer)
    _updateRunnerPhysics(safeDt, events);

    // 4. Gerakkan seluruh objek lintasan sesuai kecepatan independennya
    for (int i = 0; i < _obstacles.length; i++) {
      final ObstacleEntity obs = _obstacles[i];
      final double obsSpeed = currentSpeed * obs.speedMultiplier;
      _obstacles[i] = obs.copyWith(x: obs.x - (obsSpeed * safeDt));
    }
    _obstacles.removeWhere(
      (ObstacleEntity obs) => obs.isConsumed || obs.rightX < -160.0,
    );

    // 5. Evaluasi interaksi & tabrakan SEBELUM evaluasi skor lolos (mencegah phantom score)
    final bool crashed = _resolveCollisionsAndInteractions(events);
    if (crashed) {
      return SimulationStepResult(snapshot: snapshot, events: events);
    }

    // 6. Evaluasi skor & Near-Miss saat Obstacle telah melewati sisi kiri Runner
    _resolvePassedObstacles(events);

    // 7. Evaluasi kenaikan Stage berdasarkan skor terkini
    _checkStageProgression(events);

    // 8. Hapus objek yang baru saja dikonsumsi pada langkah ini
    _obstacles.removeWhere((ObstacleEntity obs) => obs.isConsumed);

    // 9. Munculkan Wave baru bila jarak pemulihan sudah terpenuhi
    _distanceUntilNextSpawn -= stepDistance;
    if (_distanceUntilNextSpawn <= 0) {
      _spawnNextWave();
    }

    return SimulationStepResult(snapshot: snapshot, events: events);
  }

  void _applyStartingStage(int stageNumber) {
    _startingStage = StageCatalog.clampStageNumber(stageNumber);
    _stage = StageCatalog.byNumber(_startingStage);
    _environmentDirector.syncToStage(
      phase: _stage.dayPhase,
      weather: _stage.weather,
      immediate: true,
    );
  }

  void _resetInternalState() {
    _obstacles.clear();
    _stage = StageCatalog.byNumber(_startingStage);
    _runner = RunnerEntity.initial(
      x: _config.runnerX,
      groundY: _config.groundY,
    );
    _skills = SkillLoadoutState.initial(
      dashDurationTotal: _config.dashDurationSeconds,
      dashCooldownTotal: _config.dashCooldownSeconds,
      shieldCooldownTotal: _config.shieldCooldownSeconds,
    );
    _score = 0;
    _comboCount = 0;
    _cratesSmashed = 0;
    _nearMissCount = 0;
    _collectiblesPicked = 0;
    _nextObstacleId = 1;
    _backgroundOffset = 0.0;
    _foregroundOffset = 0.0;
    _distanceUntilNextSpawn = _config.initialSpawnDistance;
    _jumpBufferRemaining = 0.0;
    _lastWaveId = null;
    _scriptedWaveCursor = 0;
    _environmentDirector.reset();
    _environmentDirector.syncToStage(
      phase: _stage.dayPhase,
      weather: _stage.weather,
      immediate: true,
    );
  }

  void _updateSkillTimers(double dt) {
    final double nextDashActive = max(0.0, _skills.dashActiveRemaining - dt);
    final double nextDashCd = max(0.0, _skills.dashCooldownRemaining - dt);
    final double nextShieldCd = _skills.shieldActive
        ? _skills.shieldCooldownRemaining
        : max(0.0, _skills.shieldCooldownRemaining - dt);
    final double nextInvuln = max(0.0, _skills.invulnerableRemaining - dt);

    _skills = _skills.copyWith(
      dashActiveRemaining: nextDashActive,
      dashCooldownRemaining: nextDashCd,
      shieldCooldownRemaining: nextShieldCd,
      invulnerableRemaining: nextInvuln,
    );
    _syncRunnerBuffFlags();
  }

  void _syncRunnerBuffFlags() {
    _runner = _runner.copyWith(
      isDashing: _skills.isDashing,
      hasShield: _skills.shieldActive,
      isInvulnerable: _skills.isInvulnerable,
    );
  }

  void _updateRunnerPhysics(double dt, List<RunEvent> events) {
    if (_jumpBufferRemaining > 0) {
      _jumpBufferRemaining = max(0.0, _jumpBufferRemaining - dt);
    }

    if (_runner.isGrounded) {
      final double nextLanding =
          max(0.0, _runner.landingRemainingSeconds - dt);
      _runner = _runner.copyWith(
        pedalElapsedSeconds:
            _runner.pedalElapsedSeconds + (dt * speedMultiplier),
        landingRemainingSeconds: nextLanding,
      );
      return;
    }

    final double effectiveGravity = _config.gravity * _stage.gravityScale;
    final double newVelocityY = _runner.velocityY + (effectiveGravity * dt);
    final double newBottomY = _runner.bottomY + (newVelocityY * dt);

    if (newBottomY >= _config.groundY) {
      _runner = _runner.copyWith(
        bottomY: _config.groundY,
        velocityY: 0.0,
        isGrounded: true,
        landingRemainingSeconds: RunnerEntity.landingPoseDuration,
      );
      _skills = _skills.copyWith(doubleJumpAvailable: true);
      events.add(const RunnerLandedEvent());

      if (_jumpBufferRemaining > 0) {
        _executeJump(velocity: _config.jumpVelocity);
        events.add(const RunnerJumpedEvent());
      }
    } else {
      _runner = _runner.copyWith(
        bottomY: newBottomY,
        velocityY: newVelocityY,
      );
    }
  }

  bool _resolveCollisionsAndInteractions(List<RunEvent> events) {
    final HitboxRect runnerBox = _runner.toHitbox();

    for (int i = 0; i < _obstacles.length; i++) {
      final ObstacleEntity obs = _obstacles[i];
      if (obs.isConsumed) {
        continue;
      }

      final HitboxRect obsBox = obs.toHitbox();
      final bool overlapping = runnerBox.overlaps(obsBox);

      if (!overlapping) {
        // Near-Miss hanya sah ketika Runner sedang melompat di udara melintas tipis
        // terhadap Obstacle (mencegah Near-Miss gratis saat diam di bawah Drone Udara).
        if (!_runner.isGrounded && obs.type.isDangerous && !obs.nearMissCandidate) {
          final double gap = runnerBox.edgeDistanceTo(obsBox);
          if (gap > 0.0 && gap <= _config.nearMissThresholdDistance) {
            _obstacles[i] = obs.copyWith(nearMissCandidate: true);
          }
        }
        continue;
      }

      // 1. Collectible (Baterai Energi) -> kurangi cooldown Skill & tambah skor
      if (obs.type.isCollectible) {
        _obstacles[i] = obs.copyWith(isConsumed: true, isResolved: true);
        _collectiblesPicked++;
        _comboCount++;
        final int bonus = 2 * _stage.scoreBonusMultiplier;
        _score += bonus;
        _reduceSkillCooldowns(_config.batteryCooldownReductionSeconds);
        events.add(
          CollectiblePickedEvent(
            bonusPoints: bonus,
            cooldownReducedSeconds: _config.batteryCooldownReductionSeconds,
            x: obs.centerX,
            y: obs.centerY,
          ),
        );
        continue;
      }

      // 2. Ramp Loncatan -> melontarkan Runner tinggi ke udara & isi ulang Double Jump
      if (obs.type.isRamp) {
        if (!obs.isResolved) {
          _obstacles[i] = obs.copyWith(isResolved: true);
          _executeJump(velocity: _config.rampLaunchVelocity);
          _skills = _skills.copyWith(doubleJumpAvailable: true);
          _score += 1;
          events.add(const RunnerJumpedEvent(fromRamp: true));
        }
        continue;
      }

      // 3. Wheelie Dash aktif: kebal semua Obstacle & hancurkan Peti Rapuh untuk bonus skor
      if (_skills.isDashing) {
        if (obs.type.isDestructible) {
          _obstacles[i] = obs.copyWith(isConsumed: true, isResolved: true);
          _cratesSmashed++;
          _comboCount++;
          final int bonus = 3 * comboMultiplier * _stage.scoreBonusMultiplier;
          _score += bonus;
          events.add(
            ObstacleSmashedEvent(
              bonusPoints: bonus,
              x: obs.centerX,
              y: obs.centerY,
              comboCount: _comboCount,
            ),
          );
        }
        continue;
      }

      // 4. Invulnerability pasca Shield pecah: lolos tanpa tabrakan
      if (_skills.isInvulnerable) {
        continue;
      }

      // 5. Energy Shield aktif: tahan tabrakan, hancurkan Obstacle, beri i-frames 0.8 dtk
      if (_skills.shieldActive) {
        _obstacles[i] = obs.copyWith(isConsumed: true, isResolved: true);
        _skills = _skills.copyWith(
          shieldActive: false,
          invulnerableRemaining: _config.postShieldInvulnerableSeconds,
        );
        _syncRunnerBuffFlags();
        _comboCount = 0;
        events.add(ShieldAbsorbedHitEvent(x: obs.centerX, y: obs.centerY));
        continue;
      }

      // 6. Tabrakan fatal -> akhiri Run tanpa skor palsu
      _status = GameStatus.gameOver;
      _comboCount = 0;
      events.add(
        RunnerCrashedEvent(
          summary: RunSummary(
            score: _score,
            highestStageReached: _stage.number,
            cratesSmashed: _cratesSmashed,
            nearMissCount: _nearMissCount,
            collectiblesPicked: _collectiblesPicked,
          ),
        ),
      );
      return true;
    }

    return false;
  }

  void _resolvePassedObstacles(List<RunEvent> events) {
    for (int i = 0; i < _obstacles.length; i++) {
      final ObstacleEntity obs = _obstacles[i];
      if (obs.isConsumed || obs.isResolved || !obs.type.isDangerous) {
        continue;
      }
      if (obs.rightX < _runner.x) {
        _obstacles[i] = obs.copyWith(isResolved: true);
        _comboCount++;
        final int basePoints = _stage.scoreBonusMultiplier;
        final int points = basePoints * comboMultiplier;
        _score += points;

        events.add(
          ObstacleClearedEvent(
            points: points,
            x: _runner.centerX,
            y: _runner.topY - 8.0,
            comboCount: _comboCount,
            comboMultiplier: comboMultiplier,
          ),
        );

        if (obs.nearMissCandidate) {
          _nearMissCount++;
          final int nearMissBonus = 1 * _stage.scoreBonusMultiplier;
          _score += nearMissBonus;
          _reduceSkillCooldowns(_config.nearMissCooldownReductionSeconds);
          events.add(
            NearMissEvent(
              bonusPoints: nearMissBonus,
              cooldownReducedSeconds: _config.nearMissCooldownReductionSeconds,
              x: _runner.centerX,
              y: _runner.topY - 34.0,
              comboCount: _comboCount,
            ),
          );
        }
      }
    }
  }

  void _checkStageProgression(List<RunEvent> events) {
    final StageDefinition target = StageCatalog.resolveForScore(
      score: _score,
      minimumStage: _startingStage,
    );
    if (target.number > _stage.number) {
      _stage = target;
      _environmentDirector.syncToStage(
        phase: _stage.dayPhase,
        weather: _stage.weather,
      );
      events.add(
        StageAdvancedEvent(
          stageNumber: _stage.number,
          stageName: _stage.name,
        ),
      );
    }
  }

  /// Memotong sisa cooldown Skill yang sedang dalam fase pemulihan.
  /// Cooldown Shield tidak dipotong selama Energy Shield masih aktif menyala.
  void _reduceSkillCooldowns(double seconds) {
    if (seconds <= 0) {
      return;
    }
    _skills = _skills.copyWith(
      dashCooldownRemaining: max(0.0, _skills.dashCooldownRemaining - seconds),
      shieldCooldownRemaining: _skills.shieldActive
          ? _skills.shieldCooldownRemaining
          : max(0.0, _skills.shieldCooldownRemaining - seconds),
    );
  }

  void _executeJump({required double velocity}) {
    _jumpBufferRemaining = 0.0;
    _runner = _runner.copyWith(
      velocityY: velocity,
      isGrounded: false,
      landingRemainingSeconds: 0.0,
    );
  }

  void _spawnNextWave() {
    final Wave wave = _selectNextWave();
    for (final WaveSpawnSpec spec in wave.spawns) {
      _obstacles.add(
        ObstacleEntity.fromType(
          id: _nextObstacleId++,
          type: spec.type,
          x: _config.spawnStartX + spec.offsetX,
          groundY: _config.groundY,
          altitudeOverride: spec.altitudeOverride,
          speedMultiplierOverride: spec.speedMultiplierOverride,
        ),
      );
    }

    final double speedRatio =
        ((scrollSpeed - GameConfig.baseScrollSpeed) / 600.0).clamp(0.0, 1.0);
    final double dynamicBuffer = speedRatio * 150.0;
    final double jitter = _config.scriptedWaves != null
        ? 0.0
        : _random.nextDouble() * 140.0;
    _distanceUntilNextSpawn =
        wave.spanWidth + wave.recoveryGap + dynamicBuffer + jitter;
  }

  Wave _selectNextWave() {
    final List<Wave>? scripted = _config.scriptedWaves;
    if (scripted != null && scripted.isNotEmpty) {
      final Wave wave = scripted[_scriptedWaveCursor % scripted.length];
      _scriptedWaveCursor++;
      return wave;
    }

    final List<Wave> pool = WaveCatalog.forStage(_stage.number);
    Wave selected = pool[_random.nextInt(pool.length)];
    if (selected.id == _lastWaveId && pool.length > 1 && _random.nextBool()) {
      selected = pool[_random.nextInt(pool.length)];
    }
    _lastWaveId = selected.id;
    return selected;
  }

  static int _computeComboMultiplier(int comboCount) {
    if (comboCount >= 12) {
      return 3;
    }
    if (comboCount >= 5) {
      return 2;
    }
    return 1;
  }
}
