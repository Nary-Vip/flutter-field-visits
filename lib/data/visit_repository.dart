import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/validators/visit_validators.dart';
import 'database.dart';

class VisitRepository {
  VisitRepository(this._database, {this._now = DateTime.now});

  final AppDatabase _database;
  final DateTime Function() _now;

  Future<Visit> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String? note,
  }) async {
    final trimmedName = shopName.trim();
    final shopError = validateShopName(trimmedName);
    if (shopError != null) throw ArgumentError(shopError);
    final noteError = validateNote(note);
    if (noteError != null) throw ArgumentError(noteError);

    return _database
        .into(_database.visits)
        .insertReturning(
          VisitsCompanion.insert(
            id: const Uuid().v4(),
            shopName: trimmedName,
            outcome: outcome,
            note: Value(note),
            visitedAt: _utcTimestamp(),
          ),
        );
  }

  Stream<List<Visit>> watchVisitsForDay(DateTime day) {
    final localDay = day.toLocal();
    final start = DateTime(localDay.year, localDay.month, localDay.day).toUtc();
    final end = DateTime(
      localDay.year,
      localDay.month,
      localDay.day + 1,
    ).toUtc();

    return (_database.select(_database.visits)
          ..where(
            (visit) =>
                visit.visitedAt.isBiggerOrEqualValue(start) &
                visit.visitedAt.isSmallerThanValue(end),
          )
          ..orderBy([(visit) => OrderingTerm.desc(visit.visitedAt)]))
        .watch();
  }

  Stream<int> watchUnsyncedCount() {
    final visits = _database.visits;
    final count = visits.id.count();
    final query = _database.selectOnly(visits)
      ..addColumns([count])
      ..where(visits.syncedAt.isNull());
    return query.watchSingle().map((row) => row.read(count) ?? 0).distinct();
  }

  Future<List<Visit>> getUnsyncedVisits() {
    return (_database.select(_database.visits)
          ..where((visit) => visit.syncedAt.isNull())
          ..orderBy([(visit) => OrderingTerm.asc(visit.visitedAt)]))
        .get();
  }

  Future<void> markSynced(String id) async {
    await (_database.update(_database.visits)
          ..where((visit) => visit.id.equals(id) & visit.syncedAt.isNull()))
        .write(VisitsCompanion(syncedAt: Value(_utcTimestamp())));
  }

  Future<void> recordFailedAttempt(String id) async {
    final visits = _database.visits;
    await (_database.update(
      visits,
    )..where((visit) => visit.id.equals(id) & visit.syncedAt.isNull())).write(
      VisitsCompanion.custom(attempts: visits.attempts + const Constant(1)),
    );
  }

  DateTime _utcTimestamp() => DateTime.fromMillisecondsSinceEpoch(
    _now().millisecondsSinceEpoch,
    isUtc: true,
  );
}
