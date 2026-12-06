import 'package:wink_wheelie/domain/entities/blink_sample.dart';
import 'package:wink_wheelie/domain/services/blink_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BlinkDetector (Deteksi Kedipan Hysteresis + Debounce)', () {
    test('memicu kedipan tepat satu kali saat mata menutup melewati ambang', () {
      final BlinkDetector detector = BlinkDetector(
        sensitivity: 0.5,
        debounceMs: 180,
      );

      // Mata terbuka penuh
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.08,
            eyeBlinkRight: 0.10,
            faceDetected: true,
            timestampMs: 1000,
          ),
        ),
        isFalse,
      );

      // Mata menutup kuat -> harus memicu kedipan 1x
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.72,
            eyeBlinkRight: 0.75,
            faceDetected: true,
            timestampMs: 1040,
          ),
        ),
        isTrue,
      );

      // Mata masih tetap tertutup pada frame berikutnya -> tidak boleh double-trigger
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.78,
            eyeBlinkRight: 0.80,
            faceDetected: true,
            timestampMs: 1080,
          ),
        ),
        isFalse,
      );
    });

    test('menerapkan hysteresis: tidak memicu ulang sebelum mata terbuka kembali',
        () {
      final BlinkDetector detector = BlinkDetector(
        sensitivity: 0.5,
        debounceMs: 150,
      );

      // Tutup mata pertama
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.75,
            eyeBlinkRight: 0.75,
            faceDetected: true,
            timestampMs: 1000,
          ),
        ),
        isTrue,
      );

      // Kelopak sedikit naik tapi masih di zona hysteresis (belum di bawah openThreshold)
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.42,
            eyeBlinkRight: 0.42,
            faceDetected: true,
            timestampMs: 1200,
          ),
        ),
        isFalse,
      );

      // Menutup lagi tanpa pernah membuka penuh -> tetap false
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.75,
            eyeBlinkRight: 0.75,
            faceDetected: true,
            timestampMs: 1300,
          ),
        ),
        isFalse,
      );

      // Sekarang membuka penuh di bawah openThreshold
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.10,
            eyeBlinkRight: 0.10,
            faceDetected: true,
            timestampMs: 1350,
          ),
        ),
        isFalse,
      );

      // Kedipan kedua yang sah -> true
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.76,
            eyeBlinkRight: 0.74,
            faceDetected: true,
            timestampMs: 1400,
          ),
        ),
        isTrue,
      );
    });

    test('menerapkan debounce untuk mencegah pemicu ganda terlalu cepat', () {
      final BlinkDetector detector = BlinkDetector(
        sensitivity: 0.5,
        debounceMs: 250,
      );

      // Kedipan pertama pada t = 1000 ms
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.80,
            eyeBlinkRight: 0.80,
            faceDetected: true,
            timestampMs: 1000,
          ),
        ),
        isTrue,
      );

      // Mata terbuka cepat pada t = 1080 ms
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.05,
            eyeBlinkRight: 0.05,
            faceDetected: true,
            timestampMs: 1080,
          ),
        ),
        isFalse,
      );

      // Kedipan kedua pada t = 1150 ms (hanya selisih 150 ms < 250 ms) -> ditolak
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.85,
            eyeBlinkRight: 0.85,
            faceDetected: true,
            timestampMs: 1150,
          ),
        ),
        isFalse,
      );

      // Buka lagi pada t = 1220 ms lalu kedip di t = 1300 ms (>= 250 ms dari 1000 ms) -> diterima
      detector.process(
        const BlinkSample(
          eyeBlinkLeft: 0.05,
          eyeBlinkRight: 0.05,
          faceDetected: true,
          timestampMs: 1220,
        ),
      );
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.85,
            eyeBlinkRight: 0.85,
            faceDetected: true,
            timestampMs: 1300,
          ),
        ),
        isTrue,
      );
    });

    test('mengabaikan sampel saat wajah hilang dan mereset status tertutup', () {
      final BlinkDetector detector = BlinkDetector(
        sensitivity: 0.5,
        debounceMs: 100,
      );

      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.80,
            eyeBlinkRight: 0.80,
            faceDetected: true,
            timestampMs: 1000,
          ),
        ),
        isTrue,
      );

      // Wajah hilang sementara -> harus mereset state mata tertutup
      expect(
        detector.process(BlinkSample.noFace(timestampMs: 1100)),
        isFalse,
      );

      // Saat wajah kembali dan langsung berkedip setelah debounce -> tetap terdeteksi
      expect(
        detector.process(
          const BlinkSample(
            eyeBlinkLeft: 0.80,
            eyeBlinkRight: 0.80,
            faceDetected: true,
            timestampMs: 1250,
          ),
        ),
        isTrue,
      );
    });

    test('sensitivitas lebih tinggi menurunkan ambang batas deteksi kedipan', () {
      final BlinkDetector sensitiveDetector = BlinkDetector(sensitivity: 0.95);
      final BlinkDetector strictDetector = BlinkDetector(sensitivity: 0.05);

      const BlinkSample mildBlink = BlinkSample(
        eyeBlinkLeft: 0.40,
        eyeBlinkRight: 0.42,
        faceDetected: true,
        timestampMs: 1000,
      );

      expect(sensitiveDetector.process(mildBlink), isTrue);
      expect(strictDetector.process(mildBlink), isFalse);
    });
  });
}
