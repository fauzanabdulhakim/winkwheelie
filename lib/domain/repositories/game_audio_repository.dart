/// Jenis efek suara (SFX) permainan di balik audio seam.
enum SoundEffect {
  jump,
  land,
  score,
  gameOver,
  newRecord,
  button,
  dash,
  shieldOn,
  shieldBreak,
  smash,
  collectible,
  combo,
  stageUp,
}

/// Kontrak port audio backend (BGM dan SFX) di balik audio seam.
abstract interface class GameAudioRepository {
  bool get isMuted;

  Future<void> setMuted(bool muted);
  Future<void> startBgm();
  Future<void> pauseBgm();
  Future<void> resumeBgm();
  Future<void> stopBgm();
  Future<void> playSfx(SoundEffect effect);
  Future<void> dispose();
}
