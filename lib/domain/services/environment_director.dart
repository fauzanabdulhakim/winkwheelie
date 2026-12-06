import 'dart:math';

import '../entities/environment_state.dart';

/// Pengarah siklus waktu 5 fase (Pagi → Siang → Sore → Senja → Malam)
/// dan sistem cuaca dinamis 5 jenis (Cerah, Berangin, Hujan, Salju, Badai Pasir).
///
/// Dirancang sebagai pure Dart service agar 100% deterministik dan mudah di-unit test.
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

  EnvironmentState get state {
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

  /// Memajukan waktu & dinamika cuaca sebesar [dt] detik.
  void update(double dt) {
    if (dt <= 0) {
      return;
    }
    _elapsedDaySeconds += dt;
    _elapsedWeatherSeconds += dt;

    if (_elapsedWeatherSeconds >= weatherDurationSeconds) {
      _elapsedWeatherSeconds -= weatherDurationSeconds;
      _advanceWeather();
    }
  }

  /// Mengembalikan lingkungan ke Pagi Cerah saat mulai ulang sesi permainan.
  void reset() {
    _elapsedDaySeconds = 0.0;
    _elapsedWeatherSeconds = 0.0;
    _currentWeather = WeatherType.clear;
    _previousWeather = WeatherType.clear;
    _weatherCycleIndex = 0;
  }

  void _advanceWeather() {
    _previousWeather = _currentWeather;
    _weatherCycleIndex++;

    // Pastikan variasi merata: setiap pergantian memilih cuaca yang berbeda dari sebelumnya
    // dengan sedikit prioritas variasi dramatis (angin, hujan, salju, badai pasir)
    final List<WeatherType> candidates = WeatherType.values
        .where((WeatherType w) => w != _currentWeather)
        .toList(growable: false);

    // Pada pergantian pertama setelah Cerah, pastikan langsung merasakan cuaca dinamis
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
