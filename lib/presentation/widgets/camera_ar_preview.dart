import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/blink_sample.dart';
import '../../domain/repositories/vision_tracking_repository.dart';

/// Latar belakang kamera AR layar penuh (full-screen zero-copy GPU Texture).
///
/// Tampilan kamera depan sudah dibalik horizontal dibanding versi sebelumnya agar
/// sesuai orientasi cermin selfie alami, serta mendukung toggle flip opsional.
class ArCameraBackground extends StatelessWidget {
  const ArCameraBackground({
    super.key,
    required this.session,
    required this.flipHorizontal,
    this.textureOverride,
  });

  final VisionSessionInfo session;
  final bool flipHorizontal;
  final Widget? textureOverride;

  @override
  Widget build(BuildContext context) {
    if (!session.hasLivePreview) {
      return const SizedBox.shrink();
    }

    Widget preview = FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: session.previewWidth.toDouble(),
        height: session.previewHeight.toDouble(),
        child: textureOverride ?? Texture(textureId: session.textureId!),
      ),
    );

    if (flipHorizontal) {
      preview = Transform.flip(flipX: true, child: preview);
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        preview,
        // Vignette halus khusus bagian atas agar HUD tetap mudah dibaca di atas kamera
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.black.withValues(alpha: 0.36),
                  Colors.transparent,
                ],
                stops: const <double>[0.0, 0.24],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bilah status AR & meteran kedipan ringkas yang responsif dan 100% bebas overflow
/// (termasuk pada `SystemTextScaler` besar seperti 1.15x–1.5x).
class ArBlinkStatusBar extends StatelessWidget {
  const ArBlinkStatusBar({
    super.key,
    required this.session,
    required this.latestSample,
    required this.closeThreshold,
    required this.onRetryCamera,
    required this.onFlipCamera,
    this.onOpenAppSettings,
  });

  final VisionSessionInfo session;
  final BlinkSample latestSample;
  final double closeThreshold;
  final VoidCallback onRetryCamera;
  final VoidCallback onFlipCamera;
  final VoidCallback? onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final bool hasFace = session.hasLivePreview && latestSample.faceDetected;
    final double blinkScore = latestSample.averageBlinkScore;
    final bool isBlinking = hasFace && blinkScore >= closeThreshold;

    final String? statusLabel = session.hasLivePreview
        ? null
        : session.state == VisionTrackingState.initializing
            ? 'Memuat...'
            : 'Kamera Mati';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.cardBorder,
          width: AppTheme.cardBorderWidth,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: hasFace ? AppTheme.accentGreen : AppTheme.warning,
                  shape: BoxShape.circle,
                ),
              ),
              if (statusLabel != null) ...<Widget>[
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              if (hasFace && latestSample.inferenceLatencyMs > 0) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${latestSample.inferenceLatencyMs.round()}ms',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Text(
                '${(blinkScore * 100).round()}%',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isBlinking ? AppTheme.secondary : AppTheme.primary,
                ),
              ),
              if (session.hasLivePreview) ...<Widget>[
                const SizedBox(width: 4),
                InkWell(
                  key: const Key('flip_camera_button'),
                  onTap: onFlipCamera,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(
                      Icons.flip_rounded,
                      size: 16,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ] else if (session.state != VisionTrackingState.initializing) ...<Widget>[
                const SizedBox(width: 6),
                InkWell(
                  onTap: (session.permanentlyDenied && onOpenAppSettings != null)
                      ? onOpenAppSettings
                      : onRetryCamera,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      (session.permanentlyDenied && onOpenAppSettings != null)
                          ? 'Pengaturan'
                          : 'Coba Lagi',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 7,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final double thresholdX = (box.maxWidth * closeThreshold)
                    .clamp(2.0, (box.maxWidth - 2.0).clamp(2.0, double.infinity));
                return Stack(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: blinkScore,
                        backgroundColor: Colors.white12,
                        color: isBlinking ? AppTheme.secondary : AppTheme.primary,
                        minHeight: 7,
                      ),
                    ),
                    Positioned(
                      left: thresholdX - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2,
                        color: Colors.white,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
