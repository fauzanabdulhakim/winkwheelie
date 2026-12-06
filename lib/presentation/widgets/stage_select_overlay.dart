import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/stage_definition.dart';

/// Layar Pilih Stage yang muncul setelah pengguna klik `MULAI BERMAIN` di Lobi
/// dan sebelum gameplay dimulai.
class StageSelectOverlay extends StatelessWidget {
  const StageSelectOverlay({
    super.key,
    required this.highestUnlockedStage,
    required this.selectedStage,
    required this.onStageSelected,
    required this.onConfirmStart,
    required this.onBackToLobby,
  });

  final int highestUnlockedStage;
  final int selectedStage;
  final ValueChanged<int> onStageSelected;
  final VoidCallback onConfirmStart;
  final VoidCallback onBackToLobby;

  @override
  Widget build(BuildContext context) {
    final StageDefinition activeStage = StageCatalog.byNumber(selectedStage);

    return Positioned.fill(
      key: const Key('stage_select_overlay'),
      child: ColoredBox(
        color: AppTheme.surfaceDark.withValues(alpha: 0.96),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Material(
                          color: const Color(0xFF18243A),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: IconButton(
                            key: const Key('stage_select_back_button'),
                            tooltip: 'Kembali ke Lobi',
                            onPressed: onBackToLobby,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'PILIH STAGE',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Pilih lintasan sebelum memulai balapan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: ListView.separated(
                        itemCount: StageCatalog.stages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final StageDefinition stage =
                              StageCatalog.stages[index];
                          final bool unlocked =
                              stage.number <= highestUnlockedStage;
                          final bool selected = stage.number == selectedStage;
                          return _StageCard(
                            key: Key('stage_option_${stage.number}'),
                            stage: stage,
                            unlocked: unlocked,
                            selected: selected,
                            onTap: unlocked
                                ? () => onStageSelected(stage.number)
                                : null,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      key: const Key('confirm_start_stage_button'),
                      onPressed: onConfirmStart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.secondary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        'MULAI STAGE ${activeStage.number}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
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

class _StageCard extends StatelessWidget {
  const _StageCard({
    super.key,
    required this.stage,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final StageDefinition stage;
  final bool unlocked;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color borderColor = selected
        ? AppTheme.primary
        : (unlocked ? Colors.white24 : Colors.white10);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.primary.withValues(alpha: 0.16)
                : const Color(0xFF18243A)
                    .withValues(alpha: unlocked ? 1.0 : 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : 1.2,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primary
                      : Colors.white.withValues(alpha: unlocked ? 0.10 : 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: unlocked
                    ? Text(
                        'S${stage.number}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: selected ? AppTheme.surfaceDark : Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.lock_rounded,
                        color: Colors.white38,
                        size: 20,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            stage.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: unlocked ? Colors.white : Colors.white54,
                            ),
                          ),
                        ),
                        if (stage.scoreBonusMultiplier > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.warning.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'x${stage.scoreBonusMultiplier} SKOR',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.warning,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      unlocked
                          ? stage.subtitle
                          : 'Buka dengan mencapai skor ${stage.unlockScoreThreshold}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: unlocked ? Colors.white70 : Colors.white38,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
