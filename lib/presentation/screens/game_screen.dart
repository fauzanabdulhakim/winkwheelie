import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/game_status.dart';
import '../../domain/entities/player_profile.dart';
import '../../domain/entities/skill_state.dart';
import '../game/wink_wheelie_flame_game.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/exit_confirmation_dialog.dart';
import '../widgets/game_hud_overlay.dart';
import '../widgets/game_over_overlay.dart';
import '../widgets/missions_dialog.dart';
import '../widgets/pause_menu_overlay.dart';
import '../widgets/privacy_disclosure_dialogs.dart';
import '../widgets/stage_select_overlay.dart';
import '../widgets/start_menu_overlay.dart';

/// Layar utama Wink Wheelie (mode ketuk layar penuh):
/// - Lapisan 1: Arena Flame 2D Canvas (60–120 FPS) dengan langit 5 fase & cuaca aktif.
/// - Lapisan 2: HUD atas (skor/stage/kombo) & bilah 3 Skill di bawah saat bermain.
/// - Lapisan 3: Lobi, layar Pilih Stage (setelah klik Mulai Bermain), Pause, & Game Over.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    this.autoInitialize = true,
    this.onExitAppOverride,
  });

  final GameViewModel viewModel;

  /// Dapat dimatikan saat widget test untuk mengontrol inisialisasi secara deterministik.
  final bool autoInitialize;

  /// Pengganti aksi penutupan aplikasi (`SystemNavigator.pop`) untuk pengujian widget.
  final Future<void> Function()? onExitAppOverride;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final WinkWheelieFlameGame _flameGame;
  final FocusNode _keyboardFocusNode = FocusNode();
  bool _isExitDialogOpen = false;
  bool _isStageSelectOpen = false;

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
  /// - Saat di layar Pilih Stage: kembali ke Lobi.
  /// - Saat bermain (`playing`): hanya menjeda permainan.
  /// - Saat dijeda (`paused`): tetap di menu jeda.
  /// - Di Lobi (`ready`) atau `gameOver`: tampilkan konfirmasi keluar.
  Future<void> _handleBackRequest() async {
    if (_isStageSelectOpen) {
      widget.viewModel.playUiButtonSfx();
      setState(() => _isStageSelectOpen = false);
      return;
    }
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

  void _openStageSelect() {
    widget.viewModel.playUiButtonSfx();
    setState(() => _isStageSelectOpen = true);
  }

  void _confirmStartSelectedStage() {
    setState(() => _isStageSelectOpen = false);
    widget.viewModel.startGame();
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
          if (event.logicalKey == LogicalKeyboardKey.space ||
              event.logicalKey == LogicalKeyboardKey.arrowUp) {
            widget.viewModel.triggerTapJump();
          } else if (event.logicalKey == LogicalKeyboardKey.keyD ||
              event.logicalKey == LogicalKeyboardKey.shiftLeft) {
            widget.viewModel.triggerSkill(PlayerAction.wheelieDash);
          } else if (event.logicalKey == LogicalKeyboardKey.keyS ||
              event.logicalKey == LogicalKeyboardKey.keyE) {
            widget.viewModel.triggerSkill(PlayerAction.energyShield);
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            unawaited(_handleBackRequest());
          }
        },
        child: Scaffold(
          body: AnimatedBuilder(
            animation: widget.viewModel,
            builder: (BuildContext context, _) {
              final GameViewModel vm = widget.viewModel;
              final int completedMissions = vm.missions
                  .where((MissionProgress m) => m.isCompleted)
                  .length;

              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  // Lapisan 1: Arena permainan 2D Flame Engine (60–120 FPS)
                  GameWidget<WinkWheelieFlameGame>(game: _flameGame),

                  // Lapisan 2: HUD responsif (atas: skor/stage/kombo, bawah: bilah 3 Skill)
                  if (vm.status == GameStatus.playing ||
                      vm.status == GameStatus.paused)
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            GameHudOverlay(
                              score: vm.score,
                              highScore: vm.highScore,
                              speedMultiplier: vm.speedMultiplier,
                              stageNumber: vm.stage.number,
                              comboMultiplier: vm.comboMultiplier,
                              isAudioMuted: vm.isAudioMuted,
                              onToggleMute: () {
                                unawaited(vm.toggleAudioMuted());
                              },
                              onPausePressed: vm.pauseGame,
                            ),
                            if (vm.status == GameStatus.playing)
                              SkillHudBar(
                                skillsListenable: vm.skillsNotifier,
                                onDashPressed: () {
                                  vm.triggerSkill(PlayerAction.wheelieDash);
                                },
                                onShieldPressed: () {
                                  vm.triggerSkill(PlayerAction.energyShield);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),

                  // Lapisan 3: Lobi full-screen atau layar Pilih Stage (setelah klik Mulai Bermain)
                  if (vm.status == GameStatus.ready && !_isStageSelectOpen)
                    StartMenuOverlay(
                      highScore: vm.highScore,
                      isAudioMuted: vm.isAudioMuted,
                      completedMissionsCount: completedMissions,
                      totalMissionsCount: vm.missions.length,
                      onStartPressed: _openStageSelect,
                      onAudioTogglePressed: () {
                        unawaited(vm.toggleAudioMuted());
                      },
                      onMissionsPressed: () {
                        vm.playUiButtonSfx();
                        unawaited(
                          showMissionsDialog(context, missions: vm.missions),
                        );
                      },
                      onOpenPrivacyPolicy: () {
                        vm.playUiButtonSfx();
                        unawaited(showPrivacyPolicyDialog(context));
                      },
                    ),

                  if (vm.status == GameStatus.ready && _isStageSelectOpen)
                    StageSelectOverlay(
                      highestUnlockedStage: vm.highestUnlockedStage,
                      selectedStage: vm.selectedStartingStage,
                      onStageSelected: (int stageNumber) {
                        unawaited(vm.selectStartingStage(stageNumber));
                      },
                      onConfirmStart: _confirmStartSelectedStage,
                      onBackToLobby: () {
                        vm.playUiButtonSfx();
                        setState(() => _isStageSelectOpen = false);
                      },
                    ),

                  if (vm.status == GameStatus.paused)
                    PauseMenuOverlay(
                      isAudioMuted: vm.isAudioMuted,
                      onAudioTogglePressed: () {
                        unawaited(vm.toggleAudioMuted());
                      },
                      onResumePressed: vm.resumeGame,
                      onRestartPressed: vm.restartGame,
                      onMenuPressed: () {
                        setState(() => _isStageSelectOpen = false);
                        vm.returnToMenu();
                      },
                    ),

                  if (vm.status == GameStatus.gameOver)
                    GameOverOverlay(
                      score: vm.score,
                      highScore: vm.highScore,
                      stageReached: vm.stage,
                      cratesSmashed: vm.worldSnapshot.cratesSmashed,
                      nearMissCount: vm.worldSnapshot.nearMissCount,
                      isNewHighScore: vm.isNewHighScore,
                      newlyUnlockedStage: vm.newlyUnlockedStage,
                      newlyCompletedMissions: vm.newlyCompletedMissions,
                      missions: vm.missions,
                      onRestartPressed: vm.restartGame,
                      onMenuPressed: () {
                        setState(() => _isStageSelectOpen = false);
                        vm.returnToMenu();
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
