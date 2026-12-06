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
  int _highScore = 3;
  double _sensitivity = 0.55;
  bool _muted = false;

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
}

class _StubVisionRepo implements VisionTrackingRepository {
  _StubVisionRepo({required this.livePreview});

  final bool livePreview;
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
    return const VisionSessionInfo(
      state: VisionTrackingState.unavailable,
      message: 'Mode uji widget aktif',
    );
  }

  @override
  Future<void> stopTracking() async {}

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
}
