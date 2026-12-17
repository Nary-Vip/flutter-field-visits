import 'dart:async';

import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:field_visits/core/sync/fake_visit_api.dart';
import 'package:field_visits/core/sync/sync_service.dart';
import 'package:field_visits/core/sync/visit_api.dart';
import 'package:field_visits/data/database.dart';
import 'package:field_visits/data/visit_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late VisitRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    var now = DateTime(2026, 12, 17, 12);
    repository = VisitRepository(
      database,
      now: () {
        now = now.add(const Duration(seconds: 1));
        return now;
      },
    );
  });

  tearDown(() => database.close());

  Future<Visit> addVisit(String name) =>
      repository.addVisit(shopName: name, outcome: VisitOutcome.noOrder);

  test(
    'a failed send stays saved as Retrying and syncs on the timer',
    () async {
      final saved = await addVisit('Corner Shop');
      fakeAsync((time) {
        var shouldFail = true;
        final api = _RecordingApi((_) async {
          if (shouldFail) throw StateError('Offline');
        });
        final sync = SyncService(repository, api);

        _complete(time, sync.requestSync());
        final waiting = _complete(time, repository.getUnsyncedVisits()).single;
        expect(waiting.id, saved.id);
        expect(waiting.attempts, 1);
        expect(waiting.syncStatus, VisitSyncStatus.retrying);

        shouldFail = false;
        time.elapse(const Duration(seconds: 2));
        expect(api.sentIds, [saved.id, saved.id]);
        expect(_complete(time, repository.getUnsyncedVisits()), isEmpty);
        _complete(time, sync.dispose());
      });
      final synced =
          (await repository.watchVisitsForDay(saved.visitedAt).first).single;
      expect(synced.syncStatus, VisitSyncStatus.synced);
    },
  );

  test(
    'a lost response is retried without creating another endpoint record',
    () {
      fakeAsync((time) {
        final endpoint = FakeVisitApi(
          checkConnection: () async => true,
          latency: Duration.zero,
        );
        var dropReply = true;
        final api = _RecordingApi((visit) async {
          await endpoint.sendVisit(visit);
          if (dropReply) {
            dropReply = false;
            throw StateError('Response lost after storing the visit');
          }
        });
        final sync = SyncService(repository, api);
        final visit = _complete(time, addVisit('Corner Shop'));

        unawaited(sync.requestSync());
        time.elapse(Duration.zero);
        expect(endpoint.storedVisitCount, 1);
        expect(
          _complete(time, repository.getUnsyncedVisits()).single.attempts,
          1,
        );

        time.elapse(const Duration(seconds: 2));
        expect(api.sentIds, [visit.id, visit.id]);
        expect(endpoint.storedVisitCount, 1);
        expect(_complete(time, repository.getUnsyncedVisits()), isEmpty);
        _complete(time, sync.dispose());
      });
    },
  );

  test('simultaneous triggers do not send an in-flight visit twice', () async {
    final sending = Completer<void>();
    final response = Completer<void>();
    final api = _RecordingApi((_) {
      sending.complete();
      return response.future;
    });
    final sync = SyncService(repository, api);
    addTearDown(sync.dispose);
    final visit = await addVisit('Corner Shop');

    final first = sync.requestSync();
    await sending.future;
    final second = sync.requestSync();
    final third = sync.requestSync(resetBackoff: true);
    response.complete();
    await Future.wait([first, second, third]);

    expect(api.sentIds, [visit.id]);
    expect(await repository.getUnsyncedVisits(), isEmpty);
  });

  test(
    'a visit saved during a send is picked up by a follow-up pass',
    () async {
      final first = await addVisit('First shop');
      final sending = Completer<void>();
      final response = Completer<void>();
      final api = _RecordingApi((visit) async {
        if (visit.id == first.id) {
          sending.complete();
          await response.future;
        }
      });
      final sync = SyncService(repository, api);
      addTearDown(sync.dispose);

      final run = sync.requestSync();
      await sending.future;
      final second = await addVisit('Second shop');
      unawaited(sync.requestSync());
      response.complete();
      await run;

      expect(api.sentIds, [first.id, second.id]);
      expect(await repository.getUnsyncedVisits(), isEmpty);
    },
  );

  test('one failure does not block later visits in the same pass', () async {
    final first = await addVisit('First shop');
    final second = await addVisit('Second shop');
    final api = _RecordingApi((visit) async {
      if (visit.id == first.id) {
        throw StateError('Could not send the first visit');
      }
    });
    final sync = SyncService(repository, api);
    addTearDown(sync.dispose);

    await sync.requestSync();

    expect(api.sentIds, [first.id, second.id]);
    final failed = (await repository.getUnsyncedVisits()).single;
    expect(failed.id, first.id);
    expect(failed.attempts, 1);
  });

  test('a send that never replies times out and does not block the queue', () {
    fakeAsync((time) {
      final first = _complete(time, addVisit('First shop'));
      final second = _complete(time, addVisit('Second shop'));
      var neverReply = true;
      final api = _RecordingApi((visit) async {
        if (visit.id == first.id && neverReply) await Completer<void>().future;
      });
      final sync = SyncService(repository, api);

      unawaited(sync.requestSync());
      time.elapse(const Duration(seconds: 29));
      expect(api.sentIds, [first.id]);

      time.elapse(const Duration(seconds: 1));
      expect(api.sentIds, [first.id, second.id]);
      final pending = _complete(time, repository.getUnsyncedVisits()).single;
      expect(pending.id, first.id);
      expect(pending.attempts, 1);

      neverReply = false;
      time.elapse(const Duration(seconds: 2));
      expect(api.sentIds, [first.id, second.id, first.id]);
      expect(_complete(time, repository.getUnsyncedVisits()), isEmpty);
      _complete(time, sync.dispose());
    });
  });

  test(
    'backoff grows, caps at 60 seconds, and resets on demand and success',
    () {
      fakeAsync((time) {
        var shouldFail = true;
        final api = _RecordingApi((_) async {
          if (shouldFail) throw StateError('Offline');
        });
        final sync = SyncService(repository, api);
        _complete(time, addVisit('First shop'));
        _complete(time, sync.requestSync());

        void expectRetryAfter(int seconds) {
          final sent = api.sentIds.length;
          expect(time.nonPeriodicTimerCount, 1);
          time.elapse(
            Duration(seconds: seconds) - const Duration(milliseconds: 1),
          );
          expect(api.sentIds, hasLength(sent));
          time.elapse(const Duration(milliseconds: 1));
          expect(api.sentIds, hasLength(sent + 1));
        }

        for (final seconds in [2, 4, 8, 16, 32, 60, 60]) {
          expectRetryAfter(seconds);
        }

        _complete(time, sync.requestSync(resetBackoff: true));
        expectRetryAfter(2);
        expectRetryAfter(4);
        shouldFail = false;
        expectRetryAfter(8);
        expect(time.nonPeriodicTimerCount, 0);

        shouldFail = true;
        _complete(time, addVisit('Second shop'));
        _complete(time, sync.requestSync());
        expectRetryAfter(2);

        _complete(time, sync.dispose());
        expect(time.nonPeriodicTimerCount, 0);
        final attempts = api.sentIds.length;
        time.elapse(const Duration(minutes: 1));
        expect(api.sentIds, hasLength(attempts));
      });
    },
  );

  test(
    'pausing lets the current send finish and holds the remaining queue',
    () async {
      final first = await addVisit('First shop');
      final second = await addVisit('Second shop');
      final sending = Completer<void>();
      final response = Completer<void>();
      final api = _RecordingApi((visit) async {
        if (visit.id == first.id) {
          sending.complete();
          await response.future;
        }
      });
      final sync = SyncService(repository, api);
      addTearDown(sync.dispose);

      final run = sync.requestSync();
      await sending.future;
      sync.pause();
      response.complete();
      await run;
      expect(api.sentIds, [first.id]);

      await sync.resume();
      expect(api.sentIds, [first.id, second.id]);
      expect(await repository.getUnsyncedVisits(), isEmpty);
    },
  );
}

T _complete<T>(FakeAsync time, Future<T> future) {
  late T result;
  var completed = false;
  unawaited(
    future.then((value) {
      result = value;
      completed = true;
    }),
  );
  time.elapse(Duration.zero);
  expect(completed, isTrue);
  return result;
}

class _RecordingApi implements VisitApi {
  _RecordingApi(this._send);

  final Future<void> Function(Visit) _send;
  final sentIds = <String>[];

  @override
  Future<void> sendVisit(Visit visit) {
    sentIds.add(visit.id);
    return _send(visit);
  }
}
