import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/game_status.dart';
import '../game/wink_wheelie_flame_game.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/camera_ar_preview.dart';
import '../widgets/exit_confirmation_dialog.dart';
import '../widgets/game_hud_overlay.dart';
import '../widgets/game_over_overlay.dart';
import '../widgets/pause_menu_overlay.dart';
import '../widgets/privacy_disclosure_dialogs.dart';
import '../widgets/start_menu_overlay.dart';

/// Layar utama Wink Wheelie yang menggabungkan:
/// - Lapisan 1: Kamera AR full-screen (`ArCameraBackground`) HANYA saat kontrol kedipan aktif.
/// - Lapisan 2: Arena Flame 2D Canvas (transparan saat AR aktif, latar arcade penuh saat AR off).
/// - Lapisan 3: HUD responsif (saat bermain/jeda) + lobi/menu overlay.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    this.autoInitialize = true,
    this.cameraTextureOverride,
    this.onExitAppOverride,
  });

  final GameViewModel viewModel;

  /// Dapat dimatikan saat widget test untuk mengontrol inisialisasi secara deterministik.
  final bool autoInitialize;

  /// Pengganti widget GPU [Texture] khusus lingkungan uji headless.
  final Widget? cameraTextureOverride;

  /// Pengganti aksi penutupan aplikasi (`SystemNavigator.pop`) untuk pengujian widget.
  final Future<void> Function()? onExitAppOverride;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final WinkWheelieFlameGame _flameGame;
  final FocusNode _keyboardFocusNode = FocusNode();
  bool _isExitDialogOpen = false;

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

  /// Menangani tombol/gestur Back sistem atau tombol Escape:
  /// - Saat permainan sedang berjalan (`playing`): hanya menjeda permainan.
  /// - Saat permainan dijeda (`paused`): tetap di menu jeda tanpa memicu keluar.
  /// - Di luar permainan aktif (`ready` / lobi atau `gameOver`): tampilkan konfirmasi keluar.
  Future<void> _handleBackRequest() async {
    final GameStatus status = widget.viewModel.status;
    if (status == GameStatus.playing) {
      widget.viewModel.pauseGame();
      return;
    }
    if (status == GameStatus.paused) {
      return;
    }
    await _handleExitRequest();
  }

  /// Menampilkan halaman konfirmasi sebelum menutup aplikasi dan membersihkan
  /// sesi kamera/audio secara aman bila pengguna menyetujui keluar.
  Future<void> _handleExitRequest() async {
    if (_isExitDialogOpen || !mounted) {
      return;
    }
    _isExitDialogOpen = true;
    try {
      final bool shouldExit = await showExitConfirmationDialog(context);
      if (!shouldExit || !mounted) {
        return;
      }
      await widget.viewModel.prepareAppExit();
      if (widget.onExitAppOverride != null) {
        await widget.onExitAppOverride!();
      } else {
        await SystemNavigator.pop(animated: true);
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          unawaited(_handleBackRequest());
        }
      },
      child: KeyboardListener(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: (KeyEvent event) {
          if (event is! KeyDownEvent) {
            return;
          }
          if (event.logicalKey == LogicalKeyboardKey.space) {
            widget.viewModel.triggerManualJump();
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            unawaited(_handleBackRequest());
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

                // Lapisan 3: HUD responsif saat bermain/jeda (bersih tanpa label Suasana maupun indikator AR)
                if (vm.status == GameStatus.playing ||
                    vm.status == GameStatus.paused)
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: GameHudOverlay(
                          score: vm.score,
                          highScore: vm.highScore,
                          speedMultiplier: vm.speedMultiplier,
                          isAudioMuted: vm.isAudioMuted,
                          onToggleMute: () {
                            unawaited(vm.toggleAudioMuted());
                          },
                          onPausePressed: vm.pauseGame,
                        ),
                      ),
                    ),
                  ),

                // Lapisan 4: Lobi full-screen & Overlay Menu sesuai status permainan
                if (vm.status == GameStatus.ready)
                  StartMenuOverlay(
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
      ),
    );
  }
}
