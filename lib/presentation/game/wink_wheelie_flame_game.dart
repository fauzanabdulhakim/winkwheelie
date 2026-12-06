import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/asset_paths.dart';
import '../../../core/constants/game_config.dart';
import '../../../domain/entities/environment_state.dart';
import '../../../domain/entities/game_status.dart';
import '../../../domain/entities/world_snapshot.dart';
import '../viewmodels/game_viewmodel.dart';
import 'renderers/backdrop_sky_renderer.dart';
import 'renderers/weather_fx_renderer.dart';
import 'renderers/world_entity_renderer.dart';

/// Thin Flame rendering adapter atas [WorldSnapshot] & [RunEvent] dari [GameViewModel].
///
/// Seluruh detail langit 5 fase, efek cuaca, kabut malam, 9 objek lintasan, aura Skill,
/// dan popup feedback didelegasikan ke sub-renderer internal yang bebas alokasi Paint per frame.
class WinkWheelieFlameGame extends FlameGame with TapCallbacks {
  WinkWheelieFlameGame({required this.viewModel});

  final GameViewModel viewModel;

  final Map<String, Sprite> _sprites = <String, Sprite>{};
  final BackdropSkyRenderer _skyRenderer = BackdropSkyRenderer();
  final WeatherFxRenderer _weatherRenderer = WeatherFxRenderer();
  final WorldEntityRenderer _worldRenderer = WorldEntityRenderer();

  double _ambientTime = 0.0;
  bool _assetsLoaded = false;

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'assets/images/';
    for (final String path in AssetPaths.allGameSprites) {
      _sprites[path] = await loadSprite(path);
    }
    _assetsLoaded = true;
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (viewModel.status == GameStatus.playing) {
      viewModel.triggerTapJump();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final double safeDt = dt.clamp(0.0, 0.05);
    _ambientTime += safeDt;

    final SimulationStepResult step = viewModel.tick(dt);
    final WorldSnapshot snap = step.snapshot;
    final bool isPlaying = snap.status == GameStatus.playing;
    final double activeSpeed = isPlaying ? snap.scrollSpeed : 0.0;

    _skyRenderer.update(safeDt, env: snap.environment, speed: activeSpeed);
    _weatherRenderer.update(
      safeDt,
      env: snap.environment,
      isPlaying: isPlaying,
    );
    _worldRenderer.consumeEvents(step.events, snap.runner);
    _worldRenderer.updateFx(safeDt);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!_assetsLoaded || size.x <= 0 || size.y <= 0) {
      return;
    }

    final WorldSnapshot snap = viewModel.worldSnapshot;
    final EnvironmentState env = snap.environment;
    final Size screenSize = Size(size.x, size.y);

    final DayPalette palette = DayPalette.lerp(
      DayPalette.forPhase(env.currentPhase),
      DayPalette.forPhase(env.nextPhase),
      env.phaseProgress,
    );

    final double scaleX = size.x / GameConfig.worldWidth;
    final double scaleY = size.y / GameConfig.worldHeight;
    final double uniformScale = min(scaleX, scaleY);

    final double scaledWidth = GameConfig.worldWidth * uniformScale;
    final double scaledHeight = GameConfig.worldHeight * uniformScale;
    final double offsetX = (size.x - scaledWidth) / 2.0;

    final double extraVerticalSpace = max(0.0, size.y - scaledHeight);
    final double bottomRoadExtension =
        size.y > size.x ? min(extraVerticalSpace * 0.34, size.y * 0.22) : 0.0;
    final double offsetY = size.y - scaledHeight - bottomRoadExtension;

    canvas.save();
    _skyRenderer.renderSky(
      canvas,
      screenSize: screenSize,
      horizonY: offsetY + (scaledHeight * 0.48),
      ambientTime: _ambientTime,
      env: env,
      palette: palette,
    );

    final Offset shake = _worldRenderer.computeShakeOffset();

    if (bottomRoadExtension > 0) {
      _worldRenderer.renderForeground(
        canvas,
        screenSize: screenSize,
        startY: offsetY + scaledHeight - 1.0 + shake.dy,
        availableHeight: size.y - (offsetY + scaledHeight - 1.0) + 12.0,
        uniformScale: uniformScale,
        foregroundOffset: snap.foregroundOffset,
        sprites: _sprites,
      );
    }

    canvas.save();
    canvas.translate(offsetX + shake.dx, offsetY + shake.dy);
    canvas.scale(uniformScale, uniformScale);
    _worldRenderer.renderWorld(
      canvas,
      snapshot: snap,
      ambientTime: _ambientTime,
      sprites: _sprites,
    );
    canvas.restore();

    _skyRenderer.renderWorldTint(
      canvas,
      screenSize: screenSize,
      palette: palette,
      env: env,
      isNightFogStage: snap.stage.number == 4,
    );

    _weatherRenderer.render(
      canvas,
      screenSize: screenSize,
      ambientTime: _ambientTime,
      env: env,
      groundScreenY: offsetY + (GameConfig.groundY * uniformScale),
      isArMode: false,
    );

    canvas.restore();
  }
}
