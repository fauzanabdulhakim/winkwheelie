import 'package:material_ui/material_ui.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/repositories/vision_tracking_repository.dart';

/// Lobi / Menu Utama full-screen bergaya game mobile profesional dengan warna
/// solid bersih (tanpa gradasi).
///
/// Menyesuaikan tata letak secara responsif untuk layar portrait, landscape
/// pendek, maupun tablet, dengan showcase karakter pesepeda, rekor skor,
/// kontrol kedipan mata/ketuk layar, kalibrasi sensitivitas, dan tautan privasi.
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

  bool get _hasLiveArBackdrop =>
      blinkControlEnabled && visionSession.hasLivePreview;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('lobby_full_screen'),
      child: ColoredBox(
        // Latar belakang lobi warna solid penuh (tanpa gradasi)
        color: _hasLiveArBackdrop
            ? AppTheme.surfaceDark.withValues(alpha: 0.78)
            : AppTheme.surfaceDark,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isLandscape =
                  constraints.maxWidth > constraints.maxHeight &&
                      constraints.maxWidth >= 540;
              final bool isShortScreen = constraints.maxHeight < 520;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      isShortScreen ? 8 : 14,
                      18,
                      isShortScreen ? 6 : 10,
                    ),
                    child: _buildTopBar(),
                  ),
                  Expanded(
                    child: isLandscape
                        ? _buildLandscapeBody(isShortScreen: isShortScreen)
                        : _buildPortraitBody(
                            maxHeight: constraints.maxHeight,
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        // Badge rekor skor bergaya HUD lobi game
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF18243A),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppTheme.warning.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.warning,
                  size: 18,
                ),
                const SizedBox(width: 7),
                const Text(
                  'REKOR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    '$highScore',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _LobbyIconButton(
          buttonKey: const Key('menu_mute_button'),
          tooltip: isAudioMuted
              ? 'Nyalakan Musik & SFX'
              : 'Bisukan Musik & SFX',
          onPressed: onAudioTogglePressed,
          icon: isAudioMuted
              ? Icons.volume_off_rounded
              : Icons.volume_up_rounded,
          iconColor: isAudioMuted ? Colors.white54 : AppTheme.primary,
        ),
      ],
    );
  }

  Widget _buildPortraitBody({required double maxHeight}) {
    final bool compact = maxHeight < 680;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bodyConstraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            compact ? 4 : 12,
            20,
            compact ? 14 : 20,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (bodyConstraints.maxHeight - (compact ? 18 : 32))
                  .clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeroShowcase(
                  spriteSize: compact ? 108 : 144,
                  compact: compact,
                ),
                SizedBox(height: compact ? 16 : 22),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _buildActionAndControls(compact: compact),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLandscapeBody({required bool isShortScreen}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Kolom kiri: Showcase judul & karakter pesepeda
        Expanded(
          flex: 5,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 12, 14),
              child: _buildHeroShowcase(
                spriteSize: isShortScreen ? 90 : 128,
                compact: isShortScreen,
              ),
            ),
          ),
        ),
        // Kolom kanan: Tombol mulai & pengaturan kontrol
        Expanded(
          flex: 6,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 6, 22, 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _buildActionAndControls(compact: isShortScreen),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroShowcase({
    required double spriteSize,
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Aset karakter pesepeda tampil langsung tanpa bingkai/card lingkaran
        Image.asset(
          'assets/images/${AssetPaths.cyclistJump}',
          key: const Key('lobby_hero_sprite'),
          width: spriteSize,
          height: spriteSize,
          fit: BoxFit.contain,
          errorBuilder: (
            BuildContext context,
            Object error,
            StackTrace? stackTrace,
          ) {
            return Icon(
              Icons.pedal_bike_rounded,
              size: spriteSize * 0.65,
              color: AppTheme.primary,
            );
          },
        ),
        SizedBox(height: compact ? 10 : 16),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(
              fontSize: compact ? 28 : 36,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              height: 1.05,
              shadows: <Shadow>[
                Shadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            children: const <InlineSpan>[
              TextSpan(
                text: 'WINK ',
                style: TextStyle(color: Colors.white),
              ),
              TextSpan(
                text: 'WHEELIE',
                style: TextStyle(color: AppTheme.secondary),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 6 : 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Text(
            blinkControlEnabled
                ? 'Kedipkan mata Anda secara real-time untuk melakukan lompat wheelie dan melewati rintangan!'
                : 'Mode Ketuk Layar aktif tanpa kamera. Ketuk layar atau tekan Spasi untuk melompat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 12 : 13.5,
              color: Colors.white70,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionAndControls({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Tombol CTA Utama warna solid tegas (tanpa gradasi)
        ElevatedButton.icon(
          key: const Key('start_game_button'),
          onPressed: onStartPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.secondary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: EdgeInsets.symmetric(
              horizontal: 24,
              vertical: compact ? 13 : 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 28),
          label: Text(
            'MULAI BERMAIN',
            style: TextStyle(
              fontSize: compact ? 15.5 : 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        // Panel kontrol terpadu warna solid lembut
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 10 : 14,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF18243A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile.adaptive(
                  key: const Key('blink_control_switch'),
                  contentPadding: EdgeInsets.zero,
                  dense: compact,
                  title: const Text(
                    'Kedipan Mata',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  value: blinkControlEnabled,
                  activeThumbColor: AppTheme.primary,
                  onChanged: onBlinkToggleChanged,
                ),
              ),
              if (blinkControlEnabled) ...<Widget>[
                Divider(
                  height: compact ? 10 : 14,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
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
                        fontWeight: FontWeight.w800,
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
              if (visionSession.permanentlyDenied &&
                  onOpenAppSettings != null) ...<Widget>[
                const SizedBox(height: 6),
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
              ],
            ],
          ),
        ),
        SizedBox(height: compact ? 8 : 12),
        InkWell(
          key: const Key('privacy_policy_button'),
          onTap: onOpenPrivacyPolicy,
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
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
    );
  }
}

class _LobbyIconButton extends StatelessWidget {
  const _LobbyIconButton({
    required this.buttonKey,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    required this.iconColor,
  });

  final Key buttonKey;
  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF18243A),
      shape: CircleBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }
}
