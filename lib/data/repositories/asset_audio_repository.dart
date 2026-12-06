import 'package:audioplayers/audioplayers.dart';

import '../../core/constants/asset_paths.dart';
import '../../domain/repositories/game_audio_repository.dart';

/// Adapter produksi pemutar BGM & SFX untuk Android/iOS menggunakan `audioplayers`.
///
/// Menjaga kestabilan audio di Android:
/// 1. BGM memakai [AndroidAudioFocus.gain] + [ReleaseMode.loop], sedangkan seluruh SFX
///    memakai [AndroidAudioFocus.none] agar SFX tidak pernah memutus BGM.
/// 2. Memakai pool player khusus per kategori (plus round-robin untuk event cepat)
///    agar suara tidak saling memotong saat kombo/skill aktif bersamaan.
class AssetAudioRepository implements GameAudioRepository {
  AssetAudioRepository({
    AudioPlayer? bgmPlayer,
  })  : _bgmPlayer = bgmPlayer ?? AudioPlayer(playerId: 'wink_wheelie_bgm'),
        _motionPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_motion'),
        _actionPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_action'),
        _rewardPlayers = <AudioPlayer>[
          AudioPlayer(playerId: 'wink_wheelie_sfx_reward_0'),
          AudioPlayer(playerId: 'wink_wheelie_sfx_reward_1'),
        ],
        _statePlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_state'),
        _buttonPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_button');

  static const double _bgmVolume = 0.48;

  final AudioPlayer _bgmPlayer;
  final AudioPlayer _motionPlayer;
  final AudioPlayer _actionPlayer;
  final List<AudioPlayer> _rewardPlayers;
  final AudioPlayer _statePlayer;
  final AudioPlayer _buttonPlayer;

  bool _isMuted = false;
  bool _bgmActive = false;
  Future<void>? _configureFuture;
  int _rewardCursor = 0;

  List<AudioPlayer> get _allSfxPlayers => <AudioPlayer>[
        _motionPlayer,
        _actionPlayer,
        ..._rewardPlayers,
        _statePlayer,
        _buttonPlayer,
      ];

  @override
  bool get isMuted => _isMuted;

  Future<void> _ensureConfigured() {
    return _configureFuture ??= _configureAllPlayers();
  }

  Future<void> _configureAllPlayers() async {
    final AudioContext bgmContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.gain,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const <AVAudioSessionOptions>{
          AVAudioSessionOptions.mixWithOthers,
        },
      ),
    );

    final AudioContext sfxContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const <AVAudioSessionOptions>{
          AVAudioSessionOptions.mixWithOthers,
        },
      ),
    );

    try {
      await _bgmPlayer.setAudioContext(bgmContext);
      await _bgmPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(_bgmVolume);

      for (final AudioPlayer player in _allSfxPlayers) {
        await player.setAudioContext(sfxContext);
        await player.setPlayerMode(PlayerMode.mediaPlayer);
        await player.setReleaseMode(ReleaseMode.stop);
      }
    } catch (_) {
      // Aman diabaikan pada lingkungan tanpa audio backend
    }
  }

  @override
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    await _ensureConfigured();
    try {
      if (_isMuted) {
        await _bgmPlayer.setVolume(0.0);
        await _bgmPlayer.pause();
      } else {
        await _bgmPlayer.setVolume(_bgmVolume);
        if (_bgmActive) {
          await _bgmPlayer.play(
            AssetSource(AssetPaths.bgmArcade),
            volume: _bgmVolume,
          );
        }
      }
    } catch (_) {
      // Abaikan error platform audio saat mute toggle
    }
  }

  @override
  Future<void> startBgm() async {
    await _ensureConfigured();
    _bgmActive = true;
    if (_isMuted) {
      return;
    }
    try {
      // Jika BGM sudah mengalun dari Lobi, biarkan lanjut mulus tanpa memotong musik
      if (_bgmPlayer.state == PlayerState.playing) {
        return;
      }
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(_bgmVolume);
      await _bgmPlayer.play(
        AssetSource(AssetPaths.bgmArcade),
        volume: _bgmVolume,
      );
    } catch (_) {}
  }

  @override
  Future<void> pauseBgm() async {
    try {
      await _bgmPlayer.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeBgm() async {
    if (_isMuted || !_bgmActive) {
      return;
    }
    try {
      if (_bgmPlayer.state == PlayerState.paused) {
        await _bgmPlayer.resume();
      } else if (_bgmPlayer.state != PlayerState.playing) {
        await startBgm();
      }
    } catch (_) {}
  }

  @override
  Future<void> stopBgm() async {
    _bgmActive = false;
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> playSfx(SoundEffect effect) {
    final (AudioPlayer player, String path, double volume) = switch (effect) {
      SoundEffect.jump => (_motionPlayer, AssetPaths.sfxJump, 0.78),
      SoundEffect.land => (_motionPlayer, AssetPaths.sfxLand, 0.56),
      SoundEffect.dash => (_actionPlayer, AssetPaths.sfxDash, 0.85),
      SoundEffect.shieldOn => (_actionPlayer, AssetPaths.sfxShieldOn, 0.80),
      SoundEffect.shieldBreak =>
        (_actionPlayer, AssetPaths.sfxShieldBreak, 0.90),
      SoundEffect.smash => (_actionPlayer, AssetPaths.sfxSmash, 0.88),
      SoundEffect.score => (_nextRewardPlayer(), AssetPaths.sfxScore, 0.90),
      SoundEffect.collectible =>
        (_nextRewardPlayer(), AssetPaths.sfxCollectible, 0.86),
      SoundEffect.combo => (_nextRewardPlayer(), AssetPaths.sfxCombo, 0.84),
      SoundEffect.stageUp => (_statePlayer, AssetPaths.sfxStageUp, 0.92),
      SoundEffect.gameOver => (_statePlayer, AssetPaths.sfxGameOver, 0.85),
      SoundEffect.newRecord => (_statePlayer, AssetPaths.sfxNewRecord, 0.90),
      SoundEffect.button => (_buttonPlayer, AssetPaths.sfxButton, 0.60),
    };
    return _playOnPlayer(player, path, volume: volume);
  }

  AudioPlayer _nextRewardPlayer() {
    final AudioPlayer player =
        _rewardPlayers[_rewardCursor % _rewardPlayers.length];
    _rewardCursor = (_rewardCursor + 1) % _rewardPlayers.length;
    return player;
  }

  Future<void> _playOnPlayer(
    AudioPlayer player,
    String assetPath, {
    required double volume,
  }) async {
    if (_isMuted) {
      return;
    }
    await _ensureConfigured();
    try {
      if (player.state == PlayerState.playing) {
        await player.stop();
      }
      await player.play(AssetSource(assetPath), volume: volume);
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    try {
      await _bgmPlayer.dispose();
      for (final AudioPlayer player in _allSfxPlayers) {
        await player.dispose();
      }
    } catch (_) {}
  }
}
