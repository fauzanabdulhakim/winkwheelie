import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/player_profile.dart';

/// Komponen reusable untuk menampilkan satu baris progres Mission.
///
/// Saat [noteStyle] bernilai `true` (pada tampilan catatan Misi Aktif),
/// baris tampil bergaya catatan/checklist task tanpa ikon Material.
class MissionProgressTile extends StatelessWidget {
  const MissionProgressTile({
    super.key,
    required this.mission,
    this.showDescription = false,
    this.noteStyle = false,
  });

  final MissionProgress mission;
  final bool showDescription;
  final bool noteStyle;

  @override
  Widget build(BuildContext context) {
    final Color statusColor =
        mission.isCompleted ? AppTheme.accentGreen : AppTheme.primary;

    if (noteStyle) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Kotak centang checklist catatan task (murni Container, tanpa Icon)
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: mission.isCompleted
                    ? AppTheme.accentGreen
                    : const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: mission.isCompleted
                      ? AppTheme.accentGreen
                      : const Color(0xFF475569),
                  width: 1.8,
                ),
              ),
              child: mission.isCompleted
                  ? const Text(
                      '✓',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF052E16),
                        height: 1.0,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          mission.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: mission.isCompleted
                                ? AppTheme.accentGreen
                                : Colors.white,
                            decoration: mission.isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            decorationColor: AppTheme.accentGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        mission.isCompleted
                            ? 'SELESAI'
                            : '${mission.current}/${mission.target}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  if (showDescription) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      mission.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: mission.ratio,
                      backgroundColor: const Color(0xFF0F172A),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  mission.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: mission.isCompleted
                        ? AppTheme.accentGreen
                        : Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                mission.isCompleted
                    ? 'SELESAI'
                    : '${mission.current}/${mission.target}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 4,
              value: mission.ratio,
              backgroundColor: const Color(0xFF0F172A),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menampilkan halaman catatan daftar Misi Aktif bergaya task list solid (tanpa ikon & tanpa transparan).
Future<void> showMissionsDialog(
  BuildContext context, {
  required List<MissionProgress> missions,
}) {
  final int completedCount =
      missions.where((MissionProgress m) => m.isCompleted).length;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Misi Aktif',
    barrierColor: AppTheme.surfaceDark,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      return Material(
        key: const Key('missions_dialog'),
        color: AppTheme.surfaceDark,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF18243A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF334155),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Header catatan task solid dengan garis pembatas tegas
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                        decoration: const BoxDecoration(
                          color: Color(0xFF1E2D47),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(18),
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xFF334155),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    'Misi Aktif',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Catatan target yang perlu diselesaikan',
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF334155),
                                ),
                              ),
                              child: Text(
                                '$completedCount/${missions.length}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Daftar tugas scrollable di tengah agar header & tombol TUTUP selalu terlihat
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 6,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: List<Widget>.generate(missions.length,
                                (int index) {
                              final bool isLast = index == missions.length - 1;
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  MissionProgressTile(
                                    mission: missions[index],
                                    showDescription: true,
                                    noteStyle: true,
                                  ),
                                  if (!isLast)
                                    const Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: Color(0xFF283752),
                                    ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                      // Tombol tutup solid tetap terpin di bawah catatan
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                        child: ElevatedButton(
                          key: const Key('close_missions_dialog_button'),
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF273959),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'TUTUP',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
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
    },
  );
}
