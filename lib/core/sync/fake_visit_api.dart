import '../../data/database.dart';
import 'visit_api.dart';

class FakeVisitApi implements VisitApi {
  FakeVisitApi({
    required this.checkConnection,
    this.latency = const Duration(milliseconds: 250),
  });

  final Future<bool> Function() checkConnection;
  final Duration latency;
  final Map<String, Visit> _storedVisits = {};

  bool simulateFailure = false;

  int get storedVisitCount => _storedVisits.length;

  @override
  Future<void> sendVisit(Visit visit) async {
    await Future<void>.delayed(latency);
    final connected = await checkConnection();
    if (!connected || simulateFailure) {
      throw StateError('The fake endpoint is unavailable.');
    }
    _storedVisits.putIfAbsent(visit.id, () => visit);
  }
}
