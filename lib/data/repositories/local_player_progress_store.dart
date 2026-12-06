import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/player_profile.dart';
import '../../domain/entities/stage_definition.dart';
import '../../domain/repositories/player_progress_store.dart';

/// Implementasi deep module [PlayerProgressStore] berbasis SharedPreferences
/// (kategori dependensi: `local-substitutable`).
///
/// Mendukung migrasi otomatis dari key legacy v1 ke profil JSON v2 sehingga
/// rekor & pengaturan audio pemain lama tetap utuh.
class LocalPlayerProgressStore implements PlayerProgressStore {
  static const String _profileV2Key = 'wink_wheelie_profile_v2';
  static const String _legacyHighScoreKey = 'wink_wheelie_high_score';
  static const String _legacyAudioMutedKey = 'wink_wheelie_audio_muted';

  @override
  Future<PlayerProfile> loadProfile() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? encoded = prefs.getString(_profileV2Key);
    if (encoded != null && encoded.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(encoded);
        if (decoded is Map<String, dynamic>) {
          return _fromJson(decoded);
        }
      } catch (_) {
        // Fallback ke pembacaan legacy jika JSON korup
      }
    }

    return PlayerProfile(
      highScore: prefs.getInt(_legacyHighScoreKey) ?? 0,
      audioMuted: prefs.getBool(_legacyAudioMutedKey) ?? false,
    );
  }

  @override
  Future<PlayerProfile> updateSettings({
    bool? audioMuted,
    int? selectedStartingStage,
  }) async {
    final PlayerProfile current = await loadProfile();
    final PlayerProfile updated = current.copyWith(
      audioMuted: audioMuted,
      selectedStartingStage: selectedStartingStage,
    );
    await _persist(updated);
    return updated;
  }

  @override
  Future<ProgressCommitResult> commitRun(RunSummary summary) async {
    final PlayerProfile current = await loadProfile();
    final ProgressCommitResult result = current.applyRunSummary(summary);
    await _persist(result.profile);
    return result;
  }

  Future<void> _persist(PlayerProfile profile) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileV2Key, jsonEncode(_toJson(profile)));
    await prefs.setInt(_legacyHighScoreKey, profile.highScore);
  }

  Map<String, Object?> _toJson(PlayerProfile p) => <String, Object?>{
        'highScore': p.highScore,
        'highestUnlockedStage': p.highestUnlockedStage,
        'selectedStartingStage': p.selectedStartingStage,
        'totalCratesSmashed': p.totalCratesSmashed,
        'totalNearMisses': p.totalNearMisses,
        'totalCollectiblesPicked': p.totalCollectiblesPicked,
        'audioMuted': p.audioMuted,
      };

  PlayerProfile _fromJson(Map<String, dynamic> map) {
    final int unlocked = StageCatalog.clampStageNumber(
      _asInt(map['highestUnlockedStage'], fallback: 1),
    );
    return PlayerProfile(
      highScore: _asInt(map['highScore'], fallback: 0),
      highestUnlockedStage: unlocked,
      selectedStartingStage:
          _asInt(map['selectedStartingStage'], fallback: 1).clamp(1, unlocked),
      totalCratesSmashed: _asInt(map['totalCratesSmashed'], fallback: 0),
      totalNearMisses: _asInt(map['totalNearMisses'], fallback: 0),
      totalCollectiblesPicked:
          _asInt(map['totalCollectiblesPicked'], fallback: 0),
      audioMuted: map['audioMuted'] == true,
    );
  }

  int _asInt(Object? v, {required int fallback}) =>
      v is num ? v.toInt() : fallback;
}
