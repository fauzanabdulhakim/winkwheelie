import 'package:flutter/services.dart';

import '../../domain/entities/blink_sample.dart';
import '../../domain/repositories/vision_tracking_repository.dart';

/// Kanal komunikasi langsung (MethodChannel + EventChannel) ke Native Vision Bridge.
class NativeVisionChannel {
  NativeVisionChannel({
    MethodChannel? controlChannel,
    EventChannel? eventsChannel,
  })  : _controlChannel = controlChannel ??
            const MethodChannel('com.zantech.winkwheelie/vision_control'),
        _eventsChannel = eventsChannel ??
            const EventChannel('com.zantech.winkwheelie/vision_events');

  final MethodChannel _controlChannel;
  final EventChannel _eventsChannel;

  /// Meminta sisi native menyalakan CameraX + MediaPipe Face Landmarker.
  Future<VisionSessionInfo> startTracking() async {
    try {
      final Map<Object?, Object?>? raw =
          await _controlChannel.invokeMapMethod<Object?, Object?>(
        'startTracking',
      );
      if (raw == null) {
        return const VisionSessionInfo(
          state: VisionTrackingState.unavailable,
          message: 'Sesi kamera tidak mengembalikan data.',
        );
      }

      final String stateName = (raw['state'] ?? '').toString();
      if (stateName == 'permissionDenied') {
        return VisionSessionInfo(
          state: VisionTrackingState.permissionDenied,
          permanentlyDenied: raw['permanentlyDenied'] == true,
          message: raw['message']?.toString() ??
              'Izin kamera ditolak. Gunakan mode ketuk layar.',
        );
      }

      final Object? rawTextureId = raw['textureId'];
      final int? textureId =
          rawTextureId is num ? rawTextureId.toInt() : null;
      final int width =
          raw['previewWidth'] is num ? (raw['previewWidth'] as num).toInt() : 480;
      final int height = raw['previewHeight'] is num
          ? (raw['previewHeight'] as num).toInt()
          : 640;

      if (stateName == 'running' && textureId != null) {
        return VisionSessionInfo(
          state: VisionTrackingState.running,
          textureId: textureId,
          previewWidth: width,
          previewHeight: height,
        );
      }

      return VisionSessionInfo(
        state: VisionTrackingState.error,
        message: raw['message']?.toString() ?? 'Gagal memulai pelacakan wajah.',
      );
    } on MissingPluginException {
      return const VisionSessionInfo(
        state: VisionTrackingState.unavailable,
        message:
            'Pelacakan MediaPipe native belum tersedia di platform ini. Mode ketuk layar aktif.',
      );
    } on PlatformException catch (e) {
      return VisionSessionInfo(
        state: VisionTrackingState.error,
        message: e.message ?? 'Terjadi kesalahan kamera native (${e.code}).',
      );
    }
  }

  /// Menghentikan kamera & MediaPipe di sisi native.
  Future<void> stopTracking() async {
    try {
      await _controlChannel.invokeMethod<void>('stopTracking');
    } on MissingPluginException {
      // Aman diabaikan pada lingkungan uji / platform tanpa bridge native
    } on PlatformException {
      // Abaikan error saat shutdown agar tidak mengganggu navigasi
    }
  }

  /// Membuka halaman Pengaturan Aplikasi Android untuk mengelola izin kamera.
  Future<void> openAppSettings() async {
    try {
      await _controlChannel.invokeMethod<void>('openAppSettings');
    } on MissingPluginException {
      // Aman diabaikan pada lingkungan uji / platform tanpa bridge native
    } on PlatformException {
      // Abaikan error jika intent pengaturan tidak tersedia
    }
  }

  /// Stream telemetri kedipan mata real-time dari native (payload ringan ~40 byte).
  Stream<BlinkSample> receiveBlinkSamples() {
    return _eventsChannel.receiveBroadcastStream().map((dynamic event) {
      if (event is! Map<Object?, Object?>) {
        return BlinkSample.noFace(
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        );
      }
      return BlinkSample(
        eyeBlinkLeft: _toDouble(event['eyeBlinkLeft']),
        eyeBlinkRight: _toDouble(event['eyeBlinkRight']),
        faceDetected: event['faceDetected'] == true,
        timestampMs: _toInt(
          event['timestampMs'],
          fallback: DateTime.now().millisecondsSinceEpoch,
        ),
        inferenceLatencyMs: _toDouble(event['inferenceLatencyMs']),
      );
    });
  }

  double _toDouble(Object? value) => value is num ? value.toDouble() : 0.0;

  int _toInt(Object? value, {required int fallback}) =>
      value is num ? value.toInt() : fallback;
}
