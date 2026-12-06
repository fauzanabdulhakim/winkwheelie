import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/blink_sample.dart';
import '../../domain/entities/environment_state.dart';
import '../../domain/entities/game_status.dart';
import '../../domain/repositories/game_audio_repository.dart';
import '../../domain/repositories/high_score_repository.dart';
import '../../domain/repositories/vision_tracking_repository.dart';
import '../../domain/services/blink_detector.dart';
import '../../domain/services/game_engine.dart';

/// ViewModel utama (pola MVVM) yang mengorkestrasi [GameEngine], [BlinkDetector],
/// [VisionTrackingRepository], [HighScoreRepository], dan [GameAudioRepository].
class GameViewModel extends ChangeNotifier {
  GameViewModel({
    required this._engine,
    required this._blinkDetector,
    required this._visionRepository,
    required this._highScoreRepository,
    required this._audioRepository,
  });

  final GameEngine _engine;
  final BlinkDetector _blinkDetector;
  final VisionTrackingRepository _visionRepository;
  final HighScoreRepository _highScoreRepository;
  final GameAudioRepository _audioRepository;

  StreamSubscription<BlinkSample>? _blinkSubscription;

  VisionSessionInfo _visionSession = const VisionSessionInfo(
    state: VisionTrackingState.idle,
  );
  BlinkSample _latestSample = BlinkSample.noFace(timestampMs: 0);

  int _highScore = 0;
  bool _isNewHighScore = false;
  bool _blinkControlEnabled = true;
  bool _isAudioMuted = false;
  bool _flipCameraHorizontal = false;
  bool _needsCameraDisclosure = false;
  int _lastBlinkPulseCount = 0;
  bool _disposed = false;

  GameEngine get engine => _engine;
  GameStatus get status => _engine.status;
  int get score => _engine.score;
  int get highScore => _highScore;
  bool get isNewHighScore => _isNewHighScore;
  double get speedMultiplier => _engine.speedMultiplier;
  EnvironmentState get environment => _engine.environment;

  VisionSessionInfo get visionSession => _visionSession;
  BlinkSample get latestSample => _latestSample;
  double get blinkSensitivity => _blinkDetector.sensitivity;
  double get closeThreshold => _blinkDetector.closeThreshold;
  bool get blinkControlEnabled => _blinkControlEnabled;
  bool get isAudioMuted => _isAudioMuted;
  bool get flipCameraHorizontal => _flipCameraHorizontal;
  bool get needsCameraDisclosure => _needsCameraDisclosure;
  int get blinkPulseCount => _lastBlinkPulseCount;

  /// Bernilai `true` saat kontrol kedipan aktif dan kamera native memiliki preview siap tampil full-screen.
  bool get showArCameraBackground =>
      _blinkControlEnabled && _visionSession.hasLivePreview;

  /// Memuat skor tertinggi, preferensi audio & sensitivitas, lalu memeriksa pengungkapan privasi kamera.
  Future<void> initialize() async {
    _highScore = await _highScoreRepository.getHighScore();
    final double savedSensitivity =
        await _highScoreRepository.getBlinkSensitivity();
    _blinkDetector.setSensitivity(savedSensitivity);
    _isAudioMuted = await _highScoreRepository.getAudioMuted();
    await _audioRepository.setMuted(_isAudioMuted);
    final bool disclosureAccepted =
        await _highScoreRepository.getCameraDisclosureAccepted();
    _needsCameraDisclosure = !disclosureAccepted;
    _safeNotify();

    // Jangan langsung memicu dialog izin sistem Android saat cold start sebelum pengguna
    // melihat Prominent Disclosure penggunaan kamera on-device.
    if (_blinkControlEnabled && !_needsCameraDisclosure) {
      await startVisionTracking();
    }
  }

  /// Menyetujui pengungkapan privasi kamera lalu menyalakan mode AR & meminta izin sistem.
  Future<void> acceptCameraDisclosureAndStart() async {
    unawaited(_audioRepository.playButtonSfx());
    _needsCameraDisclosure = false;
    _blinkControlEnabled = true;
    _safeNotify();
    await _highScoreRepository.saveCameraDisclosureAccepted(true);
    await startVisionTracking();
  }

  /// Menolak kamera saat onboarding awal dan langsung masuk ke Mode Ketuk Layar (tanpa kamera).
  Future<void> declineCameraDisclosure() async {
    unawaited(_audioRepository.playButtonSfx());
    _needsCameraDisclosure = false;
    _blinkControlEnabled = false;
    _safeNotify();
    await _highScoreRepository.saveCameraDisclosureAccepted(true);
    await stopVisionTracking();
  }

  /// Membuka Pengaturan Aplikasi Android bila pengguna menolak izin kamera secara permanen.
  Future<void> openCameraPermissionSettings() async {
    unawaited(_audioRepository.playButtonSfx());
    await _visionRepository.openAppSettings();
  }

  /// Menyalakan kamera native + MediaPipe Face Landmarker.
  Future<void> startVisionTracking() async {
    if (_visionSession.state == VisionTrackingState.initializing) {
      return;
    }
    _visionSession = const VisionSessionInfo(
      state: VisionTrackingState.initializing,
      message: 'Menyiapkan kamera & pelacak kedipan MediaPipe...',
    );
    _safeNotify();

    await _blinkSubscription?.cancel();
    _blinkSubscription = _visionRepository.blinkSamples.listen(
      _onBlinkSampleReceived,
      onError: (_) {
        // Fallback diam ke mode tap jika stream native mengalami gangguan
      },
    );

    final VisionSessionInfo session = await _visionRepository.startTracking();
    _visionSession = session;
    if (session.state != VisionTrackingState.running) {
      _blinkControlEnabled = false;
    } else {
      _blinkControlEnabled = true;
    }
    _safeNotify();
  }

  /// Menghentikan kamera AR saat kontrol dimatikan atau aplikasi masuk latar belakang.
  Future<void> stopVisionTracking() async {
    await _blinkSubscription?.cancel();
    _blinkSubscription = null;
    await _visionRepository.stopTracking();
    _visionSession = const VisionSessionInfo(state: VisionTrackingState.idle);
    _latestSample = BlinkSample.noFace(timestampMs: 0);
    _blinkDetector.reset();
    _safeNotify();
  }

  /// Mengaktifkan atau menonaktifkan kontrol kedipan mata sekaligus menampilkan/mematikan facecam full-screen.
  Future<void> setBlinkControlEnabled(bool enabled) async {
    unawaited(_audioRepository.playButtonSfx());
    if (_blinkControlEnabled == enabled) {
      return;
    }
    _blinkControlEnabled = enabled;
    _safeNotify();

    if (enabled) {
      await startVisionTracking();
    } else {
      await stopVisionTracking();
    }
  }

  /// Membalik arah horizontal tampilan kamera depan secara opsional jika diperlukan perangkat tertentu.
  void toggleFlipCameraHorizontal() {
    unawaited(_audioRepository.playButtonSfx());
    _flipCameraHorizontal = !_flipCameraHorizontal;
    _safeNotify();
  }

  /// Mengubah status bisu (mute/unmute) untuk BGM & SFX dan menyimpannya ke preferensi lokal.
  Future<void> toggleAudioMuted() async {
    _isAudioMuted = !_isAudioMuted;
    await _audioRepository.setMuted(_isAudioMuted);
    if (!_isAudioMuted) {
      unawaited(_audioRepository.playButtonSfx());
      if (_engine.status == GameStatus.playing) {
        unawaited(_audioRepository.startBgm());
      }
    }
    _safeNotify();
    await _highScoreRepository.saveAudioMuted(_isAudioMuted);
  }

  /// Mengatur dan menyimpan sensitivitas deteksi kedipan mata (0.0 - 1.0).
  Future<void> updateBlinkSensitivity(double value) async {
    final double clamped = value.clamp(0.0, 1.0);
    _blinkDetector.setSensitivity(clamped);
    _safeNotify();
    await _highScoreRepository.saveBlinkSensitivity(clamped);
  }

  /// Memulai sesi permainan dari menu utama beserta musik latar.
  void startGame() {
    _isNewHighScore = false;
    _engine.start();
    unawaited(_audioRepository.playButtonSfx());
    unawaited(_audioRepository.startBgm());
    _safeNotify();
  }

  /// Menjeda sesi permainan yang sedang berjalan dan menjeda BGM.
  void pauseGame() {
    if (_engine.status == GameStatus.playing) {
      _engine.pause();
      unawaited(_audioRepository.pauseBgm());
      _safeNotify();
    }
  }

  /// Melanjutkan permainan yang dijeda beserta BGM.
  void resumeGame() {
    if (_engine.status == GameStatus.paused) {
      _engine.resume();
      unawaited(_audioRepository.playButtonSfx());
      unawaited(_audioRepository.resumeBgm());
      _safeNotify();
    }
  }

  /// Mengulang permainan dalam 1 ketukan dan menyalakan ulang BGM.
  void restartGame() {
    _isNewHighScore = false;
    _blinkDetector.reset();
    _engine.restart();
    unawaited(_audioRepository.playButtonSfx());
    unawaited(_audioRepository.startBgm());
    _safeNotify();
  }

  /// Kembali ke layar awal dan menghentikan BGM.
  void returnToMenu() {
    _isNewHighScore = false;
    _engine.resetToReady();
    unawaited(_audioRepository.playButtonSfx());
    unawaited(_audioRepository.stopBgm());
    _safeNotify();
  }

  /// Memicu lompatan dari input sentuh (tap layar / tombol spasi) HANYA ketika
  /// mode Kedipan Mata dalam keadaan nonaktif (Mode Ketuk Layar).
  void triggerManualJump() {
    if (_blinkControlEnabled) {
      return;
    }
    if (_engine.status == GameStatus.ready) {
      startGame();
      return;
    }
    if (_engine.triggerJump()) {
      unawaited(_audioRepository.playJumpSfx());
    }
  }

  /// Dipanggil saat aplikasi masuk latar belakang agar BGM dan kamera berhenti aman.
  ///
  /// Bila kamera sedang dalam fase `initializing` (mis. dialog izin sistem Android sedang
  /// ditampilkan di atas Activity), pelacakan TIDAK dihentikan agar bebas dari race condition.
  Future<void> handleAppPaused() async {
    pauseGame();
    await _audioRepository.pauseBgm();
    if (_blinkControlEnabled &&
        _visionSession.state != VisionTrackingState.initializing) {
      await stopVisionTracking();
    }
  }

  /// Dipanggil saat aplikasi kembali aktif di layar depan.
  Future<void> handleAppResumed() async {
    if (_blinkControlEnabled &&
        !_needsCameraDisclosure &&
        _visionSession.state != VisionTrackingState.initializing &&
        _visionSession.state != VisionTrackingState.running) {
      await startVisionTracking();
    }
  }

  /// Menghentikan seluruh sesi aktif (gameplay, audio, dan kamera AR) secara
  /// bersih sebelum aplikasi ditutup setelah pengguna mengonfirmasi keluar.
  Future<void> prepareAppExit() async {
    pauseGame();
    await _audioRepository.stopBgm();
    await stopVisionTracking();
  }

  /// Dipanggil setiap frame oleh Flame Game loop untuk memajukan simulasi domain & memicu SFX.
  GameStepResult tick(double dt) {
    final GameStatus previousStatus = _engine.status;
    final int previousScore = _engine.score;
    final EnvironmentState previousEnv = _engine.environment;
    final GameStepResult step = _engine.update(dt);
    final EnvironmentState currentEnv = _engine.environment;
    final bool envLabelChanged =
        previousEnv.currentPhase != currentEnv.currentPhase ||
            previousEnv.weather != currentEnv.weather;

    if (step.jumped) {
      unawaited(_audioRepository.playJumpSfx());
    } else if (step.landed) {
      unawaited(_audioRepository.playLandSfx());
    }

    if (step.scored && _engine.score != previousScore) {
      unawaited(_audioRepository.playScoreSfx());
      if (_engine.score > _highScore) {
        _highScore = _engine.score;
        _isNewHighScore = true;
        unawaited(_highScoreRepository.saveHighScore(_highScore));
      }
      _safeNotify();
    } else if (step.collided || _engine.status != previousStatus) {
      if (_engine.score > _highScore) {
        _highScore = _engine.score;
        _isNewHighScore = true;
      }
      if (_isNewHighScore) {
        unawaited(_highScoreRepository.saveHighScore(_highScore));
      }
      if (step.collided) {
        unawaited(_audioRepository.stopBgm());
        if (_isNewHighScore) {
          unawaited(_audioRepository.playNewRecordSfx());
        } else {
          unawaited(_audioRepository.playGameOverSfx());
        }
      }
      _safeNotify();
    } else if (envLabelChanged) {
      _safeNotify();
    }

    return step;
  }

  /// Dipanggil untuk mensimulasikan sampel kedipan dalam pengujian/kalibrasi.
  @visibleForTesting
  void handleExternalBlinkSample(BlinkSample sample) {
    _onBlinkSampleReceived(sample);
  }

  void _onBlinkSampleReceived(BlinkSample sample) {
    _latestSample = sample;
    if (_blinkControlEnabled && _blinkDetector.process(sample)) {
      _lastBlinkPulseCount++;
      if (_engine.status == GameStatus.playing && _engine.triggerJump()) {
        unawaited(_audioRepository.playJumpSfx());
      }
    }
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_blinkSubscription?.cancel());
    unawaited(_visionRepository.stopTracking());
    unawaited(_audioRepository.dispose());
    super.dispose();
  }
}
