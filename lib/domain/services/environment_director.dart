import 'dart:math';

import '../entities/environment_state.dart';

/// Pengarah siklus waktu 5 fase (Pagi → Siang → Sore → Senja → Malam)
/// dan sistem cuaca dinamis 5 jenis (Cerah, Berangin, Hujan, Salju, Badai Pasir).
///
/// Mendukung mode siklus bebas maupun sinkronisasi mulus terhadap Stage aktif.
class EnvironmentDirector {
  EnvironmentDirector({
    Random? random,
    this.phaseDurationSeconds = 15.0,
    this.weatherDurationSeconds = 17.0,
    this.weatherTransitionSeconds = 3.0,
  }) : _random = random ?? Random();

  final Random _random;
  final double phaseDurationSeconds;
  final double weatherDurationSeconds;
  final double weatherTransitionSeconds;

  double _elapsedDaySeconds = 0.0;
  double _elapsedWeatherSeconds = 0.0;
  WeatherType _currentWeather = WeatherType.clear;
  WeatherType _previousWeather = WeatherType.clear;
  int _weatherCycleIndex = 0;

  /// Bila non-null, pengarah menyelaraskan fase waktu & cuaca pada target Stage.
  DayPhase? _lockedStagePhase;
  double _stagePhaseBlend = 1.0;
  DayPhase _previousStagePhase = DayPhase.morning;

  EnvironmentState get state {
    if (_lockedStagePhase != null) {
      final DayPhase targetPhase = _lockedStagePhase!;
      final double weatherBlend = _previousWeather == _currentWeather
          ? 1.0
          : (_elapsedWeatherSeconds / weatherTransitionSeconds).clamp(0.0, 1.0);
      final double targetPos = targetPhase.index.toDouble();
      final double prevPos = _previousStagePhase.index.toDouble();
      final double blendedPos =
          prevPos + ((targetPos - prevPos) * _stagePhaseBlend);

      return EnvironmentState(
        currentPhase:
            _stagePhaseBlend >= 0.5 ? targetPhase : _previousStagePhase,
        nextPhase: targetPhase,
        phaseProgress: _stagePhaseBlend >= 0.5 ? 0.25 : _stagePhaseBlend,
        cyclePosition: blendedPos.clamp(0.0, DayPhase.values.length - 0.001),
        weather: _currentWeather,
        previousWeather: _previousWeather,
        weatherBlend: weatherBlend,
      );
    }

    const List<DayPhase> phases = DayPhase.values;
    final double totalCycle = phaseDurationSeconds * phases.length;
    final double wrapped = _elapsedDaySeconds % totalCycle;
    final double exactPos = wrapped / phaseDurationSeconds;
    final int currentIndex = exactPos.floor() % phases.length;
    final int nextIndex = (currentIndex + 1) % phases.length;
    final double phaseProgress = (exactPos - currentIndex).clamp(0.0, 1.0);

    final double weatherBlend = _previousWeather == _currentWeather
        ? 1.0
        : (_elapsedWeatherSeconds / weatherTransitionSeconds).clamp(0.0, 1.0);

    return EnvironmentState(
      currentPhase: phases[currentIndex],
      nextPhase: phases[nextIndex],
      phaseProgress: phaseProgress,
      cyclePosition: exactPos,
      weather: _currentWeather,
      previousWeather: _previousWeather,
      weatherBlend: weatherBlend,
    );
  }

  /// Menyelaraskan atmosfer waktu & cuaca dengan Stage aktif secara mulus.
  void syncToStage({
    required DayPhase phase,
    required WeatherType weather,
    bool immediate = false,
  }) {
    final DayPhase currentActive = _lockedStagePhase ?? state.currentPhase;
    if (immediate) {
      _lockedStagePhase = phase;
      _previousStagePhase = phase;
      _stagePhaseBlend = 1.0;
      _currentWeather = weather;
      _previousWeather = weather;
      _elapsedWeatherSeconds = weatherTransitionSeconds;
      return;
    }

    if (currentActive != phase) {
      _previousStagePhase = currentActive;
      _lockedStagePhase = phase;
      _stagePhaseBlend = 0.0;
    } else {
      _lockedStagePhase = phase;
    }

    if (_currentWeather != weather) {
      _previousWeather = _currentWeather;
      _currentWeather = weather;
      _elapsedWeatherSeconds = 0.0;
    }
  }

  /// Memajukan waktu & dinamika cuaca sebesar [dt] detik.
  void update(double dt) {
    if (dt <= 0) {
      return;
    }
    _elapsedDaySeconds += dt;
    _elapsedWeatherSeconds += dt;

    if (_lockedStagePhase != null) {
      if (_stagePhaseBlend < 1.0) {
        _stagePhaseBlend =
            (_stagePhaseBlend + (dt / weatherTransitionSeconds)).clamp(0.0, 1.0);
      }
      if (_elapsedWeatherSeconds >= weatherTransitionSeconds) {
        _previousWeather = _currentWeather;
      }
      return;
    }

    if (_elapsedWeatherSeconds >= weatherDurationSeconds) {
      _elapsedWeatherSeconds -= weatherDurationSeconds;
      _advanceWeather();
    }
  }

  /// Mengembalikan lingkungan ke Pagi Cerah saat mulai ulang Run.
  void reset() {
    _elapsedDaySeconds = 0.0;
    _elapsedWeatherSeconds = 0.0;
    _currentWeather = WeatherType.clear;
    _previousWeather = WeatherType.clear;
    _weatherCycleIndex = 0;
    _lockedStagePhase = null;
    _previousStagePhase = DayPhase.morning;
    _stagePhaseBlend = 1.0;
  }

  void _advanceWeather() {
    _previousWeather = _currentWeather;
    _weatherCycleIndex++;

    final List<WeatherType> candidates = WeatherType.values
        .where((WeatherType w) => w != _currentWeather)
        .toList(growable: false);

    if (_weatherCycleIndex == 1) {
      const List<WeatherType> dynamicWeathers = <WeatherType>[
        WeatherType.windy,
        WeatherType.rain,
        WeatherType.snow,
        WeatherType.sandstorm,
      ];
      _currentWeather =
          dynamicWeathers[_random.nextInt(dynamicWeathers.length)];
      return;
    }

    _currentWeather = candidates[_random.nextInt(candidates.length)];
  }
}
