import 'dart:async';
import 'dart:math';

import 'package:wink_wheelie/core/constants/game_config.dart';
import 'package:wink_wheelie/domain/entities/blink_sample.dart';
import 'package:wink_wheelie/domain/entities/game_status.dart';
import 'package:wink_wheelie/domain/entities/obstacle_entity.dart';
import 'package:wink_wheelie/domain/entities/obstacle_type.dart';
import 'package:wink_wheelie/domain/repositories/game_audio_repository.dart';
import 'package:wink_wheelie/domain/repositories/high_score_repository.dart';
import 'package:wink_wheelie/domain/repositories/vision_tracking_repository.dart';
import 'package:wink_wheelie/domain/services/blink_detector.dart';
import 'package:wink_wheelie/domain/services/game_engine.dart';
import 'package:wink_wheelie/presentation/viewmodels/game_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHighScoreRepository implements HighScoreRepository {
  _FakeHighScoreRepository({this.storedDisclosureAccepted = true});

  int storedHighScore = 5;
  double storedSensitivity = 0.6;
  bool storedMuted = false;
  bool storedDisclosureAccepted;

  @override
  Future<int> getHighScore() async => storedHighScore;

  @override
  Future<void> saveHighScore(int score) async {
    if (score > storedHighScore) {
      storedHighScore = score;
    }
  }

  @override
  Future<double> getBlinkSensitivity() async => storedSensitivity;

  @override
  Future<void> saveBlinkSensitivity(double sensitivity) async {
    storedSensitivity = sensitivity;
  }

  @override
  Future<bool> getAudioMuted() async => storedMuted;

  @override
  Future<void> saveAudioMuted(bool muted) async {
    storedMuted = muted;
  }

  @override
  Future<bool> getCameraDisclosureAccepted() async => storedDisclosureAccepted;

  @override
  Future<void> saveCameraDisclosureAccepted(bool accepted) async {
    storedDisclosureAccepted = accepted;
  }
}

class _FakeVisionRepository implements VisionTrackingRepository {
  _FakeVisionRepository({
    required this.sessionToReturn,
    this.startCompleter,
  });

  VisionSessionInfo sessionToReturn;
  Completer<VisionSessionInfo>? startCompleter;
  final StreamController<BlinkSample> controller =
      StreamController<BlinkSample>.broadcast();
  int startCount = 0;
  int stopCount = 0;
  int openSettingsCount = 0;

  @override
  Stream<BlinkSample> get blinkSamples => controller.stream;

  @override
  Future<VisionSessionInfo> startTracking() async {
    startCount++;
    if (startCompleter != null) {
      return startCompleter!.future;
    }
    return sessionToReturn;
  }

  @override
  Future<void> stopTracking() async {
    stopCount++;
  }

  @override
  Future<void> openAppSettings() async {
    openSettingsCount++;
  }

  Future<void> dispose() => controller.close();
}

class _SpyAudioRepository implements GameAudioRepository {
  bool _muted = false;
  int bgmStarts = 0;
  int bgmPauses = 0;
  int bgmResumes = 0;
  int bgmStops = 0;
  int jumpSfx = 0;
  int landSfx = 0;
  int scoreSfx = 0;
  int gameOverSfx = 0;
  int newRecordSfx = 0;
  int buttonSfx = 0;

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
  }

  @override
  Future<void> startBgm() async => bgmStarts++;

  @override
  Future<void> pauseBgm() async => bgmPauses++;

  @override
  Future<void> resumeBgm() async => bgmResumes++;

  @override
  Future<void> stopBgm() async => bgmStops++;

  @override
  Future<void> playJumpSfx() async => jumpSfx++;

  @override
  Future<void> playLandSfx() async => landSfx++;

  @override
  Future<void> playScoreSfx() async => scoreSfx++;

  @override
  Future<void> playGameOverSfx() async => gameOverSfx++;

  @override
  Future<void> playNewRecordSfx() async => newRecordSfx++;

  @override
  Future<void> playButtonSfx() async => buttonSfx++;

  @override
  Future<void> dispose() async {}
}

void main() {
  group('GameViewModel (MVVM + Vision Bridge + Audio BGM/SFX)', () {
    test('memuat rekor & sensitivitas tersimpan lalu mengaktifkan facecam full-screen',
        () async {
      final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository();
      final _FakeVisionRepository visionRepo = _FakeVisionRepository(
        sessionToReturn: const VisionSessionInfo(
          state: VisionTrackingState.running,
          textureId: 7,
        ),
      );
      final _SpyAudioRepository audioRepo = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        engine: GameEngine(random: Random(10)),
        blinkDetector: BlinkDetector(),
        visionRepository: visionRepo,
        highScoreRepository: scoreRepo,
        audioRepository: audioRepo,
      );

      await vm.initialize();

      expect(vm.highScore, 5);
      expect(vm.blinkSensitivity, 0.6);
      expect(vm.visionSession.hasLivePreview, isTrue);
      expect(vm.blinkControlEnabled, isTrue);
      expect(vm.showArCameraBackground, isTrue);

      // Mematikan kontrol kedipan langsung menghentikan kamera & menyembunyikan facecam
      await vm.setBlinkControlEnabled(false);
      expect(vm.blinkControlEnabled, isFalse);
      expect(vm.showArCameraBackground, isFalse);
      expect(visionRepo.stopCount, greaterThanOrEqualTo(1));

      // Menyalakan lagi langsung mengaktifkan kamera kembali
      await vm.setBlinkControlEnabled(true);
      expect(vm.blinkControlEnabled, isTrue);
      expect(vm.showArCameraBackground, isTrue);
      expect(visionRepo.startCount, 2);

      vm.dispose();
      await visionRepo.dispose();
    });

    test('kedipan memicu lompatan & memutar SFX lompat serta BGM saat mulai',
        () async {
      final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository();
      final _FakeVisionRepository visionRepo = _FakeVisionRepository(
        sessionToReturn: const VisionSessionInfo(
          state: VisionTrackingState.running,
          textureId: 1,
        ),
      );
      final _SpyAudioRepository audioRepo = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        engine: GameEngine(random: Random(11)),
        blinkDetector: BlinkDetector(sensitivity: 0.6),
        visionRepository: visionRepo,
        highScoreRepository: scoreRepo,
        audioRepository: audioRepo,
      );

      await vm.initialize();
      vm.startGame();
      expect(audioRepo.bgmStarts, 1);
      expect(vm.engine.runner.isGrounded, isTrue);

      // Saat mode Kedipan Mata ON, input tap manual/spasi harus diabaikan sepenuhnya
      vm.triggerManualJump();
      expect(vm.engine.runner.isGrounded, isTrue);
      expect(audioRepo.jumpSfx, 0);

      visionRepo.controller.add(
        const BlinkSample(
          eyeBlinkLeft: 0.82,
          eyeBlinkRight: 0.85,
          faceDetected: true,
          timestampMs: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(vm.blinkPulseCount, 1);
      expect(vm.engine.runner.isGrounded, isFalse);
      expect(audioRepo.jumpSfx, 1);

      vm.dispose();
      await visionRepo.dispose();
    });

    test('otomatis fallback ke mode tap bila izin kamera ditolak', () async {
      final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository();
      final _FakeVisionRepository visionRepo = _FakeVisionRepository(
        sessionToReturn: const VisionSessionInfo(
          state: VisionTrackingState.permissionDenied,
          message: 'Izin kamera ditolak',
        ),
      );
      final _SpyAudioRepository audioRepo = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        engine: GameEngine(random: Random(12)),
        blinkDetector: BlinkDetector(),
        visionRepository: visionRepo,
        highScoreRepository: scoreRepo,
        audioRepository: audioRepo,
      );

      await vm.initialize();

      expect(vm.visionSession.state, VisionTrackingState.permissionDenied);
      expect(vm.blinkControlEnabled, isFalse);
      expect(vm.showArCameraBackground, isFalse);

      vm.startGame();
      vm.triggerManualJump();
      expect(vm.engine.runner.isGrounded, isFalse);
      expect(audioRepo.jumpSfx, 1);

      vm.dispose();
      await visionRepo.dispose();
    });

    test('memutar SFX skor, fanfare rekor baru, pause/resume BGM, dan simpan mute',
        () async {
      final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository()
        ..storedHighScore = 1;
      final _FakeVisionRepository visionRepo = _FakeVisionRepository(
        sessionToReturn: const VisionSessionInfo(
          state: VisionTrackingState.unavailable,
        ),
      );
      final _SpyAudioRepository audioRepo = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        engine: GameEngine(random: Random(13)),
        blinkDetector: BlinkDetector(),
        visionRepository: visionRepo,
        highScoreRepository: scoreRepo,
        audioRepository: audioRepo,
      );

      await vm.initialize();
      vm.startGame();

      // Lewati 2 rintangan -> skor 2 (> rekor lama 1)
      for (int id = 1; id <= 2; id++) {
        vm.engine.injectObstaclesForTesting(<ObstacleEntity>[
          ObstacleEntity(
            id: id,
            type: ObstacleType.banana,
            x: GameConfig.runnerX - 150.0,
            groundY: GameConfig.groundY,
          ),
        ]);
        vm.tick(0.016);
      }

      expect(vm.score, 2);
      expect(vm.highScore, 2);
      expect(vm.isNewHighScore, isTrue);
      expect(audioRepo.scoreSfx, 2);
      expect(scoreRepo.storedHighScore, 2);

      // Pause & resume menjeda lalu melanjutkan BGM
      vm.pauseGame();
      expect(vm.status, GameStatus.paused);
      expect(audioRepo.bgmPauses, 1);

      vm.resumeGame();
      expect(vm.status, GameStatus.playing);
      expect(audioRepo.bgmResumes, 1);

      // Tabrakan saat memegang rekor baru -> stop BGM + fanfare rekor baru
      vm.engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 99,
          type: ObstacleType.woodenBox,
          x: GameConfig.runnerX + 10.0,
          groundY: GameConfig.groundY,
        ),
      ]);
      vm.tick(0.016);
      expect(vm.status, GameStatus.gameOver);
      expect(audioRepo.bgmStops, 1);
      expect(audioRepo.newRecordSfx, 1);

      // Toggle mute tersimpan
      await vm.toggleAudioMuted();
      expect(vm.isAudioMuted, isTrue);
      expect(scoreRepo.storedMuted, isTrue);

      vm.dispose();
      await visionRepo.dispose();
    });

    test(
      'menampilkan Prominent Disclosure saat cold start pertama sebelum meminta kamera',
      () async {
        final _FakeHighScoreRepository scoreRepo =
            _FakeHighScoreRepository(storedDisclosureAccepted: false);
        final _FakeVisionRepository visionRepo = _FakeVisionRepository(
          sessionToReturn: const VisionSessionInfo(
            state: VisionTrackingState.running,
            textureId: 9,
          ),
        );
        final _SpyAudioRepository audioRepo = _SpyAudioRepository();

        final GameViewModel vm = GameViewModel(
          engine: GameEngine(random: Random(14)),
          blinkDetector: BlinkDetector(),
          visionRepository: visionRepo,
          highScoreRepository: scoreRepo,
          audioRepository: audioRepo,
        );

        await vm.initialize();

        // Belum boleh memanggil startTracking sebelum pengguna menyetujui disclosure
        expect(vm.needsCameraDisclosure, isTrue);
        expect(visionRepo.startCount, 0);

        await vm.acceptCameraDisclosureAndStart();
        expect(vm.needsCameraDisclosure, isFalse);
        expect(scoreRepo.storedDisclosureAccepted, isTrue);
        expect(visionRepo.startCount, 1);
        expect(vm.showArCameraBackground, isTrue);

        vm.dispose();
        await visionRepo.dispose();
      },
    );

    test(
      'mencegah race condition lifecycle saat dialog izin kamera OS sedang tampil (initializing)',
      () async {
        final Completer<VisionSessionInfo> permissionCompleter =
            Completer<VisionSessionInfo>();
        final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository();
        final _FakeVisionRepository visionRepo = _FakeVisionRepository(
          sessionToReturn: const VisionSessionInfo(
            state: VisionTrackingState.running,
            textureId: 11,
          ),
          startCompleter: permissionCompleter,
        );
        final _SpyAudioRepository audioRepo = _SpyAudioRepository();

        final GameViewModel vm = GameViewModel(
          engine: GameEngine(random: Random(15)),
          blinkDetector: BlinkDetector(),
          visionRepository: visionRepo,
          highScoreRepository: scoreRepo,
          audioRepository: audioRepo,
        );

        final Future<void> initFuture = vm.initialize();
        await Future<void>.delayed(Duration.zero);

        expect(vm.visionSession.state, VisionTrackingState.initializing);
        expect(visionRepo.startCount, 1);

        // Simulasikan pause & resume selama dialog izin sistem berlangsung
        await vm.handleAppPaused();
        await vm.handleAppResumed();

        // Tidak boleh menghentikan kamera atau memicu startTracking kedua!
        expect(visionRepo.stopCount, 0);
        expect(visionRepo.startCount, 1);

        permissionCompleter.complete(
          const VisionSessionInfo(
            state: VisionTrackingState.running,
            textureId: 11,
          ),
        );
        await initFuture;

        expect(vm.blinkControlEnabled, isTrue);
        expect(vm.showArCameraBackground, isTrue);

        // Buka pengaturan aplikasi saat permanentlyDenied diteruskan ke repository
        await vm.openCameraPermissionSettings();
        expect(visionRepo.openSettingsCount, 1);

        vm.dispose();
        await visionRepo.dispose();
      },
    );

    test(
      'prepareAppExit menjeda gameplay, menghentikan BGM, dan menutup kamera AR',
      () async {
        final _FakeHighScoreRepository scoreRepo = _FakeHighScoreRepository();
        final _FakeVisionRepository visionRepo = _FakeVisionRepository(
          sessionToReturn: const VisionSessionInfo(
            state: VisionTrackingState.running,
            textureId: 21,
          ),
        );
        final _SpyAudioRepository audioRepo = _SpyAudioRepository();

        final GameViewModel vm = GameViewModel(
          engine: GameEngine(random: Random(16)),
          blinkDetector: BlinkDetector(),
          visionRepository: visionRepo,
          highScoreRepository: scoreRepo,
          audioRepository: audioRepo,
        );

        await vm.initialize();
        vm.startGame();
        expect(vm.status, GameStatus.playing);
        expect(vm.showArCameraBackground, isTrue);

        await vm.prepareAppExit();

        expect(vm.status, GameStatus.paused);
        expect(audioRepo.bgmStops, 1);
        expect(visionRepo.stopCount, 1);
        expect(vm.visionSession.state, VisionTrackingState.idle);

        vm.dispose();
        await visionRepo.dispose();
      },
    );
  });
}
