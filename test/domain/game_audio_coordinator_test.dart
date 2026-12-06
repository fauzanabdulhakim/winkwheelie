import 'package:flutter_test/flutter_test.dart';
import 'package:wink_wheelie/domain/entities/player_profile.dart';
import 'package:wink_wheelie/domain/entities/run_events.dart';
import 'package:wink_wheelie/domain/entities/skill_state.dart';
import 'package:wink_wheelie/domain/repositories/game_audio_repository.dart';
import 'package:wink_wheelie/domain/services/game_audio_coordinator.dart';

class _RecordingAudioAdapter implements GameAudioRepository {
  bool _muted = false;
  int bgmStarts = 0;
  int bgmPauses = 0;
  int bgmResumes = 0;
  int bgmStops = 0;
  final List<SoundEffect> playedEffects = <SoundEffect>[];

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async => _muted = muted;

  @override
  Future<void> startBgm() async => bgmStarts++;

  @override
  Future<void> pauseBgm() async => bgmPauses++;

  @override
  Future<void> resumeBgm() async => bgmResumes++;

  @override
  Future<void> stopBgm() async => bgmStops++;

  @override
  Future<void> playSfx(SoundEffect effect) async => playedEffects.add(effect);

  @override
  Future<void> dispose() async {}
}

void main() {
  group('GameAudioCoordinator (Pemetaan Event Domain -> SFX & BGM)', () {
    test('memetakan seluruh event gameplay & skill ke SoundEffect yang tepat', () {
      final _RecordingAudioAdapter adapter = _RecordingAudioAdapter();
      final GameAudioCoordinator coordinator =
          GameAudioCoordinator(backend: adapter);

      coordinator.handleEvents(
        const <RunEvent>[
          RunnerJumpedEvent(),
          SkillActivatedEvent(skill: SkillType.wheelieDash),
          ObstacleSmashedEvent(bonusPoints: 3, x: 100, y: 400, comboCount: 1),
          CollectiblePickedEvent(
            bonusPoints: 2,
            cooldownReducedSeconds: 2.5,
            x: 200,
            y: 350,
          ),
          SkillActivatedEvent(skill: SkillType.energyShield),
          ShieldAbsorbedHitEvent(x: 150, y: 450),
          ObstacleClearedEvent(
            points: 1,
            x: 165,
            y: 380,
            comboCount: 2,
            comboMultiplier: 1,
          ),
          NearMissEvent(
            bonusPoints: 1,
            cooldownReducedSeconds: 0.8,
            x: 165,
            y: 360,
            comboCount: 2,
          ),
          StageAdvancedEvent(stageNumber: 2, stageName: 'Siang Padat'),
          RunnerLandedEvent(),
        ],
        isNewHighScore: false,
      );

      expect(
        adapter.playedEffects,
        equals(<SoundEffect>[
          SoundEffect.jump,
          SoundEffect.dash,
          SoundEffect.smash,
          SoundEffect.collectible,
          SoundEffect.shieldOn,
          SoundEffect.shieldBreak,
          SoundEffect.score,
          SoundEffect.combo,
          SoundEffect.stageUp,
          SoundEffect.land,
        ]),
      );
    });

    test('membedakan gameOver vs newRecord saat RunnerCrashedEvent terjadi', () {
      final _RecordingAudioAdapter adapter = _RecordingAudioAdapter();
      final GameAudioCoordinator coordinator =
          GameAudioCoordinator(backend: adapter);

      const RunnerCrashedEvent crash = RunnerCrashedEvent(
        summary: RunSummary(
          score: 10,
          highestStageReached: 2,
          cratesSmashed: 1,
          nearMissCount: 2,
          collectiblesPicked: 1,
        ),
      );

      coordinator.handleEvents(<RunEvent>[crash], isNewHighScore: false);
      coordinator.handleEvents(<RunEvent>[crash], isNewHighScore: true);

      expect(adapter.bgmStops, 2);
      expect(
        adapter.playedEffects,
        equals(<SoundEffect>[SoundEffect.gameOver, SoundEffect.newRecord]),
      );
    });

    test('setMuted dengan playFeedback=false tidak memutar SFX tombol saat cold start',
        () async {
      final _RecordingAudioAdapter adapter = _RecordingAudioAdapter();
      final GameAudioCoordinator coordinator =
          GameAudioCoordinator(backend: adapter);

      await coordinator.setMuted(
        false,
        resumeBgmIfUnmuted: false,
        playFeedback: false,
      );
      expect(adapter.playedEffects, isEmpty);
    });
  });
}
