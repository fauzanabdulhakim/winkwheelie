import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/game_status.dart';
import '../game/wink_wheelie_flame_game.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/camera_ar_preview.dart';
import '../widgets/game_hud_overlay.dart';
import '../widgets/game_over_overlay.dart';
import '../widgets/pause_menu_overlay.dart';
import '../widgets/privacy_disclosure_dialogs.dart';
import '../widgets/start_menu_overlay.dart';

/// Layar utama Wink Wheelie yang menggabungkan:
/// - Lapisan 1: Kamera AR full-screen (`ArCameraBackground`) HANYA saat kontrol kedipan aktif.
/// - Lapisan 2: Arena Flame 2D Canvas (transparan saat AR aktif, latar arcade penuh saat AR off).
/// - Lapisan 3: HUD responsif + bilah meteran kedipan (hanya saat AR aktif) + menu overlay.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    this.autoInitialize = true,
    this.cameraTextureOverride,
  });

  final GameViewModel viewModel;

  /// Dapat dimatikan saat widget test untuk mengontrol inisialisasi secara deterministik.
  final bool autoInitialize;

  /// Pengganti widget GPU [Texture] khusus lingkungan uji headless.
  final Widget? cameraTextureOverride;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final WinkWheelieFlameGame _flameGame;
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _flameGame = WinkWheelieFlameGame(viewModel: widget.viewModel);
    if (widget.autoInitialize) {
      unawaited(widget.viewModel.initialize());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.inactive) {
      // Jeda gameplay bila sedang aktif tanpa mematikan sesi inisialisasi izin kamera OS
      widget.viewModel.pauseGame();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(widget.viewModel.handleAppPaused());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(widget.viewModel.handleAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (KeyEvent event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.space) {
          widget.viewModel.triggerManualJump();
        }
      },
      child: Scaffold(
        body: AnimatedBuilder(
          animation: widget.viewModel,
          builder: (BuildContext context, _) {
            final GameViewModel vm = widget.viewModel;
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Lapisan 1: Facecam full-screen sebagai background game HANYA saat kontrol kedipan ON
                if (vm.showArCameraBackground)
                  Positioned.fill(
                    key: const Key('ar_camera_full_background'),
                    child: ArCameraBackground(
                      session: vm.visionSession,
                      flipHorizontal: vm.flipCameraHorizontal,
                      textureOverride: widget.cameraTextureOverride,
                    ),
                  ),

                // Lapisan 2: Arena permainan 2D Flame Engine (60–120 FPS)
                GameWidget<WinkWheelieFlameGame>(game: _flameGame),

                // Lapisan 3: HUD & Bilah Status Kedipan responsif (bebas overflow)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (vm.status == GameStatus.playing ||
                            vm.status == GameStatus.paused)
                          GameHudOverlay(
                            score: vm.score,
                            highScore: vm.highScore,
                            speedMultiplier: vm.speedMultiplier,
                            environmentLabel:
                                '${vm.environment.currentPhase.displayName} • ${vm.environment.weather.displayName}',
                            isAudioMuted: vm.isAudioMuted,
                            onToggleMute: () {
                              unawaited(vm.toggleAudioMuted());
                            },
                            onPausePressed: vm.pauseGame,
                          ),
                        if (vm.blinkControlEnabled) ...<Widget>[
                          if (vm.status == GameStatus.playing ||
                              vm.status == GameStatus.paused)
                            const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.topRight,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 230),
                              child: ArBlinkStatusBar(
                                key: const Key('ar_blink_status_bar'),
                                session: vm.visionSession,
                                latestSample: vm.latestSample,
                                closeThreshold: vm.closeThreshold,
                                onRetryCamera: () {
                                  unawaited(vm.startVisionTracking());
                                },
                                onOpenAppSettings: () {
                                  unawaited(vm.openCameraPermissionSettings());
                                },
                                onFlipCamera: vm.toggleFlipCameraHorizontal,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Lapisan 4: Overlay Menu sesuai status permainan (dibungkus SafeArea untuk Edge-to-Edge API 36)
                if (vm.status == GameStatus.ready)
                  SafeArea(
                    child: StartMenuOverlay(
                      highScore: vm.highScore,
                      sensitivity: vm.blinkSensitivity,
                      blinkControlEnabled: vm.blinkControlEnabled,
                      isAudioMuted: vm.isAudioMuted,
                      blinkPulseCount: vm.blinkPulseCount,
                      visionSession: vm.visionSession,
                      onStartPressed: vm.startGame,
                      onSensitivityChanged: (double value) {
                        unawaited(vm.updateBlinkSensitivity(value));
                      },
                      onBlinkToggleChanged: (bool enabled) {
                        unawaited(vm.setBlinkControlEnabled(enabled));
                      },
                      onAudioTogglePressed: () {
                        unawaited(vm.toggleAudioMuted());
                      },
                      onOpenAppSettings: () {
                        unawaited(vm.openCameraPermissionSettings());
                      },
                      onOpenPrivacyPolicy: () {
                        unawaited(showPrivacyPolicyDialog(context));
                      },
                    ),
                  ),

                if (vm.status == GameStatus.paused)
                  PauseMenuOverlay(
                    sensitivity: vm.blinkSensitivity,
                    blinkControlEnabled: vm.blinkControlEnabled,
                    isAudioMuted: vm.isAudioMuted,
                    onSensitivityChanged: (double value) {
                      unawaited(vm.updateBlinkSensitivity(value));
                    },
                    onBlinkToggleChanged: (bool enabled) {
                      unawaited(vm.setBlinkControlEnabled(enabled));
                    },
                    onAudioTogglePressed: () {
                      unawaited(vm.toggleAudioMuted());
                    },
                    onResumePressed: vm.resumeGame,
                    onRestartPressed: vm.restartGame,
                    onMenuPressed: vm.returnToMenu,
                  ),

                if (vm.status == GameStatus.gameOver)
                  GameOverOverlay(
                    score: vm.score,
                    highScore: vm.highScore,
                    isNewHighScore: vm.isNewHighScore,
                    onRestartPressed: vm.restartGame,
                    onMenuPressed: vm.returnToMenu,
                  ),

                // Lapisan 5: Prominent Disclosure izin kamera pertama kali (Google Play User Data Policy)
                if (vm.needsCameraDisclosure)
                  CameraDisclosureOverlay(
                    onAcceptCamera: () {
                      unawaited(vm.acceptCameraDisclosureAndStart());
                    },
                    onDeclineCamera: () {
                      unawaited(vm.declineCameraDisclosure());
                    },
                    onOpenPrivacyPolicy: () {
                      unawaited(showPrivacyPolicyDialog(context));
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
