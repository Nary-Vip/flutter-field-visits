import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_theme.dart';
import '../../../common/widgets/app_button.dart';
import '../../../common/widgets/app_fade_switcher.dart';
import '../../../core/cubit/visits_cubit.dart';
import '../../../core/cubit/visits_state.dart';
import 'empty_visits.dart';
import 'visit_row.dart';

class VisitsContent extends StatelessWidget {
  const VisitsContent({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<VisitsCubit, VisitsState>(
    buildWhen: (before, after) =>
        before.status != after.status || before.visits != after.visits,
    builder: (context, state) =>
        AppFadeSwitcher(child: _buildContent(context, state)),
  );

  Widget _buildContent(BuildContext context, VisitsState state) =>
      switch (state.status) {
        VisitsLoadStatus.loading => const Center(
          key: ValueKey(VisitsLoadStatus.loading),
          child: CircularProgressIndicator(semanticsLabel: 'Loading visits'),
        ),
        VisitsLoadStatus.error => Center(
          key: const ValueKey(VisitsLoadStatus.error),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load visits.', style: AppTextStyles.body),
                AppButton.text(
                  onPressed: context.read<VisitsCubit>().refreshDay,
                  label: 'Try again',
                ),
              ],
            ),
          ),
        ),
        VisitsLoadStatus.ready when state.visits.isEmpty => const EmptyVisits(),
        VisitsLoadStatus.ready => ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          itemCount: state.visits.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final visit = state.visits[index];
            return VisitRow(key: ValueKey(visit.id), visit: visit);
          },
        ),
      };
}
