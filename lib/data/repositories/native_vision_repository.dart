import 'dart:async';

import '../../domain/entities/blink_sample.dart';
import '../../domain/repositories/vision_tracking_repository.dart';
import '../datasources/native_vision_channel.dart';

/// Implementasi [VisionTrackingRepository] yang menghubungkan domain ke Native Bridge.
class NativeVisionRepository implements VisionTrackingRepository {
  NativeVisionRepository({NativeVisionChannel? channel})
      : _channel = channel ?? NativeVisionChannel();

  final NativeVisionChannel _channel;
  Stream<BlinkSample>? _broadcastStream;

  @override
  Future<VisionSessionInfo> startTracking() {
    return _channel.startTracking();
  }

  @override
  Future<void> stopTracking() {
    return _channel.stopTracking();
  }

  @override
  Future<void> openAppSettings() {
    return _channel.openAppSettings();
  }

  @override
  Stream<BlinkSample> get blinkSamples {
    _broadcastStream ??= _channel.receiveBlinkSamples().asBroadcastStream();
    return _broadcastStream!;
  }
}
