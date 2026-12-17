import 'dart:async';

import '../../data/database.dart';
import '../../data/visit_repository.dart';
import '../log_error.dart';
import 'visit_api.dart';

class SyncService {
  SyncService(this._repository, this._api);

  static const _initialRetry = Duration(seconds: 2);
  static const _maxRetry = Duration(seconds: 60);
  static const _sendTimeout = Duration(seconds: 30);

  final VisitRepository _repository;
  final VisitApi _api;

  Future<void>? _activeRun;
  Timer? _retryTimer;
  Duration _nextRetry = _initialRetry;
  bool _runAgain = false;
  bool _paused = false;
  bool _disposed = false;

  Future<void> requestSync({bool resetBackoff = false}) {
    if (_disposed) return Future.value();
    if (resetBackoff) _nextRetry = _initialRetry;
    if (_paused) return Future.value();

    _cancelRetry();
    final activeRun = _activeRun;
    if (activeRun != null) {
      _runAgain = true;
      return activeRun;
    }
    return _activeRun = Future<void>.microtask(_drainQueue);
  }

  void pause() {
    _paused = true;
    _runAgain = false;
    _cancelRetry();
  }

  Future<void> resume() {
    _paused = false;
    return requestSync();
  }

  Future<void> dispose() async {
    _disposed = true;
    pause();
    await _activeRun;
  }

  Future<void> _drainQueue() async {
    try {
      while (!_paused && !_disposed) {
        _runAgain = false;
        final failed = await _sendPendingVisits();
        if (_paused || _disposed) break;
        if (_runAgain) continue;

        if (!failed) {
          _nextRetry = _initialRetry;
        } else {
          _scheduleRetry();
        }
        break;
      }
    } finally {
      _activeRun = null;
    }
  }

  Future<bool> _sendPendingVisits() async {
    final List<Visit> visits;
    try {
      visits = await _repository.getUnsyncedVisits();
    } catch (error, stackTrace) {
      logError('Could not read unsynced visits', error, stackTrace);
      return true;
    }

    var failed = false;
    for (final visit in visits) {
      if (_paused || _disposed) break;
      try {
        if (!await _sendVisit(visit)) failed = true;
      } catch (error, stackTrace) {
        logError('Could not save the sync result', error, stackTrace);
        failed = true;
      }
    }
    return failed;
  }

  Future<bool> _sendVisit(Visit visit) async {
    try {
      await _api.sendVisit(visit).timeout(_sendTimeout);
    } catch (error) {
      logError('Could not send visit ${visit.id}', error);
      await _repository.recordFailedAttempt(visit.id);
      return false;
    }
    await _repository.markSynced(visit.id);
    return true;
  }

  void _scheduleRetry() {
    final delay = _nextRetry;
    _retryTimer = Timer(delay, () => unawaited(requestSync()));
    final doubled = delay * 2;
    _nextRetry = doubled > _maxRetry ? _maxRetry : doubled;
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }
}
