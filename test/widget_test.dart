import 'dart:async';
import 'dart:math';

import 'package:wink_wheelie/app/wink_wheelie_app.dart';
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
import 'package:material_ui/material_ui.dart';

class _InMemoryScoreRepo implements HighScoreRepository {
  _InMemoryScoreRepo({this.disclosureAccepted = true});

  int _highScore = 3;
  double _sensitivity = 0.55;
  bool _muted = false;
  bool disclosureAccepted;

  @override
  Future<int> getHighScore() async => _highScore;

  @override
  Future<void> saveHighScore(int score) async {
    if (score > _highScore) {
      _highScore = score;
    }
  }

  @override
  Future<double> getBlinkSensitivity() async => _sensitivity;

  @override
  Future<void> saveBlinkSensitivity(double sensitivity) async {
    _sensitivity = sensitivity;
  }

  @override
  Future<bool> getAudioMuted() async => _muted;

  @override
  Future<void> saveAudioMuted(bool muted) async {
    _muted = muted;
  }

  @override
  Future<bool> getCameraDisclosureAccepted() async => disclosureAccepted;

  @override
  Future<void> saveCameraDisclosureAccepted(bool accepted) async {
    disclosureAccepted = accepted;
  }
}

class _StubVisionRepo implements VisionTrackingRepository {
  _StubVisionRepo({
    required this.livePreview,
    this.permanentlyDenied = false,
  });

  final bool livePreview;
  final bool permanentlyDenied;
  int openSettingsCalls = 0;
  final StreamController<BlinkSample> _controller =
      StreamController<BlinkSample>.broadcast();

  @override
  Stream<BlinkSample> get blinkSamples => _controller.stream;

  @override
  Future<VisionSessionInfo> startTracking() async {
    if (livePreview) {
      return const VisionSessionInfo(
        state: VisionTrackingState.running,
        textureId: 12,
        previewWidth: 720,
        previewHeight: 1280,
      );
    }
    if (permanentlyDenied) {
      return const VisionSessionInfo(
        state: VisionTrackingState.permissionDenied,
        permanentlyDenied: true,
        message: 'Izin kamera ditolak permanen.',
      );
    }
    return const VisionSessionInfo(
      state: VisionTrackingState.unavailable,
      message: 'Mode uji widget aktif',
    );
  }

  @override
  Future<void> stopTracking() async {}

  @override
  Future<void> openAppSettings() async {
    openSettingsCalls++;
  }

  Future<void> dispose() => _controller.close();
}

class _NoopAudioRepo implements GameAudioRepository {
  bool _muted = false;

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async => _muted = muted;

  @override
  Future<void> startBgm() async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  Future<void> stopBgm() async {}

  @override
  Future<void> playJumpSfx() async {}

  @override
  Future<void> playLandSfx() async {}

  @override
  Future<void> playScoreSfx() async {}

  @override
  Future<void> playGameOverSfx() async {}

  @override
  Future<void> playNewRecordSfx() async {}

  @override
  Future<void> playButtonSfx() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets(
    'facecam tampil full-screen saat kedipan aktif, hilang saat OFF, dan bebas overflow pada textScaler 1.3x',
    (WidgetTester tester) async {
      final _StubVisionRepo visionRepo = _StubVisionRepo(livePreview: true);
      final GameViewModel viewModel = GameViewModel(
        engine: GameEngine(random: Random(7)),
        blinkDetector: BlinkDetector(),
        visionRepository: visionRepo,
        highScoreRepository: _InMemoryScoreRepo(),
        audioRepository: _NoopAudioRepo(),
      );

      await viewModel.initialize();
      viewModel.handleExternalBlinkSample(
        const BlinkSample(
          eyeBlinkLeft: 0.25,
          eyeBlinkRight: 0.28,
          faceDetected: true,
          timestampMs: 1000,
          inferenceLatencyMs: 107,
        ),
      );

      // Atur ukuran layar sempit + SystemTextScaler 1.3x (lebih ekstrem dari 1.15x Samsung)
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        WinkWheelieApp(
          viewModelOverride: viewModel,
          autoInitialize: false,
          cameraTextureOverride: const ColoredBox(color: Colors.black87),
        ),
      );
      await tester.pump();

      // Saat kontrol kedipan ON -> background kamera full-screen & bilah status AR tampil tanpa overflow
      expect(find.byKey(const Key('ar_camera_full_background')), findsOneWidget);
      expect(find.byKey(const Key('ar_blink_status_bar')), findsOneWidget);

      // Matikan kontrol kedipan mata -> facecam full-screen & bilah status AR hilang total
      unawaited(viewModel.setBlinkControlEnabled(false));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('ar_camera_full_background')), findsNothing);
      expect(find.byKey(const Key('ar_blink_status_bar')), findsNothing);

      // Alur Start -> Playing -> Pause -> GameOver -> 1-Tap Restart tetap mulus
      await tester.tap(find.byKey(const Key('start_game_button')));
      await tester.pump();

      expect(viewModel.status, GameStatus.playing);
      expect(find.text('SKOR'), findsOneWidget);
      expect(find.byKey(const Key('hud_mute_button')), findsOneWidget);
      expect(find.byKey(const Key('pause_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('pause_button')));
      await tester.pump();
      expect(find.text('PERMAINAN DIJEDA'), findsOneWidget);

      await tester.tap(find.byKey(const Key('resume_game_button')));
      await tester.pump();
      expect(viewModel.status, GameStatus.playing);

      viewModel.engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 1,
          type: ObstacleType.trafficCone,
          x: GameConfig.runnerX + 10.0,
          groundY: GameConfig.groundY,
        ),
      ]);
      viewModel.tick(0.016);
      await tester.pump();

      expect(viewModel.status, GameStatus.gameOver);
      expect(find.text('GAME OVER'), findsOneWidget);

      await tester.tap(find.byKey(const Key('restart_game_button')));
      await tester.pump();
      expect(viewModel.status, GameStatus.playing);
      expect(viewModel.score, 0);

      viewModel.dispose();
      await visionRepo.dispose();
    },
  );

  testWidgets(
    'Prominent Disclosure, dialog Kebijakan Privasi, tombol Pengaturan Permanently Denied, dan GameOver landscape bebas overflow',
    (WidgetTester tester) async {
      final _StubVisionRepo visionRepo = _StubVisionRepo(
        livePreview: false,
        permanentlyDenied: true,
      );
      final _InMemoryScoreRepo scoreRepo =
          _InMemoryScoreRepo(disclosureAccepted: false);
      final GameViewModel viewModel = GameViewModel(
        engine: GameEngine(random: Random(9)),
        blinkDetector: BlinkDetector(),
        visionRepository: visionRepo,
        highScoreRepository: scoreRepo,
        audioRepository: _NoopAudioRepo(),
      );

      await viewModel.initialize();

      // Uji pada layar landscape pendek + font besar (skenario ekstrem Edge-to-Edge API 36)
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        WinkWheelieApp(
          viewModelOverride: viewModel,
          autoInitialize: false,
        ),
      );
      await tester.pump();

      // 1. Prominent Disclosure tampil di atas menu saat pertama kali dibuka
      expect(find.byKey(const Key('camera_disclosure_card')), findsOneWidget);

      // Setujui kamera -> langsung diarahkan ke sesi (yang mengembalikan permanentlyDenied)
      await tester.ensureVisible(
        find.byKey(const Key('accept_camera_disclosure_button')),
      );
      await tester.tap(
        find.byKey(const Key('accept_camera_disclosure_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('camera_disclosure_card')), findsNothing);
      expect(
        find.byKey(const Key('open_camera_settings_button')),
        findsOneWidget,
      );

      // 2. Ketuk tombol Pengaturan Izin Kamera -> memanggil native openAppSettings
      await tester.ensureVisible(
        find.byKey(const Key('open_camera_settings_button')),
      );
      await tester.tap(find.byKey(const Key('open_camera_settings_button')));
      await tester.pump();
      expect(visionRepo.openSettingsCalls, 1);

      // 3. Ketuk tombol Kebijakan Privasi -> dialog Kebijakan Privasi tampil
      await tester.ensureVisible(find.byKey(const Key('privacy_policy_button')));
      await tester.tap(find.byKey(const Key('privacy_policy_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('privacy_policy_dialog')), findsOneWidget);

      await tester.tap(find.byKey(const Key('close_privacy_dialog_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('privacy_policy_dialog')), findsNothing);

      // 4. Masuk ke Game Over pada landscape 640x360 -> harus 100% bebas RenderFlex overflow
      viewModel.startGame();
      viewModel.engine.injectObstaclesForTesting(<ObstacleEntity>[
        const ObstacleEntity(
          id: 5,
          type: ObstacleType.trafficCone,
          x: GameConfig.runnerX + 8.0,
          groundY: GameConfig.groundY,
        ),
      ]);
      viewModel.tick(0.016);
      await tester.pump();
      expect(find.text('GAME OVER'), findsOneWidget);

      viewModel.dispose();
      await visionRepo.dispose();
    },
  );
}
