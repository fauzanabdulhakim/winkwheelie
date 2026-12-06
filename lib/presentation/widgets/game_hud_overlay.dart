import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// HUD ringkas & responsif di bagian atas layar selama permainan aktif.
///
/// Seluruh card skor, rekor, dan laju menggunakan warna border seragam tanpa ikon
/// agar tampilan bersih dan cepat dibaca.
class GameHudOverlay extends StatelessWidget {
  const GameHudOverlay({
    super.key,
    required this.score,
    required this.highScore,
    required this.speedMultiplier,
    required this.environmentLabel,
    required this.isAudioMuted,
    required this.onToggleMute,
    required this.onPausePressed,
  });

  final int score;
  final int highScore;
  final double speedMultiplier;
  final String environmentLabel;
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
                label: 'LAJU',
                value: '${speedMultiplier.toStringAsFixed(1)}x',
              ),
              _HudChip(
                label: 'SUASANA',
                value: environmentLabel,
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

class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.cardBorder,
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
              color: Colors.white,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
