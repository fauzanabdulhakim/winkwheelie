import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Menu jeda permainan dengan kontrol audio & navigasi cepat.
class PauseMenuOverlay extends StatelessWidget {
  const PauseMenuOverlay({
    super.key,
    required this.isAudioMuted,
    required this.onAudioTogglePressed,
    required this.onResumePressed,
    required this.onRestartPressed,
    required this.onMenuPressed,
  });

  final bool isAudioMuted;
  final VoidCallback onAudioTogglePressed;
  final VoidCallback onResumePressed;
  final VoidCallback onRestartPressed;
  final VoidCallback onMenuPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppTheme.cardBorder,
                    width: AppTheme.cardBorderWidth,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'PERMAINAN DIJEDA',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Musik Latar & Efek Suara',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        value: !isAudioMuted,
                        activeThumbColor: AppTheme.primary,
                        onChanged: (_) => onAudioTogglePressed(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      key: const Key('resume_game_button'),
                      onPressed: onResumePressed,
                      child: const Text('LANJUTKAN'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      key: const Key('pause_restart_button'),
                      onPressed: onRestartPressed,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('ULANGI'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onMenuPressed,
                      child: const Text(
                        'Kembali ke Menu Utama',
                        style: TextStyle(color: Colors.white60),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
