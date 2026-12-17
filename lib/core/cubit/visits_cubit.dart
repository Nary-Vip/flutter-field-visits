import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/database.dart';
import '../../data/visit_repository.dart';
import '../log_error.dart';
import 'visits_state.dart';

class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit(this._repository, {this._now = DateTime.now})
    : super(const VisitsState()) {
    _countSubscription = _repository.watchUnsyncedCount().listen(
      (count) => emit(state.withUnsyncedCount(count)),
      onError: (Object error, StackTrace stackTrace) {
        logError('Could not count unsynced visits', error, stackTrace);
        emit(state.withUnsyncedCount(null));
      },
    );
    refreshDay();
  }

  final VisitRepository _repository;
  final DateTime Function() _now;
  late final StreamSubscription<int> _countSubscription;
  StreamSubscription<List<Visit>>? _visitsSubscription;
  ({DateTime start, DateTime end})? _day;

  void refreshDay() {
    final now = _now().toLocal();
    final midnight = DateTime(now.year, now.month, now.day);
    final day = (
      start: midnight.toUtc(),
      end: DateTime(now.year, now.month, now.day + 1).toUtc(),
    );
    if (_day == day && state.status != VisitsLoadStatus.error) return;

    _day = day;
    unawaited(_visitsSubscription?.cancel());
    emit(state.withVisits(VisitsLoadStatus.loading));
    _visitsSubscription = _repository
        .watchVisitsForDay(now)
        .listen(
          (visits) => emit(
            state.withVisits(VisitsLoadStatus.ready, List.unmodifiable(visits)),
          ),
          onError: (Object error, StackTrace stackTrace) {
            logError('Could not load visits', error, stackTrace);
            emit(state.withVisits(VisitsLoadStatus.error));
          },
        );
  }

  @override
  Future<void> close() async {
    await Future.wait([
      _countSubscription.cancel(),
      ?_visitsSubscription?.cancel(),
    ]);
    await super.close();
  }
}
