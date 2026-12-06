import 'dart:async';

import '../entities/run_events.dart';
import '../entities/skill_state.dart';
import '../repositories/game_audio_repository.dart';

/// Deep module koordinator audio permainan (in-process di atas audio seam).
///
/// Memusatkan seluruh aturan pemetaan [RunEvent] & siklus Run ke efek suara/BGM.
class GameAudioCoordinator {
  GameAudioCoordinator({required this._backend});

  final GameAudioRepository _backend;

  bool get isMuted => _backend.isMuted;

  Future<void> setMuted(
    bool muted, {
    required bool resumeBgmIfUnmuted,
    bool playFeedback = true,
  }) async {
    await _backend.setMuted(muted);
    if (!muted) {
      if (playFeedback) {
        unawaited(_backend.playSfx(SoundEffect.button));
      }
      if (resumeBgmIfUnmuted) {
        unawaited(_backend.startBgm());
      }
    }
  }

  void playUiButton() {
    unawaited(_backend.playSfx(SoundEffect.button));
  }

  /// Menyalakan BGM latar saat Lobi/Menu Utama siap (mengikuti status mute).
  void onLobbyReady() {
    unawaited(_backend.startBgm());
  }

  void onRunStarted() {
    unawaited(_backend.playSfx(SoundEffect.button));
    unawaited(_backend.startBgm());
  }

  void onRunPaused() {
    unawaited(_backend.pauseBgm());
  }

  void onRunResumed() {
    unawaited(_backend.playSfx(SoundEffect.button));
    unawaited(_backend.resumeBgm());
  }

  void onReturnedToMenu() {
    unawaited(_backend.playSfx(SoundEffect.button));
    unawaited(_backend.startBgm());
  }

  Future<void> pauseBgm() => _backend.pauseBgm();

  Future<void> resumeBgm() => _backend.resumeBgm();

  Future<void> stopBgm() => _backend.stopBgm();

  /// Menerjemahkan daftar [RunEvent] dari [RunSimulation] menjadi urutan efek suara & BGM.
  void handleEvents(
    List<RunEvent> events, {
    required bool isNewHighScore,
  }) {
    if (events.isEmpty) {
      return;
    }

    for (final RunEvent event in events) {
      switch (event) {
        case RunnerJumpedEvent():
          unawaited(_backend.playSfx(SoundEffect.jump));
        case RunnerLandedEvent():
          unawaited(_backend.playSfx(SoundEffect.land));
        case SkillActivatedEvent(skill: final SkillType skill):
          switch (skill) {
            case SkillType.doubleJump:
              break;
            case SkillType.wheelieDash:
              unawaited(_backend.playSfx(SoundEffect.dash));
            case SkillType.energyShield:
              unawaited(_backend.playSfx(SoundEffect.shieldOn));
          }
        case ObstacleSmashedEvent():
          unawaited(_backend.playSfx(SoundEffect.smash));
        case CollectiblePickedEvent():
          unawaited(_backend.playSfx(SoundEffect.collectible));
        case ShieldAbsorbedHitEvent():
          unawaited(_backend.playSfx(SoundEffect.shieldBreak));
        case NearMissEvent():
          unawaited(_backend.playSfx(SoundEffect.combo));
        case ObstacleClearedEvent():
          unawaited(_backend.playSfx(SoundEffect.score));
        case StageAdvancedEvent():
          unawaited(_backend.playSfx(SoundEffect.stageUp));
        case RunnerCrashedEvent():
          unawaited(_backend.stopBgm());
          unawaited(
            _backend.playSfx(
              isNewHighScore ? SoundEffect.newRecord : SoundEffect.gameOver,
            ),
          );
      }
    }
  }

  Future<void> dispose() => _backend.dispose();
}
