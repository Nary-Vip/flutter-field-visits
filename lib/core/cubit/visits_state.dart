import '../../data/database.dart';

enum VisitsLoadStatus { loading, ready, error }

class VisitsState {
  const VisitsState({
    this.status = VisitsLoadStatus.loading,
    this.visits = const [],
    this.unsyncedCount,
  });

  final VisitsLoadStatus status;
  final List<Visit> visits;
  final int? unsyncedCount;

  VisitsState withVisits(
    VisitsLoadStatus status, [
    List<Visit> visits = const [],
  ]) {
    return VisitsState(
      status: status,
      visits: visits,
      unsyncedCount: unsyncedCount,
    );
  }

  VisitsState withUnsyncedCount(int? count) =>
      VisitsState(status: status, visits: visits, unsyncedCount: count);
}
