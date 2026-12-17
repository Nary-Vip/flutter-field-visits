import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_motion.dart';
import '../../../common/theme/app_theme.dart';
import '../../../common/widgets/app_button.dart';
import '../../../core/cubit/visits_cubit.dart';
import '../../../core/cubit/visits_state.dart';

class VisitsSyncBanner extends StatelessWidget {
  const VisitsSyncBanner({required this.onSyncNow, super.key});

  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<VisitsCubit, VisitsState, int?>(
        selector: (state) => state.unsyncedCount,
        builder: (context, count) => AnimatedSize(
          duration: AppMotion.duration(context),
          curve: AppMotion.curve,
          alignment: Alignment.topCenter,
          child: _buildBanner(count),
        ),
      );

  Widget _buildBanner(int? count) {
    if (count == null || count == 0) return const SizedBox.shrink();

    final visits = count == 1 ? 'visit' : 'visits';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.paleGreen,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sync, size: 20, color: AppColors.focusGreen),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '$count $visits waiting to sync',
                      style: AppTextStyles.supporting,
                    ),
                  ),
                ],
              ),
              AppButton.text(label: 'Sync now', onPressed: onSyncNow),
            ],
          ),
        ),
      ),
    );
  }
}
