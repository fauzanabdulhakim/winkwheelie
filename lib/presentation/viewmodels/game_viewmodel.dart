import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/environment_state.dart';
import '../../domain/entities/game_status.dart';
import '../../domain/entities/player_profile.dart';
import '../../domain/entities/run_events.dart';
import '../../domain/entities/skill_state.dart';
import '../../domain/entities/stage_definition.dart';
import '../../domain/entities/world_snapshot.dart';
import '../../domain/repositories/game_audio_repository.dart';
import '../../domain/repositories/player_progress_store.dart';
import '../../domain/services/game_audio_coordinator.dart';
import '../../domain/services/run_simulation.dart';

/// Orkestrator Run (pola MVVM) yang menyatukan [RunSimulation],
/// [GameAudioCoordinator], dan [PlayerProgressStore] untuk mode ketuk layar.
class GameViewModel extends ChangeNotifier {
  GameViewModel({
    required this._simulation,
    required this._progressStore,
    required GameAudioRepository audioRepository,
    GameAudioCoordinator? audioCoordinator,
  })  : _audio =
            audioCoordinator ?? GameAudioCoordinator(backend: audioRepository),
        skillsNotifier = ValueNotifier<SkillLoadoutState>(_simulation.skills);

  final RunSimulation _simulation;
  final PlayerProgressStore _progressStore;
  final GameAudioCoordinator _audio;

  /// Notifier khusus status & cooldown Skill agar bilah HUD Skill selalu responsif
  /// tanpa memaksa rebuild seluruh [GameScreen].
  final ValueNotifier<SkillLoadoutState> skillsNotifier;

  PlayerProfile _profile = const PlayerProfile();
  bool _isNewHighScore = false;
  int? _newlyUnlockedStage;
  List<MissionProgress> _newlyCompletedMissions = const <MissionProgress>[];
  bool _runCommitted = false;
  bool _disposed = false;
  double _lastNotifiedDashCd = -1.0;
  double _lastNotifiedShieldCd = -1.0;

  WorldSnapshot get worldSnapshot => _simulation.snapshot;
  GameStatus get status => _simulation.status;
  int get score => _simulation.score;
  int get comboCount => _simulation.comboCount;
  int get comboMultiplier => _simulation.comboMultiplier;
  StageDefinition get stage => _simulation.stage;
  SkillLoadoutState get skills => _simulation.skills;

  PlayerProfile get profile => _profile;
  int get highScore => _profile.highScore;
  int get highestUnlockedStage => _profile.highestUnlockedStage;
  int get selectedStartingStage => _profile.selectedStartingStage;
  List<MissionProgress> get missions => _profile.missions;
  bool get isNewHighScore => _isNewHighScore;
  int? get newlyUnlockedStage => _newlyUnlockedStage;
  List<MissionProgress> get newlyCompletedMissions => _newlyCompletedMissions;

  double get speedMultiplier => _simulation.speedMultiplier;
  EnvironmentState get environment => _simulation.environment;
  bool get isAudioMuted => _profile.audioMuted;

  /// Memuat Player Profile (rekor, Stage terbuka, Mission, status audio) lalu menyelaraskan pratinjau Stage.
  Future<void> initialize() async {
    _profile = await _progressStore.loadProfile();
    await _audio.setMuted(
      _profile.audioMuted,
      resumeBgmIfUnmuted: false,
      playFeedback: false,
    );
    if (_simulation.status == GameStatus.ready) {
      _simulation.resetToReady(startingStage: _profile.selectedStartingStage);
      _audio.onLobbyReady();
    }
    _safeNotify();
  }

  /// Memilih Stage awal untuk Run berikutnya (hanya untuk Stage yang sudah terbuka).
  Future<void> selectStartingStage(int stageNumber) async {
    if (stageNumber < 1 || stageNumber > _profile.highestUnlockedStage) {
      return;
    }
    _audio.playUiButton();
    _profile = await _progressStore.updateSettings(
      selectedStartingStage: stageNumber,
    );
    if (_simulation.status == GameStatus.ready) {
      _simulation.resetToReady(startingStage: _profile.selectedStartingStage);
      _audio.onLobbyReady();
    }
    _safeNotify();
  }

  /// Mengubah status bisu (mute/unmute) untuk BGM & SFX dan menyimpannya ke Player Profile.
  Future<void> toggleAudioMuted() async {
    final bool nextMuted = !_profile.audioMuted;
    await _audio.setMuted(
      nextMuted,
      resumeBgmIfUnmuted: _simulation.status == GameStatus.ready ||
          _simulation.status == GameStatus.playing,
    );
    _profile = await _progressStore.updateSettings(audioMuted: nextMuted);
    _safeNotify();
  }

  /// Memutar SFX tombol saat interaksi menu di Lobi/Pilih Stage/Misi.
  void playUiButtonSfx() {
    _audio.playUiButton();
  }

  /// Memulai Run dari menu/pilih Stage dengan Stage yang dipilih pemain.
  void startGame({int? startingStage}) {
    final int resolvedStage =
        (startingStage ?? _profile.selectedStartingStage)
            .clamp(1, _profile.highestUnlockedStage);
    if (resolvedStage != _profile.selectedStartingStage) {
      _profile = _profile.copyWith(selectedStartingStage: resolvedStage);
      unawaited(
        _progressStore.updateSettings(selectedStartingStage: resolvedStage),
      );
    }
    _resetRunBadges();
    _simulation.start(startingStage: resolvedStage);
    _syncSkillNotifier(force: true);
    _audio.onRunStarted();
    _safeNotify();
  }

  void pauseGame() {
    if (_simulation.status == GameStatus.playing) {
      _simulation.pause();
      _audio.onRunPaused();
      _safeNotify();
    }
  }

  void resumeGame() {
    if (_simulation.status == GameStatus.paused) {
      _simulation.resume();
      _audio.onRunResumed();
      _safeNotify();
    }
  }

  /// Mengulang Run dalam 1 ketukan pada Stage pilihan pemain.
  void restartGame({int? startingStage}) {
    final int resolvedStage =
        (startingStage ?? _profile.selectedStartingStage)
            .clamp(1, _profile.highestUnlockedStage);
    _resetRunBadges();
    _simulation.restart(startingStage: resolvedStage);
    _syncSkillNotifier(force: true);
    _audio.onRunStarted();
    _safeNotify();
  }

  /// Kembali ke Lobi dan menghentikan BGM.
  void returnToMenu() {
    _resetRunBadges();
    _simulation.resetToReady(startingStage: _profile.selectedStartingStage);
    _syncSkillNotifier(force: true);
    _audio.onReturnedToMenu();
    _safeNotify();
  }

  /// Memicu lompatan / Double Jump dari input ketuk layar atau keyboard Spasi.
  void triggerTapJump() {
    if (_simulation.status != GameStatus.playing) {
      return;
    }
    final PlayerAction action = _simulation.runner.isGrounded
        ? PlayerAction.jump
        : PlayerAction.doubleJump;
    _dispatchAction(action);
  }

  /// Mengirim aksi Skill (Wheelie Dash, Energy Shield, Double Jump) dari tombol HUD / keyboard.
  void triggerSkill(PlayerAction action) {
    _dispatchAction(action);
  }

  Future<void> handleAppPaused() async {
    pauseGame();
    await _audio.pauseBgm();
  }

  Future<void> handleAppResumed() async {
    if (_simulation.status == GameStatus.ready && !_profile.audioMuted) {
      await _audio.resumeBgm();
    }
  }

  Future<void> prepareAppExit() async {
    pauseGame();
    await _audio.stopBgm();
  }

  /// Dipanggil setiap frame oleh Flame untuk memajukan simulasi, audio, & progresi.
  SimulationStepResult tick(double dt) {
    final GameStatus previousStatus = _simulation.status;
    final int previousScore = _simulation.score;
    final int previousCombo = _simulation.comboCount;
    final int previousStage = _simulation.stage.number;

    final SimulationStepResult step = _simulation.step(dt);
    final WorldSnapshot snap = step.snapshot;

    if (snap.score > _profile.highScore) {
      _isNewHighScore = true;
      _profile = _profile.copyWith(highScore: snap.score);
    }
    if (snap.stage.number > _profile.highestUnlockedStage) {
      _newlyUnlockedStage = snap.stage.number;
      _profile = _profile.copyWith(highestUnlockedStage: snap.stage.number);
    }

    _audio.handleEvents(step.events, isNewHighScore: _isNewHighScore);
    _syncSkillNotifier();

    for (final RunEvent event in step.events) {
      if (event is RunnerCrashedEvent && !_runCommitted) {
        _runCommitted = true;
        unawaited(_commitRunProgress(event.summary));
      }
    }

    final bool hudChanged = snap.score != previousScore ||
        snap.comboCount != previousCombo ||
        snap.stage.number != previousStage ||
        snap.status != previousStatus;

    if (hudChanged) {
      _safeNotify();
    }

    return step;
  }

  Future<void> _commitRunProgress(RunSummary summary) async {
    final ProgressCommitResult result = await _progressStore.commitRun(summary);
    if (_disposed) {
      return;
    }
    _profile = result.profile;
    _isNewHighScore = _isNewHighScore || result.isNewHighScore;
    _newlyUnlockedStage ??= result.newlyUnlockedStage;
    _newlyCompletedMissions = result.newlyCompletedMissions;
    _safeNotify();
  }

  void _resetRunBadges() {
    _isNewHighScore = false;
    _newlyUnlockedStage = null;
    _newlyCompletedMissions = const <MissionProgress>[];
    _runCommitted = false;
  }

  void _dispatchAction(PlayerAction action) {
    final List<RunEvent> events = _simulation.dispatch(action);
    if (events.isEmpty) {
      return;
    }
    _audio.handleEvents(events, isNewHighScore: _isNewHighScore);
    _syncSkillNotifier(force: true);
  }

  void _syncSkillNotifier({bool force = false}) {
    final SkillLoadoutState current = _simulation.skills;
    final double quantizedDash =
        (current.dashCooldownRemaining * 10).roundToDouble();
    final double quantizedShield =
        (current.shieldCooldownRemaining * 10).roundToDouble();

    final bool stateFlipped =
        skillsNotifier.value.isDashing != current.isDashing ||
            skillsNotifier.value.shieldActive != current.shieldActive ||
            skillsNotifier.value.doubleJumpAvailable !=
                current.doubleJumpAvailable ||
            skillsNotifier.value.isInvulnerable != current.isInvulnerable;

    if (force ||
        stateFlipped ||
        quantizedDash != _lastNotifiedDashCd ||
        quantizedShield != _lastNotifiedShieldCd) {
      _lastNotifiedDashCd = quantizedDash;
      _lastNotifiedShieldCd = quantizedShield;
      skillsNotifier.value = current;
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    skillsNotifier.dispose();
    unawaited(_audio.dispose());
    super.dispose();
  }
}
