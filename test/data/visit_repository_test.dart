import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:field_visits/data/database.dart';
import 'package:field_visits/data/visit_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'addVisit rejects blank and overlong shop names without saving',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = VisitRepository(database);

      await expectLater(
        repository.addVisit(shopName: '   ', outcome: VisitOutcome.noOrder),
        throwsArgumentError,
      );
      await expectLater(
        repository.addVisit(shopName: 'A' * 81, outcome: VisitOutcome.noOrder),
        throwsArgumentError,
      );

      expect(await repository.getUnsyncedVisits(), isEmpty);
    },
  );

  test('addVisit rejects an overlong note without saving', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = VisitRepository(database);

    await expectLater(
      repository.addVisit(
        shopName: 'Corner Shop',
        outcome: VisitOutcome.noOrder,
        note: 'a' * 501,
      ),
      throwsArgumentError,
    );

    expect(await repository.getUnsyncedVisits(), isEmpty);
  });

  test('a saved visit survives closing and reopening SQLite', () async {
    final directory = await Directory.systemTemp.createTemp('field_visits_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File.fromUri(directory.uri.resolve('visits.sqlite'));
    final now = DateTime(2026, 12, 17, 9, 30);

    final database = AppDatabase(NativeDatabase(file));
    final repository = VisitRepository(database, now: () => now);
    final Visit saved;
    try {
      saved = await repository.addVisit(
        shopName: '  Corner shop  ',
        outcome: VisitOutcome.orderPlaced,
        note: 'Order confirmed',
      );
    } finally {
      await database.close();
    }

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final restored = (await VisitRepository(
      reopened,
    ).getUnsyncedVisits()).single;

    expect(restored.id, saved.id);
    expect(restored.shopName, 'Corner shop');
    expect(restored.outcome, VisitOutcome.orderPlaced);
    expect(restored.note, 'Order confirmed');
    expect(restored.visitedAt, now.toUtc());
    expect(restored.visitedAt.isUtc, isTrue);
    expect(restored.syncedAt, isNull);
    expect(restored.attempts, 0);
    expect(restored.syncStatus, VisitSyncStatus.waiting);
  });

  test('the local day includes its midnight and excludes the next', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final start = DateTime(2026, 12, 17);
    final next = DateTime(2026, 12, 18);
    const tick = Duration(milliseconds: 1);
    var now = start.subtract(tick);
    final repository = VisitRepository(database, now: () => now);

    await repository.addVisit(
      shopName: 'Previous day',
      outcome: VisitOutcome.noOrder,
    );
    now = start;
    final first = await repository.addVisit(
      shopName: 'At midnight',
      outcome: VisitOutcome.followUp,
    );
    now = start.add(tick);
    final second = await repository.addVisit(
      shopName: 'After midnight',
      outcome: VisitOutcome.noOrder,
    );
    now = next.subtract(tick);
    final last = await repository.addVisit(
      shopName: 'Before next midnight',
      outcome: VisitOutcome.shopClosed,
    );
    now = next;
    final tomorrow = await repository.addVisit(
      shopName: 'Next midnight',
      outcome: VisitOutcome.orderPlaced,
    );

    expect(await repository.watchVisitsForDay(start).first, [
      last,
      second,
      first,
    ]);
    expect(await repository.watchVisitsForDay(next).first, [tomorrow]);
  });

  test('the pending count watches all days and drops after sync', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    var now = DateTime(2026, 12, 16, 12);
    final repository = VisitRepository(database, now: () => now);
    final older = await repository.addVisit(
      shopName: 'Older shop',
      outcome: VisitOutcome.followUp,
    );
    now = DateTime(2026, 12, 17, 12);
    final newer = await repository.addVisit(
      shopName: 'Newer shop',
      outcome: VisitOutcome.noOrder,
    );

    final counts = StreamIterator(repository.watchUnsyncedCount());
    addTearDown(counts.cancel);
    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 2);
    expect(await repository.getUnsyncedVisits(), [older, newer]);

    await repository.recordFailedAttempt(older.id);
    final pending = await repository.getUnsyncedVisits();
    expect(pending.map((visit) => visit.id), [older.id, newer.id]);
    expect(pending.first.attempts, 1);
    expect(pending.first.syncStatus, VisitSyncStatus.retrying);
    expect(await repository.watchUnsyncedCount().first, 2);

    await repository.markSynced(older.id);
    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 1);
    expect(await repository.getUnsyncedVisits(), [newer]);
    final synced =
        (await repository.watchVisitsForDay(older.visitedAt).first).single;
    expect(synced.syncedAt, now.toUtc());
    expect(synced.syncStatus, VisitSyncStatus.synced);
  });
}
