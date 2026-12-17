import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_theme.dart';
import '../../../data/database.dart';
import 'outcome_label.dart';
import 'visit_status_badge.dart';

class VisitRow extends StatelessWidget {
  const VisitRow({required this.visit, super.key});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(visit.visitedAt.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final note = visit.note;

    return Card.outlined(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(visit.shopName, style: AppTextStyles.visitTitle),
            if (note != null && note.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(note, style: AppTextStyles.body),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  '${visit.outcome.label} · $time',
                  style: AppTextStyles.supporting,
                ),
                VisitStatusBadge(status: visit.syncStatus),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
