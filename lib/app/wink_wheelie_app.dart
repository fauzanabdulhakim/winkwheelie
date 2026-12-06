import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../data/repositories/asset_audio_repository.dart';
import '../data/repositories/local_player_progress_store.dart';
import '../domain/services/run_simulation.dart';
import '../presentation/screens/game_screen.dart';
import '../presentation/viewmodels/game_viewmodel.dart';

/// Root widget aplikasi Wink Wheelie (mode ketuk layar penuh).
class WinkWheelieApp extends StatefulWidget {
  const WinkWheelieApp({
    super.key,
    this.viewModelOverride,
    this.autoInitialize = true,
    this.onExitAppOverride,
  });

  /// Memungkinkan injeksi [GameViewModel] tiruan pada widget test.
  final GameViewModel? viewModelOverride;
  final bool autoInitialize;
  final Future<void> Function()? onExitAppOverride;

  @override
  State<WinkWheelieApp> createState() => _WinkWheelieAppState();
}

class _WinkWheelieAppState extends State<WinkWheelieApp> {
  late final GameViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    if (widget.viewModelOverride != null) {
      _viewModel = widget.viewModelOverride!;
      _ownsViewModel = false;
    } else {
      _viewModel = GameViewModel(
        simulation: RunSimulation(),
        progressStore: LocalPlayerProgressStore(),
        audioRepository: AssetAudioRepository(),
      );
      _ownsViewModel = true;
    }
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wink Wheelie',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: GameScreen(
        viewModel: _viewModel,
        autoInitialize: widget.autoInitialize,
        onExitAppOverride: widget.onExitAppOverride,
      ),
    );
  }
}
