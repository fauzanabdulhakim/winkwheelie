import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wink_wheelie/domain/entities/environment_state.dart';
import 'package:wink_wheelie/domain/services/environment_director.dart';

void main() {
  group('EnvironmentDirector (Siklus 5 Waktu & 5 Cuaca Dinamis)', () {
    test('bertransisi berurutan melewati Pagi -> Siang -> Sore -> Senja -> Malam -> Pagi',
        () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(42),
        phaseDurationSeconds: 10.0,
      );

      expect(director.state.currentPhase, DayPhase.morning);
      expect(director.state.nightIntensity, 0.0);

      director.update(10.5);
      expect(director.state.currentPhase, DayPhase.noon);
      expect(director.state.nightIntensity, 0.0);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.afternoon);

      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.dusk);

      // Paruh akhir senja mulai menggelap halus menuju malam
      director.update(6.5);
      expect(director.state.nightIntensity, greaterThan(0.0));

      director.update(5.0);
      expect(director.state.currentPhase, DayPhase.night);
      expect(director.state.nightIntensity, 1.0);

      // Kembali ke pagi setelah siklus 50 detik penuh
      director.update(10.0);
      expect(director.state.currentPhase, DayPhase.morning);
    });

    test('mengganti cuaca secara halus dengan crossfade blend dan mencakup semua cuaca',
        () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(7),
        weatherDurationSeconds: 10.0,
        weatherTransitionSeconds: 2.0,
      );

      expect(director.state.weather, WeatherType.clear);
      expect(director.state.weatherBlend, 1.0);

      // Masuki pergantian cuaca pertama pada t = 11s (50% transisi)
      director.update(11.0);
      expect(director.state.weather, isNot(WeatherType.clear));
      expect(director.state.previousWeather, WeatherType.clear);
      expect(director.state.weatherBlend, closeTo(0.5, 0.05));
      expect(director.state.intensityOf(WeatherType.clear), closeTo(0.5, 0.05));

      // Jalankan banyak siklus -> seluruh 5 cuaca pernah muncul
      final Set<WeatherType> seenWeathers = <WeatherType>{
        WeatherType.clear,
        director.state.weather,
      };
      for (int i = 0; i < 40; i++) {
        director.update(10.0);
        seenWeathers.add(director.state.weather);
      }
      expect(seenWeathers, equals(WeatherType.values.toSet()));
    });

    test('reset mengembalikan fase ke Pagi Cerah', () {
      final EnvironmentDirector director = EnvironmentDirector(
        random: Random(9),
        phaseDurationSeconds: 5.0,
        weatherDurationSeconds: 5.0,
      );

      director.update(22.0);
      expect(director.state.currentPhase, DayPhase.night);

      director.reset();
      expect(director.state.currentPhase, DayPhase.morning);
      expect(director.state.weather, WeatherType.clear);
      expect(director.state.weatherBlend, 1.0);
    });
  });
}
