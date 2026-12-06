import 'dart:collection';
import 'dart:math';

import '../../core/constants/game_config.dart';
import '../entities/environment_state.dart';
import '../entities/game_status.dart';
import '../entities/obstacle_entity.dart';
import '../entities/obstacle_type.dart';
import '../entities/runner_entity.dart';
import 'environment_director.dart';

/// Hasil satu langkah simulasi (`update`) untuk umpan balik efek visual/audio UI.
class GameStepResult {
  const GameStepResult({
    this.jumped = false,
    this.landed = false,
    this.scored = false,
    this.collided = false,
  });

  final bool jumped;
  final bool landed;
  final bool scored;
  final bool collided;
}

/// Mesin inti simulasi 2D Endless Runner berbasis pure Dart (100% unit-testable).
///
/// Memperbaiki seluruh cacat logika dari prototipe Spark AR lama serta mendukung
/// siklus animasi gowes 4-frame dinamis, lompat, mendarat, dan parallax foreground.
class GameEngine {
  GameEngine({
    Random? random,
    EnvironmentDirector? environmentDirector,
  })  : _random = random ?? Random(),
        _environmentDirector = environmentDirector ?? EnvironmentDirector();

  final Random _random;
  final EnvironmentDirector _environmentDirector;

  GameStatus _status = GameStatus.ready;
  RunnerEntity _runner = RunnerEntity.initial();
  final List<ObstacleEntity> _obstacles = <ObstacleEntity>[];

  int _score = 0;
  int _nextObstacleId = 1;
  double _backgroundOffset = 0.0;
  double _foregroundOffset = 0.0;
  double _distanceUntilNextSpawn = 260.0;
  double _jumpBufferRemaining = 0.0;
  ObstacleType? _lastSpawnedType;

  GameStatus get status => _status;
  RunnerEntity get runner => _runner;
  UnmodifiableListView<ObstacleEntity> get obstacles =>
      UnmodifiableListView<ObstacleEntity>(_obstacles);
  int get score => _score;
  double get backgroundOffset => _backgroundOffset;

  /// Offset gulir lapisan foreground bawah (1.15x kecepatan jalan untuk efek parallax).
  double get foregroundOffset => _foregroundOffset;

  /// Kondisi siklus waktu (Pagi/Siang/Sore/Senja/Malam) & cuaca terkini.
  EnvironmentState get environment => _environmentDirector.state;

  /// Kecepatan gulir dunia yang meningkat bertahap mengikuti skor pemain.
  double get scrollSpeed {
    final double rawSpeed =
        GameConfig.baseScrollSpeed + (_score * GameConfig.speedIncrementPerScore);
    return rawSpeed.clamp(GameConfig.baseScrollSpeed, GameConfig.maxScrollSpeed);
  }

  /// Tingkat kecepatan relatif (1.0x - 2.0x) untuk ditampilkan di HUD.
  double get speedMultiplier => scrollSpeed / GameConfig.baseScrollSpeed;

  /// Memulai permainan dari status `ready`.
  void start() {
    if (_status == GameStatus.ready) {
      _status = GameStatus.playing;
    }
  }

  /// Menjeda permainan jika sedang berjalan.
  void pause() {
    if (_status == GameStatus.playing) {
      _status = GameStatus.paused;
    }
  }

  /// Melanjutkan permainan yang sedang dijeda.
  void resume() {
    if (_status == GameStatus.paused) {
      _status = GameStatus.playing;
    }
  }

  /// Mengulang permainan bersih dalam 1 langkah langsung ke status `playing`.
  void restart() {
    _obstacles.clear();
    _runner = RunnerEntity.initial();
    _score = 0;
    _nextObstacleId = 1;
    _backgroundOffset = 0.0;
    _foregroundOffset = 0.0;
    _distanceUntilNextSpawn = 280.0;
    _jumpBufferRemaining = 0.0;
    _lastSpawnedType = null;
    _environmentDirector.reset();
    _status = GameStatus.playing;
  }

  /// Kembali ke layar awal (`ready`) dalam keadaan bersih.
  void resetToReady() {
    restart();
    _status = GameStatus.ready;
  }

  /// Memicu lompatan karakter pesepeda (dipanggil saat kedipan mata atau tap layar).
  bool triggerJump() {
    if (_status != GameStatus.playing) {
      return false;
    }

    if (_runner.isGrounded) {
      _executeJump();
      return true;
    }

    // Jump buffer singkat hanya aktif saat karakter sedang turun mendekati tanah
    if (_runner.velocityY > 0) {
      _jumpBufferRemaining = GameConfig.jumpBufferDuration;
    }
    return false;
  }

  /// Memajukan simulasi sebesar [dt] detik.
  GameStepResult update(double dt) {
    if (_status != GameStatus.playing || dt <= 0) {
      return const GameStepResult();
    }

    final double safeDt = dt.clamp(0.0, GameConfig.maxDeltaTime);
    final double currentSpeed = scrollSpeed;
    bool jumpedThisStep = false;
    bool landedThisStep = false;
    bool scoredThisStep = false;

    // 1. Perbarui gulir latar jalan, foreground bawah, dan siklus waktu/cuaca
    _environmentDirector.update(safeDt);
    _backgroundOffset =
        (_backgroundOffset + (currentSpeed * safeDt)) % GameConfig.worldWidth;
    _foregroundOffset =
        (_foregroundOffset + (currentSpeed * 1.15 * safeDt)) %
            GameConfig.worldWidth;

    // 2. Perbarui fisika karakter pesepeda, fase mendarat, dan siklus gowes 4-frame
    if (_jumpBufferRemaining > 0) {
      _jumpBufferRemaining = max(0.0, _jumpBufferRemaining - safeDt);
    }

    if (_runner.isGrounded) {
      final double nextLanding =
          max(0.0, _runner.landingRemainingSeconds - safeDt);
      _runner = _runner.copyWith(
        pedalElapsedSeconds:
            _runner.pedalElapsedSeconds + (safeDt * speedMultiplier),
        landingRemainingSeconds: nextLanding,
      );
    } else {
      final double newVelocityY =
          _runner.velocityY + (GameConfig.gravity * safeDt);
      final double newBottomY = _runner.bottomY + (newVelocityY * safeDt);

      if (newBottomY >= GameConfig.groundY) {
        landedThisStep = true;
        _runner = _runner.copyWith(
          bottomY: GameConfig.groundY,
          velocityY: 0.0,
          isGrounded: true,
          landingRemainingSeconds: RunnerEntity.landingPoseDuration,
        );
        if (_jumpBufferRemaining > 0) {
          _executeJump();
          jumpedThisStep = true;
        }
      } else {
        _runner = _runner.copyWith(
          bottomY: newBottomY,
          velocityY: newVelocityY,
        );
      }
    }

    // 3. Gerakkan seluruh rintangan dari kanan ke kiri & hapus yang keluar layar
    for (int i = 0; i < _obstacles.length; i++) {
      final ObstacleEntity obs = _obstacles[i];
      _obstacles[i] = obs.copyWith(x: obs.x - (currentSpeed * safeDt));
    }
    _obstacles.removeWhere((ObstacleEntity obs) => obs.rightX < -120.0);

    // 4. Evaluasi tabrakan AABB SEBELUM evaluasi skor (mencegah BUG-01 phantom score)
    final HitboxRect runnerBox = _runner.toHitbox();
    for (final ObstacleEntity obs in _obstacles) {
      final HitboxRect obstacleBox = obs.toHitbox(
        insetRatio: GameConfig.obstacleHitboxInsetRatio,
      );
      if (runnerBox.overlaps(obstacleBox)) {
        _status = GameStatus.gameOver;
        return GameStepResult(
          jumped: jumpedThisStep,
          landed: landedThisStep,
          scored: false,
          collided: true,
        );
      }
    }

    // 5. Evaluasi penambahan skor (tepat 1x saat rintangan melewati sisi kiri karakter)
    for (int i = 0; i < _obstacles.length; i++) {
      final ObstacleEntity obs = _obstacles[i];
      if (!obs.isScored && obs.rightX < _runner.x) {
        _obstacles[i] = obs.copyWith(isScored: true);
        _score += 1;
        scoredThisStep = true;
      }
    }

    // 6. Munculkan rintangan baru berdasarkan jarak tempuh agar selalu dapat dilompati
    _distanceUntilNextSpawn -= currentSpeed * safeDt;
    if (_distanceUntilNextSpawn <= 0) {
      _spawnRandomObstacle();
      final double speedRatio =
          (currentSpeed - GameConfig.baseScrollSpeed) /
              (GameConfig.maxScrollSpeed - GameConfig.baseScrollSpeed);
      final double dynamicMinGap =
          GameConfig.minObstacleGap + (speedRatio * 140.0);
      final double dynamicMaxGap =
          GameConfig.maxObstacleGap + (speedRatio * 180.0);
      _distanceUntilNextSpawn = dynamicMinGap +
          (_random.nextDouble() * (dynamicMaxGap - dynamicMinGap));
    }

    return GameStepResult(
      jumped: jumpedThisStep,
      landed: landedThisStep,
      scored: scoredThisStep,
      collided: false,
    );
  }

  /// Helper khusus pengujian unit untuk menyuntikkan daftar rintangan deterministik.
  void injectObstaclesForTesting(List<ObstacleEntity> obstacles) {
    _obstacles
      ..clear()
      ..addAll(obstacles);
  }

  void _executeJump() {
    _jumpBufferRemaining = 0.0;
    _runner = _runner.copyWith(
      velocityY: GameConfig.jumpVelocity,
      isGrounded: false,
      landingRemainingSeconds: 0.0,
    );
  }

  void _spawnRandomObstacle() {
    const List<ObstacleType> types = ObstacleType.values;
    ObstacleType selected = types[_random.nextInt(types.length)];
    if (selected == _lastSpawnedType && _random.nextBool()) {
      selected = types[_random.nextInt(types.length)];
    }
    _lastSpawnedType = selected;

    _obstacles.add(
      ObstacleEntity(
        id: _nextObstacleId++,
        type: selected,
        x: GameConfig.worldWidth + GameConfig.obstacleSpawnOffsetX,
        groundY: GameConfig.groundY,
      ),
    );
  }
}
