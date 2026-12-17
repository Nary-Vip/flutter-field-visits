import '../../../data/database.dart';

extension VisitOutcomeLabel on VisitOutcome {
  String get label => switch (this) {
    VisitOutcome.orderPlaced => 'Order placed',
    VisitOutcome.followUp => 'Follow-up',
    VisitOutcome.noOrder => 'No order',
    VisitOutcome.shopClosed => 'Shop closed',
  };
}
