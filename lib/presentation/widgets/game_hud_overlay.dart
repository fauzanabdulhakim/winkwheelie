import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/skill_state.dart';

/// HUD ringkas & responsif di bagian atas layar selama Run berlangsung.
class GameHudOverlay extends StatelessWidget {
  const GameHudOverlay({
    super.key,
    required this.score,
    required this.highScore,
    required this.speedMultiplier,
    required this.stageNumber,
    required this.comboMultiplier,
    required this.isAudioMuted,
    required this.onToggleMute,
    required this.onPausePressed,
  });

  final int score;
  final int highScore;
  final double speedMultiplier;
  final int stageNumber;
  final int comboMultiplier;
  final bool isAudioMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onPausePressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _HudChip(
                label: 'SKOR',
                value: '$score',
                highlight: true,
              ),
              _HudChip(
                label: 'REKOR',
                value: '$highScore',
              ),
              _HudChip(
                label: 'STAGE',
                value: 'S$stageNumber',
              ),
              _HudChip(
                label: 'LAJU',
                value: '${speedMultiplier.toStringAsFixed(1)}x',
              ),
              if (comboMultiplier > 1)
                _HudChip(
                  label: 'KOMBO',
                  value: 'x$comboMultiplier',
                  accentColor: const Color(0xFFFACC15),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppTheme.cardDark,
          shape: const CircleBorder(
            side: BorderSide(
              color: AppTheme.cardBorder,
              width: AppTheme.cardBorderWidth,
            ),
          ),
          child: IconButton(
            key: const Key('hud_mute_button'),
            tooltip: isAudioMuted ? 'Nyalakan Audio' : 'Bisukan Audio',
            onPressed: onToggleMute,
            icon: Icon(
              isAudioMuted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              color: isAudioMuted ? Colors.white54 : AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: AppTheme.cardDark,
          shape: const CircleBorder(
            side: BorderSide(
              color: AppTheme.cardBorder,
              width: AppTheme.cardBorderWidth,
            ),
          ),
          child: IconButton(
            key: const Key('pause_button'),
            tooltip: 'Jeda Permainan',
            onPressed: onPausePressed,
            icon: const Icon(Icons.pause_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// Bilah tombol ikon Skill (Wheelie Dash & Energy Shield) tanpa teks label.
///
/// Saat siap: gambar ikon tampil jelas/terang dengan border penuh.
/// Saat cooldown: gambar ikon redup dan border progress mengisi sekeliling ikon.
class SkillHudBar extends StatelessWidget {
  const SkillHudBar({
    super.key,
    required this.skillsListenable,
    required this.onDashPressed,
    required this.onShieldPressed,
  });

  final ValueListenable<SkillLoadoutState> skillsListenable;
  final VoidCallback onDashPressed;
  final VoidCallback onShieldPressed;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SkillLoadoutState>(
      valueListenable: skillsListenable,
      builder: (BuildContext context, SkillLoadoutState skills, _) {
        final double dashDurationRatio = skills.dashDurationTotal > 0
            ? (skills.dashActiveRemaining / skills.dashDurationTotal)
                .clamp(0.0, 1.0)
            : 0.0;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _SkillIconButton(
              key: const Key('skill_dash_button'),
              assetPath: 'assets/images/${AssetPaths.skillIconDash}',
              semanticLabel: 'Wheelie Dash',
              isReady: skills.isDashReady,
              isActive: skills.isDashing,
              borderProgress:
                  skills.isDashing ? dashDurationRatio : skills.dashReadyProgress,
              accentColor: const Color(0xFF38BDF8),
              onPressed: onDashPressed,
            ),
            const SizedBox(width: 18),
            _SkillIconButton(
              key: const Key('skill_shield_button'),
              assetPath: 'assets/images/${AssetPaths.skillIconShield}',
              semanticLabel: 'Energy Shield',
              isReady: skills.isShieldReady,
              isActive: skills.shieldActive,
              borderProgress:
                  skills.shieldActive ? 1.0 : skills.shieldReadyProgress,
              accentColor: const Color(0xFF4ADE80),
              onPressed: onShieldPressed,
            ),
          ],
        );
      },
    );
  }
}

class _SkillIconButton extends StatelessWidget {
  const _SkillIconButton({
    super.key,
    required this.assetPath,
    required this.semanticLabel,
    required this.isReady,
    required this.isActive,
    required this.borderProgress,
    required this.accentColor,
    required this.onPressed,
  });

  final String assetPath;
  final String semanticLabel;
  final bool isReady;
  final bool isActive;
  final double borderProgress;
  final Color accentColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool bright = isReady || isActive;

    return Semantics(
      button: true,
      enabled: isReady,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: isReady ? onPressed : null,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _SkillCooldownBorderPainter(
                progress: borderProgress,
                accentColor: accentColor,
                trackColor: const Color(0xFF334155),
                strokeWidth: isActive ? 4.5 : 3.6,
                isActive: isActive,
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? const Color(0xFF1E3A5F)
                        : (isReady
                            ? const Color(0xFF152238)
                            : const Color(0xFF0E1726)),
                  ),
                  child: Center(
                    child: Opacity(
                      opacity: bright ? 1.0 : 0.34,
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Image.asset(
                          assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Melukis border progress melingkar di sekeliling ikon Skill untuk durasi cooldown / aktif.
class _SkillCooldownBorderPainter extends CustomPainter {
  const _SkillCooldownBorderPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.strokeWidth,
    required this.isActive,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;
  final double strokeWidth;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    final double radius = (min(size.width, size.height) - strokeWidth) * 0.5;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final double clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0.0) {
      return;
    }

    final Paint progressPaint = Paint()
      ..color = isActive ? Colors.white : accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      arcRect,
      -pi * 0.5,
      clamped * 2 * pi,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_SkillCooldownBorderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isActive != isActive ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.label,
    required this.value,
    this.highlight = false,
    this.accentColor,
  });

  final String label;
  final String value;
  final bool highlight;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor ?? AppTheme.cardBorder,
          width: AppTheme.cardBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: Colors.white60,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: highlight ? 17 : 15,
              fontWeight: FontWeight.w900,
              color: accentColor ?? Colors.white,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
