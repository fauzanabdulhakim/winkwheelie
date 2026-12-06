import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// URL resmi Kebijakan Privasi publik (HTTPS) Wink Wheelie untuk Google Play Store.
const String kPrivacyPolicyUrl =
    'https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html';

/// Menampilkan dialog ringkasan Kebijakan Privasi aplikasi offline di dalam perangkat.
Future<void> showPrivacyPolicyDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        key: const Key('privacy_policy_dialog'),
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(
            color: AppTheme.cardBorder,
            width: AppTheme.cardBorderWidth,
          ),
        ),
        title: const Row(
          children: <Widget>[
            Icon(
              Icons.privacy_tip_rounded,
              color: AppTheme.accentGreen,
              size: 22,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kebijakan Privasi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Wink Wheelie (com.zantech.winkwheelie) berjalan 100% offline dengan privasi penuh di perangkat:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 10),
              _PrivacyPoint(
                text:
                    'Nol Pengumpulan Data: Tidak mengumpulkan data pribadi, lokasi, kamera, maupun mikrofon.',
              ),
              SizedBox(height: 6),
              _PrivacyPoint(
                text:
                    'Penyimpanan Lokal: Hanya menyimpan skor tertinggi, progres Stage & Mission, dan status audio mute di memori perangkat (SharedPreferences).',
              ),
              SizedBox(height: 6),
              _PrivacyPoint(
                text:
                    'Tanpa Iklan & Pelacak: Tidak menggunakan iklan, Advertising ID, analitik pihak ketiga, ataupun koneksi internet.',
              ),
              SizedBox(height: 12),
              Text(
                'Tautan Kebijakan Privasi Resmi:',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 4),
              SelectableText(
                kPrivacyPolicyUrl,
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('close_privacy_dialog_button'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'TUTUP',
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _PrivacyPoint extends StatelessWidget {
  const _PrivacyPoint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(
            Icons.check_circle_rounded,
            size: 14,
            color: AppTheme.accentGreen,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white70,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
