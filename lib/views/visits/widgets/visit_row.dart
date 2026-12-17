import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_theme.dart';
import '../../../data/database.dart';
import 'outcome_label.dart';

class VisitRow extends StatelessWidget {
  const VisitRow({required this.visit, super.key});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(visit.visitedAt.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final (icon, label, badgeColor) = switch (visit.syncStatus) {
      VisitSyncStatus.waiting => (
        Icons.schedule,
        'Waiting',
        AppColors.paleGreen,
      ),
      VisitSyncStatus.retrying => (
        Icons.sync_problem,
        'Retrying',
        AppColors.surface,
      ),
      VisitSyncStatus.synced => (
        Icons.check_circle_outline,
        'Synced',
        AppColors.neonGreen,
      ),
    };
    final note = visit.note;

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Text(visit.shopName, style: AppTextStyles.title),
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: const BorderRadius.all(Radius.circular(99)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 14, color: AppColors.ink),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(label, style: AppTextStyles.status),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${visit.outcome.label} · $time',
              style: AppTextStyles.supporting,
            ),
            if (note != null && note.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(note, style: AppTextStyles.body),
            ],
          ],
        ),
      ),
    );
  }
}
