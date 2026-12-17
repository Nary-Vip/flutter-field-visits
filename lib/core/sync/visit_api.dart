import '../../data/database.dart';

abstract interface class VisitApi {
  Future<void> sendVisit(Visit visit);
}
