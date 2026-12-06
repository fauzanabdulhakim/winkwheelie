import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wink_wheelie/domain/entities/environment_state.dart';
import 'package:wink_wheelie/domain/services/environment_director.dart';

void main() {
  group('EnvironmentDirector (Siklus 5 Waktu, 5 Cuaca, & Sinkronisasi Stage)',
      () {
    test('bertransisi berurutan melewati Pagi -> Siang -> Sore -> Senja -> Malam -> Pagi',
        () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(7),
        phaseDurationSeconds: 10.0,
        weatherDurationSeconds: 20.0,
      );

      expect(director.state.currentPhase, DayPhase.morning);
      expect(director.state.nightIntensity, 0.0);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.noon);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.afternoon);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.dusk);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.night);
      expect(director.state.nightIntensity, 1.0);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.morning);
      expect(director.state.nightIntensity, 0.0);
    });

    test('mengganti cuaca secara halus dengan crossfade blend dan mencakup semua cuaca',
        () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(42),
        phaseDurationSeconds: 15.0,
        weatherDurationSeconds: 10.0,
        weatherTransitionSeconds: 2.0,
      );

      expect(director.state.weather, WeatherType.clear);
      expect(director.state.intensityOf(WeatherType.clear), 1.0);

      // Masuk ke cuaca baru dan cek crossfade di tengah transisi (1 detik dari 2 detik)
      director.update(11.0);
      expect(director.state.weather, isNot(WeatherType.clear));
      expect(director.state.weatherBlend, closeTo(0.5, 0.01));
      expect(director.state.intensityOf(WeatherType.clear), closeTo(0.5, 0.01));

      final Set<WeatherType> seen = <WeatherType>{director.state.weather};
      for (int i = 0; i < 60; i++) {
        director.update(10.0);
        seen.add(director.state.weather);
      }
      expect(seen, containsAll(WeatherType.values));
    });

    test('syncToStage menyelaraskan fase & cuaca Stage secara instan maupun transisi halus',
        () {
      final EnvironmentDirector director = EnvironmentDirector(
        weatherTransitionSeconds: 2.0,
      );

      director.syncToStage(
        phase: DayPhase.dusk,
        weather: WeatherType.windy,
        immediate: true,
      );
      expect(director.state.currentPhase, DayPhase.dusk);
      expect(director.state.weather, WeatherType.windy);
      expect(director.state.weatherBlend, 1.0);

      // Transisi halus ke Malam Berkabut (rain)
      director.syncToStage(
        phase: DayPhase.night,
        weather: WeatherType.rain,
      );
      director.update(1.0);
      expect(director.state.weather, WeatherType.rain);
      expect(director.state.previousWeather, WeatherType.windy);
      expect(director.state.weatherBlend, closeTo(0.5, 0.05));

      director.update(1.5);
      expect(director.state.currentPhase, DayPhase.night);
      expect(director.state.weatherBlend, 1.0);
      expect(director.state.intensityOf(WeatherType.rain), 1.0);
    });

    test('reset mengembalikan fase ke Pagi Cerah', () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(9),
        phaseDurationSeconds: 10.0,
        weatherDurationSeconds: 8.0,
      );

      director.update(42.0);
      director.reset();

      expect(director.state.currentPhase, DayPhase.morning);
      expect(director.state.weather, WeatherType.clear);
      expect(director.state.weatherBlend, 1.0);
    });
  });
}
