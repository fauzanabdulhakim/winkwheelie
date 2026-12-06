import 'package:material_ui/material_ui.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_theme.dart';

/// Lobi / Menu Utama full-screen bergaya game mobile modern (100% mode ketuk layar).
///
/// Pojok kiri atas menampilkan Rekor; pojok kanan atas menyusun vertikal tombol Audio
/// dan tombol Misi Aktif tepat di bawahnya. Tombol `MULAI BERMAIN` tampil bersih tanpa ikon
/// dan membawa pengguna ke layar Pilih Stage sebelum permainan dimulai.
class StartMenuOverlay extends StatelessWidget {
  const StartMenuOverlay({
    super.key,
    required this.highScore,
    required this.isAudioMuted,
    required this.completedMissionsCount,
    required this.totalMissionsCount,
    required this.onStartPressed,
    required this.onAudioTogglePressed,
    required this.onMissionsPressed,
    this.onOpenPrivacyPolicy,
  });

  final int highScore;
  final bool isAudioMuted;
  final int completedMissionsCount;
  final int totalMissionsCount;
  final VoidCallback onStartPressed;
  final VoidCallback onAudioTogglePressed;
  final VoidCallback onMissionsPressed;
  final VoidCallback? onOpenPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('lobby_full_screen'),
      child: ColoredBox(
        color: AppTheme.surfaceDark,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isLandscape =
                  constraints.maxWidth > constraints.maxHeight &&
                      constraints.maxWidth >= 540;
              final bool isShortScreen = constraints.maxHeight < 520;

              return Stack(
                children: <Widget>[
                  // Konten utama lobi di tengah (responsif portrait & landscape)
                  Positioned.fill(
                    child: isLandscape
                        ? _buildLandscapeBody(isShortScreen: isShortScreen)
                        : _buildPortraitBody(maxHeight: constraints.maxHeight),
                  ),
                  // Bar atas: Badge Rekor di kiri, tombol Audio + tombol Misi di kanan (vertikal)
                  Positioned(
                    top: isShortScreen ? 8 : 14,
                    left: 18,
                    right: 18,
                    child: _buildTopControls(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopControls() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        // Badge rekor skor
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
        // Kolom kanan atas: Tombol Audio, lalu tombol Misi Aktif tepat di bawahnya
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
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
            const SizedBox(height: 10),
            _LobbyMissionButton(
              buttonKey: const Key('menu_missions_button'),
              completedCount: completedMissionsCount,
              totalCount: totalMissionsCount,
              onPressed: onMissionsPressed,
            ),
          ],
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
            24,
            compact ? 76 : 92,
            24,
            compact ? 18 : 24,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (bodyConstraints.maxHeight - (compact ? 94 : 116))
                  .clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeroShowcase(
                  spriteSize: compact ? 124 : 156,
                  compact: compact,
                ),
                SizedBox(height: compact ? 18 : 24),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: _buildPrimaryAction(compact: compact),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        isShortScreen ? 56 : 68,
        84,
        isShortScreen ? 12 : 18,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Center(
              child: SingleChildScrollView(
                child: _buildHeroShowcase(
                  spriteSize: isShortScreen ? 96 : 134,
                  compact: isShortScreen,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 5,
            child: Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: _buildPrimaryAction(compact: isShortScreen),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroShowcase({
    required double spriteSize,
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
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
        SizedBox(height: compact ? 12 : 18),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(
              fontSize: compact ? 30 : 38,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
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
        SizedBox(height: compact ? 8 : 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            'Ketuk layar untuk melompat & lompat ganda, lalu pakai Skill Dash & Shield untuk menaklukkan setiap Stage!',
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

  Widget _buildPrimaryAction({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Tombol CTA Utama bersih TANPA ikon
        ElevatedButton(
          key: const Key('start_game_button'),
          onPressed: onStartPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.secondary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: EdgeInsets.symmetric(
              horizontal: 24,
              vertical: compact ? 14 : 17,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Text(
            'MULAI BERMAIN',
            style: TextStyle(
              fontSize: compact ? 15.5 : 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
        ),
        if (onOpenPrivacyPolicy != null) ...<Widget>[
          SizedBox(height: compact ? 10 : 14),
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
                      'Privasi 100% offline • Lihat Kebijakan Privasi',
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

class _LobbyMissionButton extends StatelessWidget {
  const _LobbyMissionButton({
    required this.buttonKey,
    required this.completedCount,
    required this.totalCount,
    required this.onPressed,
  });

  final Key buttonKey;
  final int completedCount;
  final int totalCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        _LobbyIconButton(
          buttonKey: buttonKey,
          tooltip: 'Misi Aktif ($completedCount/$totalCount)',
          onPressed: onPressed,
          icon: Icons.flag_rounded,
          iconColor: completedCount >= totalCount && totalCount > 0
              ? AppTheme.accentGreen
              : AppTheme.warning,
        ),
        if (totalCount > 0)
          Positioned(
            right: -2,
            bottom: -2,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppTheme.warning.withValues(alpha: 0.7),
                  ),
                ),
                child: Text(
                  '$completedCount/$totalCount',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
