import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/repositories/vision_tracking_repository.dart';

/// Menu awal responsif beserta panduan bermain, kalibrasi sensitivitas kedipan,
/// kontrol audio BGM/SFX, dan pernyataan privasi pemrosesan wajah 100% on-device.
class StartMenuOverlay extends StatelessWidget {
  const StartMenuOverlay({
    super.key,
    required this.highScore,
    required this.sensitivity,
    required this.blinkControlEnabled,
    required this.isAudioMuted,
    required this.blinkPulseCount,
    required this.visionSession,
    required this.onStartPressed,
    required this.onSensitivityChanged,
    required this.onBlinkToggleChanged,
    required this.onAudioTogglePressed,
    this.onOpenAppSettings,
    this.onOpenPrivacyPolicy,
  });

  final int highScore;
  final double sensitivity;
  final bool blinkControlEnabled;
  final bool isAudioMuted;
  final int blinkPulseCount;
  final VisionSessionInfo visionSession;
  final VoidCallback onStartPressed;
  final ValueChanged<double> onSensitivityChanged;
  final ValueChanged<bool> onBlinkToggleChanged;
  final VoidCallback onAudioTogglePressed;
  final VoidCallback? onOpenAppSettings;
  final VoidCallback? onOpenPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppTheme.cardDark.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppTheme.cardBorder,
                width: AppTheme.cardBorderWidth,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'WINK WHEELIE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Material(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: const CircleBorder(),
                      child: IconButton(
                        key: const Key('menu_mute_button'),
                        tooltip: isAudioMuted
                            ? 'Nyalakan Musik & SFX'
                            : 'Bisukan Musik & SFX',
                        onPressed: onAudioTogglePressed,
                        icon: Icon(
                          isAudioMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: isAudioMuted
                              ? Colors.white54
                              : AppTheme.primary,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  blinkControlEnabled
                      ? 'Kamera AR aktif sebagai latar penuh! Kedipkan mata Anda untuk melompati rintangan.'
                      : 'Mode Ketuk Layar aktif tanpa kamera. Ketuk layar atau tekan Spasi untuk melompat.',
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.emoji_events_rounded,
                              color: AppTheme.warning,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Skor Tertinggi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$highScore',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile.adaptive(
                    key: const Key('blink_control_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Kontrol Kedipan Mata (AR)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    subtitle: Text(
                      blinkControlEnabled
                          ? (visionSession.hasLivePreview
                              ? 'Facecam full-screen aktif • Uji kedip: $blinkPulseCount kali'
                              : (visionSession.message ??
                                  'Menghubungkan kamera depan...'))
                          : 'Nonaktif • Facecam disembunyikan, main dengan ketuk layar',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Colors.white60,
                      ),
                    ),
                    value: blinkControlEnabled,
                    activeThumbColor: AppTheme.primary,
                    onChanged: onBlinkToggleChanged,
                  ),
                ),
                if (blinkControlEnabled) ...<Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Sensitivitas Kedipan',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(sensitivity * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: sensitivity,
                    min: 0.1,
                    max: 0.95,
                    activeColor: AppTheme.primary,
                    onChanged: onSensitivityChanged,
                  ),
                ],
                const SizedBox(height: 6),
                if (visionSession.permanentlyDenied &&
                    onOpenAppSettings != null) ...<Widget>[
                  OutlinedButton.icon(
                    key: const Key('open_camera_settings_button'),
                    onPressed: onOpenAppSettings,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.warning,
                      side: BorderSide(
                        color: AppTheme.warning.withValues(alpha: 0.6),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.settings_rounded, size: 18),
                    label: const Text('Buka Pengaturan Izin Kamera'),
                  ),
                  const SizedBox(height: 8),
                ],
                ElevatedButton.icon(
                  key: const Key('start_game_button'),
                  onPressed: onStartPressed,
                  icon: const Icon(Icons.play_arrow_rounded, size: 24),
                  label: const Text('MULAI BERMAIN'),
                ),
                const SizedBox(height: 10),
                InkWell(
                  key: const Key('privacy_policy_button'),
                  onTap: onOpenPrivacyPolicy,
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.verified_user_outlined,
                          size: 14,
                          color: AppTheme.accentGreen,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Privasi 100% di perangkat • Lihat Kebijakan Privasi',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
