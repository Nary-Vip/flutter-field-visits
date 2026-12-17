import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

enum VisitOutcome { orderPlaced, followUp, noOrder, shopClosed }

enum VisitSyncStatus { synced, waiting, retrying }

extension VisitStatus on Visit {
  VisitSyncStatus get syncStatus {
    if (syncedAt != null) return VisitSyncStatus.synced;
    return attempts == 0 ? VisitSyncStatus.waiting : VisitSyncStatus.retrying;
  }
}

class Visits extends Table {
  TextColumn get id => text()();
  TextColumn get shopName => text()();
  TextColumn get outcome => textEnum<VisitOutcome>()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get visitedAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Visits])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'field_visits'));

  @override
  int get schemaVersion => 1;
}
