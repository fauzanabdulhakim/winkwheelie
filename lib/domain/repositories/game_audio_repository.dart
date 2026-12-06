/// Kontrak layanan audio permainan (BGM dan SFX) berbasis Clean Architecture.
abstract interface class GameAudioRepository {
  bool get isMuted;

  Future<void> setMuted(bool muted);
  Future<void> startBgm();
  Future<void> pauseBgm();
  Future<void> resumeBgm();
  Future<void> stopBgm();
  Future<void> playJumpSfx();
  Future<void> playLandSfx();
  Future<void> playScoreSfx();
  Future<void> playGameOverSfx();
  Future<void> playNewRecordSfx();
  Future<void> playButtonSfx();
  Future<void> dispose();
}
