import 'package:audioplayers/audioplayers.dart';

import '../../core/constants/asset_paths.dart';
import '../../domain/repositories/game_audio_repository.dart';

/// Implementasi pemutar BGM & SFX stabil untuk Android/iOS menggunakan `audioplayers`.
///
/// Kunci kestabilan audio di Android:
/// 1. BGM memakai [AndroidAudioFocus.gain] + [ReleaseMode.loop], sedangkan seluruh SFX
///    memakai [AndroidAudioFocus.none] agar SFX tidak pernah memutus/mematikan BGM.
/// 2. Setiap kategori SFX memiliki player khusus (2 player bergantian untuk `sfx_score`)
///    dengan [PlayerMode.mediaPlayer] agar suara `+1` selalu utuh dan tidak terpotong
///    oleh `sfx_jump`/`sfx_land` maupun keterlambatan pemuatan SoundPool.
class AssetAudioRepository implements GameAudioRepository {
  AssetAudioRepository({
    AudioPlayer? bgmPlayer,
  })  : _bgmPlayer = bgmPlayer ?? AudioPlayer(playerId: 'wink_wheelie_bgm'),
        _jumpPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_jump'),
        _landPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_land'),
        _scorePlayers = <AudioPlayer>[
          AudioPlayer(playerId: 'wink_wheelie_sfx_score_0'),
          AudioPlayer(playerId: 'wink_wheelie_sfx_score_1'),
        ],
        _gameOverPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_gameover'),
        _newRecordPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_record'),
        _buttonPlayer = AudioPlayer(playerId: 'wink_wheelie_sfx_button');

  static const double _bgmVolume = 0.48;

  final AudioPlayer _bgmPlayer;
  final AudioPlayer _jumpPlayer;
  final AudioPlayer _landPlayer;
  final List<AudioPlayer> _scorePlayers;
  final AudioPlayer _gameOverPlayer;
  final AudioPlayer _newRecordPlayer;
  final AudioPlayer _buttonPlayer;

  bool _isMuted = false;
  bool _bgmActive = false;
  Future<void>? _configureFuture;
  int _scoreCursor = 0;

  List<AudioPlayer> get _allSfxPlayers => <AudioPlayer>[
        _jumpPlayer,
        _landPlayer,
        ..._scorePlayers,
        _gameOverPlayer,
        _newRecordPlayer,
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

    // Penting: AndroidAudioFocus.none agar SFX tidak mencuri fokus audio dari BGM/SFX lain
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
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(_bgmVolume);
      await _bgmPlayer.play(
        AssetSource(AssetPaths.bgmArcade),
        volume: _bgmVolume,
      );
    } catch (_) {
      // Abaikan jika audio backend tidak tersedia
    }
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
  Future<void> playJumpSfx() =>
      _playOnPlayer(_jumpPlayer, AssetPaths.sfxJump, volume: 0.78);

  @override
  Future<void> playLandSfx() =>
      _playOnPlayer(_landPlayer, AssetPaths.sfxLand, volume: 0.56);

  @override
  Future<void> playScoreSfx() {
    final AudioPlayer player = _scorePlayers[_scoreCursor % _scorePlayers.length];
    _scoreCursor = (_scoreCursor + 1) % _scorePlayers.length;
    return _playOnPlayer(player, AssetPaths.sfxScore, volume: 0.92);
  }

  @override
  Future<void> playGameOverSfx() =>
      _playOnPlayer(_gameOverPlayer, AssetPaths.sfxGameOver, volume: 0.85);

  @override
  Future<void> playNewRecordSfx() =>
      _playOnPlayer(_newRecordPlayer, AssetPaths.sfxNewRecord, volume: 0.90);

  @override
  Future<void> playButtonSfx() =>
      _playOnPlayer(_buttonPlayer, AssetPaths.sfxButton, volume: 0.60);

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
    } catch (_) {
      // Abaikan error audio agar gameplay tetap lancar
    }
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
