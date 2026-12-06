import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// URL resmi Kebijakan Privasi publik (HTTPS) Wink Wheelie untuk Google Play Store.
const String kPrivacyPolicyUrl =
    'https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html';

/// Overlay pengungkapan privasi kamera (*Prominent Disclosure*) yang ditampilkan
/// sebelum aplikasi meminta izin kamera sistem Android untuk pertama kalinya.
class CameraDisclosureOverlay extends StatelessWidget {
  const CameraDisclosureOverlay({
    super.key,
    required this.onAcceptCamera,
    required this.onDeclineCamera,
    required this.onOpenPrivacyPolicy,
  });

  final VoidCallback onAcceptCamera;
  final VoidCallback onDeclineCamera;
  final VoidCallback onOpenPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                key: const Key('camera_disclosure_card'),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppTheme.cardBorder,
                    width: AppTheme.cardBorderWidth,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Row(
                      children: <Widget>[
                        Icon(
                          Icons.verified_user_rounded,
                          color: AppTheme.accentGreen,
                          size: 26,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Izin Kamera & Privasi AR',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Wink Wheelie menggunakan kamera depan untuk mendeteksi kedipan mata Anda sebagai tombol lompat AR.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _PrivacyPoint(
                            text:
                                '100% diproses lokal di memori perangkat (MediaPipe on-device).',
                          ),
                          SizedBox(height: 6),
                          _PrivacyPoint(
                            text:
                                'Tidak ada foto, video, atau data wajah yang direkam, disimpan, ataupun dikirim ke server.',
                          ),
                          SizedBox(height: 6),
                          _PrivacyPoint(
                            text:
                                'Tidak meminta mikrofon, lokasi, internet, atau iklan. Anda bisa beralih ke Mode Ketuk kapan saja.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      key: const Key('accept_camera_disclosure_button'),
                      onPressed: onAcceptCamera,
                      icon: const Icon(Icons.camera_front_rounded, size: 20),
                      label: const Text('AKTIFKAN KAMERA AR'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('decline_camera_disclosure_button'),
                      onPressed: onDeclineCamera,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.touch_app_rounded, size: 19),
                      label: const Text('Main Mode Ketuk (Tanpa Kamera)'),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      key: const Key('disclosure_privacy_policy_button'),
                      onPressed: onOpenPrivacyPolicy,
                      child: const Text(
                        'Baca Kebijakan Privasi Lengkap',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.primary,
                          decoration: TextDecoration.underline,
                        ),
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

/// Menampilkan dialog ringkasan Kebijakan Privasi lengkap di dalam aplikasi.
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
                'Wink Wheelie (com.zantech.winkwheelie) dirancang dengan prinsip privasi penuh di perangkat:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 10),
              _PrivacyPoint(
                text:
                    'Akses Kamera (CAMERA): Hanya digunakan secara real-time di RAM untuk menghitung skor kedipan mata melalui Google MediaPipe Face Landmarker on-device.',
              ),
              SizedBox(height: 6),
              _PrivacyPoint(
                text:
                    'Nol Pengumpulan Data: Tidak ada foto, video, landmark wajah, atau data biometrik yang disimpan ke penyimpanan lokal maupun dikirim ke server mana pun.',
              ),
              SizedBox(height: 6),
              _PrivacyPoint(
                text:
                    'Penyimpanan Lokal: Aplikasi hanya menyimpan skor tertinggi, sensitivitas kedipan, status audio mute, dan status persetujuan tampilan di memori perangkat (SharedPreferences).',
              ),
              SizedBox(height: 6),
              _PrivacyPoint(
                text:
                    'Tanpa Iklan & Pelacak: Tidak menggunakan iklan, Advertising ID, analitik pihak ketiga, mikrofon, ataupun koneksi internet.',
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
