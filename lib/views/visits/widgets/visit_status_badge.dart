import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_motion.dart';
import '../../../common/theme/app_theme.dart';
import '../../../common/widgets/app_fade_switcher.dart';
import '../../../data/database.dart';

class VisitStatusBadge extends StatelessWidget {
  const VisitStatusBadge({required this.status, super.key});

  final VisitSyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, label, fill) = switch (status) {
      VisitSyncStatus.waiting => (
        Icons.schedule,
        'Waiting',
        AppColors.paleGreen,
      ),
      VisitSyncStatus.retrying => (
        Icons.sync_problem,
        'Retrying',
        AppColors.white,
      ),
      VisitSyncStatus.synced => (
        Icons.check_circle_outline,
        'Synced',
        AppColors.neonGreen,
      ),
    };

    return AppFadeSwitcher(
      duration: AppMotion.quick,
      child: DecoratedBox(
        key: ValueKey(status),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(
            color: status == VisitSyncStatus.retrying
                ? AppColors.border
                : Colors.transparent,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(100)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.ink),
              const SizedBox(width: 5),
              Flexible(child: Text(label, style: AppTextStyles.status)),
            ],
          ),
        ),
      ),
    );
  }
}
