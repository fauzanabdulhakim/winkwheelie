/// Lima fase waktu harian dalam gameplay Wink Wheelie dengan transisi warna mulus.
enum DayPhase {
  morning('Pagi'),
  noon('Siang'),
  afternoon('Sore'),
  dusk('Senja'),
  night('Malam');

  const DayPhase(this.displayName);
  final String displayName;
}

/// Lima kondisi cuaca dinamis dengan efek partikel dan atmosfer tersendiri.
enum WeatherType {
  clear('Cerah'),
  windy('Berangin'),
  rain('Hujan'),
  snow('Salju'),
  sandstorm('Badai Pasir');

  const WeatherType(this.displayName);
  final String displayName;
}

/// Snapshot kondisi waktu dan cuaca terkini untuk dirender secara mulus oleh Flame & HUD.
class EnvironmentState {
  const EnvironmentState({
    required this.currentPhase,
    required this.nextPhase,
    required this.phaseProgress,
    required this.cyclePosition,
    required this.weather,
    required this.previousWeather,
    required this.weatherBlend,
  });

  factory EnvironmentState.initial() {
    return const EnvironmentState(
      currentPhase: DayPhase.morning,
      nextPhase: DayPhase.noon,
      phaseProgress: 0.0,
      cyclePosition: 0.0,
      weather: WeatherType.clear,
      previousWeather: WeatherType.clear,
      weatherBlend: 1.0,
    );
  }

  /// Fase waktu saat ini.
  final DayPhase currentPhase;

  /// Fase waktu berikutnya untuk keperluan interpolasi warna langit & pencahayaan.
  final DayPhase nextPhase;

  /// Progres transisi dalam fase saat ini (`0.0` di awal fase hingga `1.0` di akhir fase).
  final double phaseProgress;

  /// Posisi kontinyu dalam 1 siklus penuh (`0.0` .. `5.0`).
  final double cyclePosition;

  /// Cuaca target/aktif saat ini.
  final WeatherType weather;

  /// Cuaca sebelumnya untuk efek fade-out halus selama pergantian cuaca.
  final WeatherType previousWeather;

  /// Bobot transisi cuaca (`0.0` = penuh cuaca lama, `1.0` = penuh cuaca baru).
  final double weatherBlend;

  /// Intensitas malam (`0.0` siang terang hingga `1.0` malam penuh) untuk bintang & lampu sepeda.
  double get nightIntensity {
    if (currentPhase == DayPhase.night) {
      // Tetap gelap hingga 75% malam, lalu berangsur terang menuju pagi
      if (phaseProgress <= 0.72) {
        return 1.0;
      }
      return (1.0 - ((phaseProgress - 0.72) / 0.28)).clamp(0.0, 1.0);
    }
    if (currentPhase == DayPhase.dusk) {
      // Mulai menggelap halus sejak paruh kedua senja
      if (phaseProgress < 0.35) {
        return 0.0;
      }
      return ((phaseProgress - 0.35) / 0.65).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  /// Intensitas efektif untuk satu jenis cuaca spesifik (mendukung crossfade 2 cuaca sekaligus).
  double intensityOf(WeatherType type) {
    if (weather == type && previousWeather == type) {
      return 1.0;
    }
    if (weather == type) {
      return weatherBlend.clamp(0.0, 1.0);
    }
    if (previousWeather == type) {
      return (1.0 - weatherBlend).clamp(0.0, 1.0);
    }
    return 0.0;
  }
}
