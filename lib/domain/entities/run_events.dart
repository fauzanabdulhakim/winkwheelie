import 'player_profile.dart';
import 'skill_state.dart';

/// Kejadian domain yang dipancarkan oleh RunSimulation untuk dikonsumsi audio, VFX, HUD, & progresi.
sealed class RunEvent {
  const RunEvent();
}

/// Runner melompat (dari tanah, Double Jump di udara, atau dilontarkan Ramp).
class RunnerJumpedEvent extends RunEvent {
  const RunnerJumpedEvent({
    this.isDoubleJump = false,
    this.fromRamp = false,
  });

  final bool isDoubleJump;
  final bool fromRamp;
}

/// Runner kembali menyentuh permukaan lintasan.
class RunnerLandedEvent extends RunEvent {
  const RunnerLandedEvent();
}

/// Sebuah Skill berhasil diaktifkan oleh pemain.
class SkillActivatedEvent extends RunEvent {
  const SkillActivatedEvent({required this.skill});

  final SkillType skill;
}

/// Runner berhasil melewati sebuah Obstacle dan memperoleh skor.
class ObstacleClearedEvent extends RunEvent {
  const ObstacleClearedEvent({
    required this.points,
    required this.x,
    required this.y,
    required this.comboCount,
    required this.comboMultiplier,
  });

  final int points;
  final double x;
  final double y;
  final int comboCount;
  final int comboMultiplier;
}

/// Runner melintas sangat tipis melewati sebuah Obstacle (Near-Miss).
class NearMissEvent extends RunEvent {
  const NearMissEvent({
    required this.bonusPoints,
    required this.cooldownReducedSeconds,
    required this.x,
    required this.y,
    required this.comboCount,
  });

  final int bonusPoints;
  final double cooldownReducedSeconds;
  final double x;
  final double y;
  final int comboCount;
}

/// Peti Rapuh hancur oleh Wheelie Dash.
class ObstacleSmashedEvent extends RunEvent {
  const ObstacleSmashedEvent({
    required this.bonusPoints,
    required this.x,
    required this.y,
    required this.comboCount,
  });

  final int bonusPoints;
  final double x;
  final double y;
  final int comboCount;
}

/// Runner mengambil Collectible (Baterai Energi).
class CollectiblePickedEvent extends RunEvent {
  const CollectiblePickedEvent({
    required this.bonusPoints,
    required this.cooldownReducedSeconds,
    required this.x,
    required this.y,
  });

  final int bonusPoints;
  final double cooldownReducedSeconds;
  final double x;
  final double y;
}

/// Energy Shield menahan 1 tabrakan dan memberikan jeda invulnerability.
class ShieldAbsorbedHitEvent extends RunEvent {
  const ShieldAbsorbedHitEvent({
    required this.x,
    required this.y,
  });

  final double x;
  final double y;
}

/// Run naik ke Stage berikutnya.
class StageAdvancedEvent extends RunEvent {
  const StageAdvancedEvent({
    required this.stageNumber,
    required this.stageName,
  });

  final int stageNumber;
  final String stageName;
}

/// Tabrakan fatal mengakhiri Run sambil membawa [RunSummary] lengkap.
class RunnerCrashedEvent extends RunEvent {
  const RunnerCrashedEvent({required this.summary});

  final RunSummary summary;
}
