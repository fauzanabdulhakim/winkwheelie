import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wink_wheelie/app/wink_wheelie_app.dart';
import 'package:wink_wheelie/core/constants/game_config.dart';
import 'package:wink_wheelie/domain/entities/game_status.dart';
import 'package:wink_wheelie/domain/entities/obstacle_type.dart';
import 'package:wink_wheelie/domain/entities/player_profile.dart';
import 'package:wink_wheelie/domain/entities/wave_pattern.dart';
import 'package:wink_wheelie/domain/repositories/game_audio_repository.dart';
import 'package:wink_wheelie/domain/repositories/player_progress_store.dart';
import 'package:wink_wheelie/domain/services/run_simulation.dart';
import 'package:wink_wheelie/presentation/viewmodels/game_viewmodel.dart';

class _InMemoryProgressStore implements PlayerProgressStore {
  _InMemoryProgressStore({int highestUnlockedStage = 1})
      : _profile = PlayerProfile(
          highScore: 3,
          highestUnlockedStage: highestUnlockedStage,
        );

  PlayerProfile _profile;

  @override
  Future<PlayerProfile> loadProfile() async => _profile;

  @override
  Future<PlayerProfile> updateSettings({
    bool? audioMuted,
    int? selectedStartingStage,
  }) async {
    _profile = _profile.copyWith(
      audioMuted: audioMuted,
      selectedStartingStage: selectedStartingStage,
    );
    return _profile;
  }

  @override
  Future<ProgressCommitResult> commitRun(RunSummary summary) async {
    final ProgressCommitResult res = _profile.applyRunSummary(summary);
    _profile = res.profile;
    return res;
  }
}

class _NoopAudioRepo implements GameAudioRepository {
  bool _muted = false;
  int stopBgmCalls = 0;

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async => _muted = muted;

  @override
  Future<void> startBgm() async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  Future<void> stopBgm() async => stopBgmCalls++;

  @override
  Future<void> playSfx(SoundEffect effect) async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets(
    'Lobi fokus mode ketuk (tombol Mulai tanpa ikon, Misi di bawah Audio, Pilih Stage setelah klik Mulai) bebas overflow pada textScaler 1.3x',
    (WidgetTester tester) async {
      final GameViewModel viewModel = GameViewModel(
        simulation: RunSimulation(
          config: const RunConfig(
            initialSpawnDistance: 0.0,
            spawnStartX: GameConfig.runnerX + 50.0,
            scriptedWaves: <Wave>[
              Wave(
                id: 'widget_crash_cone',
                minStage: 1,
                recoveryGap: 800.0,
                spawns: <WaveSpawnSpec>[
                  WaveSpawnSpec(type: ObstacleType.trafficCone),
                ],
              ),
            ],
          ),
          random: Random(7),
        ),
        progressStore: _InMemoryProgressStore(highestUnlockedStage: 3),
        audioRepository: _NoopAudioRepo(),
      );

      await viewModel.initialize();

      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        WinkWheelieApp(
          viewModelOverride: viewModel,
          autoInitialize: false,
        ),
      );
      await tester.pump();

      // 1. Lobi bersih: bebas kontrol kedipan mata, tombol MULAI BERMAIN tanpa ikon,
      //    Pilihan Stage TIDAK tampil langsung di lobi, dan tombol Misi ada tepat di bawah tombol Audio
      expect(find.byKey(const Key('lobby_full_screen')), findsOneWidget);
      expect(find.byKey(const Key('lobby_hero_sprite')), findsOneWidget);
      expect(find.text('Kedipan Mata'), findsNothing);
      expect(find.byKey(const Key('stage_select_overlay')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('start_game_button')),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );

      final Offset audioPos =
          tester.getCenter(find.byKey(const Key('menu_mute_button')));
      final Offset missionPos =
          tester.getCenter(find.byKey(const Key('menu_missions_button')));
      expect(missionPos.dy, greaterThan(audioPos.dy));

      // 2. Klik tombol Misi -> menampilkan catatan daftar Misi Aktif solid TANPA ikon
      await tester.tap(find.byKey(const Key('menu_missions_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('missions_dialog')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('missions_dialog')),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
      expect(find.text('Misi Aktif'), findsOneWidget);
      expect(find.text('Hancurkan 5 Peti Rapuh'), findsOneWidget);

      await tester.tap(find.byKey(const Key('close_missions_dialog_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('missions_dialog')), findsNothing);

      // 3. Klik MULAI BERMAIN -> masuk layar Pilih Stage sebelum gameplay dimulai
      await tester.ensureVisible(find.byKey(const Key('start_game_button')));
      await tester.tap(find.byKey(const Key('start_game_button')));
      await tester.pump();

      expect(viewModel.status, GameStatus.ready);
      expect(find.byKey(const Key('stage_select_overlay')), findsOneWidget);
      expect(find.byKey(const Key('stage_option_3')), findsOneWidget);

      // Pilih Stage 3 lalu klik konfirmasi mulai
      await tester.tap(find.byKey(const Key('stage_option_3')));
      await tester.pump();
      expect(viewModel.selectedStartingStage, 3);

      await tester.tap(find.byKey(const Key('confirm_start_stage_button')));
      await tester.pump();

      // 4. Gameplay dimulai pada Stage 3 dengan HUD lengkap (Skor, Stage, & 2 ikon Skill Dash + Shield tanpa 2x Jump / teks SIAP)
      expect(viewModel.status, GameStatus.playing);
      expect(viewModel.stage.number, 3);
      expect(find.text('SKOR'), findsOneWidget);
      expect(find.text('STAGE'), findsOneWidget);
      expect(find.byKey(const Key('skill_double_jump_button')), findsNothing);
      expect(find.text('SIAP'), findsNothing);
      expect(find.byKey(const Key('skill_dash_button')), findsOneWidget);
      expect(find.byKey(const Key('skill_shield_button')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('skill_dash_button')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('skill_shield_button')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      // 5. Pause -> Resume -> GameOver -> 1-Tap Restart
      await tester.tap(find.byKey(const Key('pause_button')));
      await tester.pump();
      expect(find.text('PERMAINAN DIJEDA'), findsOneWidget);
      expect(find.text('Kamera AR & Kedipan'), findsNothing);

      await tester.tap(find.byKey(const Key('resume_game_button')));
      await tester.pump();
      expect(viewModel.status, GameStatus.playing);

      for (int i = 0; i < 15 && viewModel.status == GameStatus.playing; i++) {
        viewModel.tick(0.03);
      }
      await tester.pump();

      expect(viewModel.status, GameStatus.gameOver);
      expect(find.text('GAME OVER'), findsOneWidget);
      expect(find.text('Kembali ke Menu Utama'), findsOneWidget);

      await tester.tap(find.byKey(const Key('restart_game_button')));
      await tester.pump();
      expect(viewModel.status, GameStatus.playing);
      expect(viewModel.score, 0);

      viewModel.dispose();
    },
  );

  testWidgets(
    'Lobi, Pilih Stage, Kebijakan Privasi, & GameOver landscape pendek 640x360 bebas overflow',
    (WidgetTester tester) async {
      final GameViewModel viewModel = GameViewModel(
        simulation: RunSimulation(
          config: const RunConfig(
            initialSpawnDistance: 0.0,
            spawnStartX: GameConfig.runnerX + 50.0,
            scriptedWaves: <Wave>[
              Wave(
                id: 'landscape_crash_cone',
                minStage: 1,
                recoveryGap: 800.0,
                spawns: <WaveSpawnSpec>[
                  WaveSpawnSpec(type: ObstacleType.trafficCone),
                ],
              ),
            ],
          ),
          random: Random(9),
        ),
        progressStore: _InMemoryProgressStore(highestUnlockedStage: 2),
        audioRepository: _NoopAudioRepo(),
      );

      await viewModel.initialize();

      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        WinkWheelieApp(
          viewModelOverride: viewModel,
          autoInitialize: false,
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.byKey(const Key('privacy_policy_button')));
      await tester.tap(find.byKey(const Key('privacy_policy_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('privacy_policy_dialog')), findsOneWidget);

      await tester.tap(find.byKey(const Key('close_privacy_dialog_button')));
      await tester.pumpAndSettle();

      // Masuk Pilih Stage pada layar landscape pendek -> bebas overflow
      await tester.tap(find.byKey(const Key('start_game_button')));
      await tester.pump();
      expect(find.byKey(const Key('stage_select_overlay')), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_start_stage_button')));
      await tester.pump();

      for (int i = 0; i < 15 && viewModel.status == GameStatus.playing; i++) {
        viewModel.tick(0.03);
      }
      await tester.pump();
      expect(find.text('GAME OVER'), findsOneWidget);

      viewModel.dispose();
    },
  );

  testWidgets(
    'Back di Pilih Stage kembali ke Lobi; Back saat bermain menjeda; Back di Lobi konfirmasi keluar',
    (WidgetTester tester) async {
      final _NoopAudioRepo audioRepo = _NoopAudioRepo();
      final GameViewModel viewModel = GameViewModel(
        simulation: RunSimulation(random: Random(11)),
        progressStore: _InMemoryProgressStore(),
        audioRepository: audioRepo,
      );
      int exitAppCalls = 0;

      await viewModel.initialize();

      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        WinkWheelieApp(
          viewModelOverride: viewModel,
          autoInitialize: false,
          onExitAppOverride: () async => exitAppCalls++,
        ),
      );
      await tester.pump();

      // 1. Buka Pilih Stage -> tekan Back -> kembali ke Lobi tanpa dialog keluar
      await tester.tap(find.byKey(const Key('start_game_button')));
      await tester.pump();
      expect(find.byKey(const Key('stage_select_overlay')), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byKey(const Key('stage_select_overlay')), findsNothing);
      expect(find.byKey(const Key('lobby_full_screen')), findsOneWidget);

      // 2. Saat bermain -> tekan Back -> hanya menjeda permainan
      viewModel.startGame();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(viewModel.status, GameStatus.paused);
      expect(find.byKey(const Key('exit_confirmation_dialog')), findsNothing);

      // 3. Kembali ke Lobi -> tekan Back -> tampil halaman konfirmasi keluar
      viewModel.returnToMenu();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exit_confirmation_dialog')), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_exit_app_button')));
      await tester.pumpAndSettle();

      expect(exitAppCalls, 1);
      expect(audioRepo.stopBgmCalls, greaterThanOrEqualTo(1));

      viewModel.dispose();
    },
  );
}
