import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/theme/app_theme.dart';
import '../../common/widgets/app_action_bar.dart';
import '../../core/cubit/visits_cubit.dart';
import '../../core/sync/fake_visit_api.dart';
import '../../core/sync/sync_service.dart';
import '../../data/visit_repository.dart';
import 'log_visit_page.dart';
import 'widgets/sync_failure_menu.dart';
import 'widgets/visits_content.dart';
import 'widgets/visits_sync_banner.dart';

class VisitsPage extends StatefulWidget {
  const VisitsPage({
    required this.repository,
    required this.fakeApi,
    required this.syncService,
    super.key,
  });

  final VisitRepository repository;
  final FakeVisitApi fakeApi;
  final SyncService syncService;

  @override
  State<VisitsPage> createState() => _VisitsPageState();
}

class _VisitsPageState extends State<VisitsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: context.read<VisitsCubit>().refreshDay,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 24,
        actions: [SyncFailureMenu(fakeApi: widget.fakeApi)],
        title: const Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.neonGreen,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.fmd_good_outlined,
                  color: AppColors.ink,
                  size: 20,
                ),
              ),
            ),
            SizedBox(width: 10),
            Flexible(child: Text('Field Visits', style: AppTextStyles.title)),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                  child: Semantics(
                    header: true,
                    child: const Text(
                      "Today's visits",
                      style: AppTextStyles.pageTitle,
                    ),
                  ),
                ),
                VisitsSyncBanner(
                  onSyncNow: () => unawaited(
                    widget.syncService.requestSync(resetBackoff: true),
                  ),
                ),
                const Expanded(child: VisitsContent()),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppActionBar(
        fullWidth: false,
        child: FilledButton.icon(
          onPressed: _openForm,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Log a visit', textAlign: TextAlign.center),
        ),
      ),
    );
  }

  void _openForm() {
    final syncService = widget.syncService;
    final repository = widget.repository;
    final visitsCubit = context.read<VisitsCubit>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        allowSnapshotting: false,
        builder: (_) => LogVisitPage(
          repository: repository,
          onSaved: () {
            visitsCubit.refreshDay();
            unawaited(syncService.requestSync());
          },
        ),
      ),
    );
  }
}
