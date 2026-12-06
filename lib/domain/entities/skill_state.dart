/// Daftar Skill aktif yang dimiliki Runner dalam sebuah Run.
enum SkillType {
  doubleJump('Double Jump'),
  wheelieDash('Wheelie Dash'),
  energyShield('Energy Shield');

  const SkillType(this.displayName);
  final String displayName;
}

/// Perintah aksi pemain yang dikirim ke modul RunSimulation.
enum PlayerAction {
  jump,
  doubleJump,
  wheelieDash,
  energyShield,
}

/// Potret immutable status durasi aktif & cooldown seluruh Skill milik Runner.
class SkillLoadoutState {
  const SkillLoadoutState({
    required this.doubleJumpAvailable,
    required this.dashActiveRemaining,
    required this.dashDurationTotal,
    required this.dashCooldownRemaining,
    required this.dashCooldownTotal,
    required this.shieldActive,
    required this.shieldCooldownRemaining,
    required this.shieldCooldownTotal,
    required this.invulnerableRemaining,
  });

  factory SkillLoadoutState.initial({
    double dashDurationTotal = 1.25,
    double dashCooldownTotal = 6.5,
    double shieldCooldownTotal = 10.0,
  }) {
    return SkillLoadoutState(
      doubleJumpAvailable: true,
      dashActiveRemaining: 0.0,
      dashDurationTotal: dashDurationTotal,
      dashCooldownRemaining: 0.0,
      dashCooldownTotal: dashCooldownTotal,
      shieldActive: false,
      shieldCooldownRemaining: 0.0,
      shieldCooldownTotal: shieldCooldownTotal,
      invulnerableRemaining: 0.0,
    );
  }

  /// Apakah Double Jump masih tersedia untuk lompatan saat ini (1x per lompatan).
  final bool doubleJumpAvailable;

  /// Sisa durasi Wheelie Dash sedang aktif (detik).
  final double dashActiveRemaining;
  final double dashDurationTotal;

  /// Sisa waktu cooldown Wheelie Dash (detik).
  final double dashCooldownRemaining;
  final double dashCooldownTotal;

  /// Apakah Energy Shield sedang menyala melindungi Runner dari 1 tabrakan.
  final bool shieldActive;

  /// Sisa waktu cooldown Energy Shield (detik).
  final double shieldCooldownRemaining;
  final double shieldCooldownTotal;

  /// Sisa durasi kebal singkat (invulnerability frames) setelah Shield pecah.
  final double invulnerableRemaining;

  bool get isDashing => dashActiveRemaining > 0.0;
  bool get isInvulnerable => invulnerableRemaining > 0.0;
  bool get isDashReady => !isDashing && dashCooldownRemaining <= 0.0;
  bool get isShieldReady => !shieldActive && shieldCooldownRemaining <= 0.0;

  /// Progres kesiapan Wheelie Dash (`0.0` baru dipakai hingga `1.0` siap pakai).
  double get dashReadyProgress => dashCooldownTotal <= 0.0
      ? 1.0
      : (1.0 - (dashCooldownRemaining / dashCooldownTotal)).clamp(0.0, 1.0);

  /// Progres kesiapan Energy Shield (`0.0` baru dipakai hingga `1.0` siap pakai).
  double get shieldReadyProgress => shieldCooldownTotal <= 0.0
      ? 1.0
      : (1.0 - (shieldCooldownRemaining / shieldCooldownTotal)).clamp(0.0, 1.0);

  SkillLoadoutState copyWith({
    bool? doubleJumpAvailable,
    double? dashActiveRemaining,
    double? dashCooldownRemaining,
    bool? shieldActive,
    double? shieldCooldownRemaining,
    double? invulnerableRemaining,
  }) {
    return SkillLoadoutState(
      doubleJumpAvailable: doubleJumpAvailable ?? this.doubleJumpAvailable,
      dashActiveRemaining: dashActiveRemaining ?? this.dashActiveRemaining,
      dashDurationTotal: dashDurationTotal,
      dashCooldownRemaining:
          dashCooldownRemaining ?? this.dashCooldownRemaining,
      dashCooldownTotal: dashCooldownTotal,
      shieldActive: shieldActive ?? this.shieldActive,
      shieldCooldownRemaining:
          shieldCooldownRemaining ?? this.shieldCooldownRemaining,
      shieldCooldownTotal: shieldCooldownTotal,
      invulnerableRemaining:
          invulnerableRemaining ?? this.invulnerableRemaining,
    );
  }
}
