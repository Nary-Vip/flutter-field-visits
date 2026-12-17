import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'common/theme/app_theme.dart';
import 'core/cubit/visits_cubit.dart';
import 'core/log_error.dart';
import 'core/sync/fake_visit_api.dart';
import 'core/sync/sync_service.dart';
import 'data/database.dart';
import 'data/visit_repository.dart';
import 'views/visits/visits_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final connectivity = Connectivity();
  runApp(
    FieldVisitsApp(
      repository: VisitRepository(AppDatabase()),
      fakeApi: FakeVisitApi(
        checkConnection: () async =>
            _hasConnection(await connectivity.checkConnectivity()),
      ),
      connectionChanges: connectivity.onConnectivityChanged.map(_hasConnection),
    ),
  );
}

bool _hasConnection(List<ConnectivityResult> results) =>
    results.any((result) => result != ConnectivityResult.none);

class FieldVisitsApp extends StatefulWidget {
  const FieldVisitsApp({
    required this.repository,
    required this.fakeApi,
    this.connectionChanges = const Stream.empty(),
    this.now = DateTime.now,
    super.key,
  });

  final VisitRepository repository;
  final FakeVisitApi fakeApi;
  final Stream<bool> connectionChanges;
  final DateTime Function() now;

  @override
  State<FieldVisitsApp> createState() => _FieldVisitsAppState();
}

class _FieldVisitsAppState extends State<FieldVisitsApp> {
  late final SyncService _sync;
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<bool> _connections;
  bool? _wasConnected;

  @override
  void initState() {
    super.initState();
    _sync = SyncService(widget.repository, widget.fakeApi);
    _connections = widget.connectionChanges.listen(
      _onConnectionChanged,
      onError: (Object error, StackTrace stackTrace) =>
          logError('Connectivity updates failed', error, stackTrace),
    );
    _lifecycle = AppLifecycleListener(
      onHide: _sync.pause,
      onPause: _sync.pause,
      onResume: () {
        unawaited(_sync.resume());
        unawaited(_refreshConnection());
      },
    );
    unawaited(_refreshConnection());
    unawaited(_sync.requestSync());
  }

  Future<void> _refreshConnection() async {
    final previous = _wasConnected;
    try {
      final connected = await widget.fakeApi.checkConnection();
      if (mounted && _wasConnected == previous) _onConnectionChanged(connected);
    } catch (error, stackTrace) {
      logError('Could not check connectivity', error, stackTrace);
    }
  }

  void _onConnectionChanged(bool connected) {
    final regained = _wasConnected == false && connected;
    _wasConnected = connected;
    if (regained) unawaited(_sync.requestSync(resetBackoff: true));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_connections.cancel());
    unawaited(_sync.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: BlocProvider(
        create: (_) => VisitsCubit(widget.repository, now: widget.now),
        child: VisitsPage(
          repository: widget.repository,
          fakeApi: widget.fakeApi,
          syncService: _sync,
        ),
      ),
    );
  }
}
