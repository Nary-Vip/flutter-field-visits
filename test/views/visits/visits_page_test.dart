import 'dart:async';

import 'package:drift/native.dart';
import 'package:field_visits/data/database.dart';
import 'package:field_visits/data/visit_repository.dart';
import 'package:field_visits/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late VisitRepository repository;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 12, 17, 12);
    database = AppDatabase(NativeDatabase.memory());
    repository = VisitRepository(database, now: () => now);
  });

  tearDown(() => database.close());

  Future<void> openApp(WidgetTester tester) async {
    await tester.runAsync(() => repository.getUnsyncedVisits());
    await tester.pumpWidget(
      FieldVisitsApp(repository: repository, now: () => now),
    );
    await tester.pumpAndSettle();
  }

  _testVisits('opens to an empty visits screen', (tester) async {
    await openApp(tester);

    expect(find.text("Today's visits"), findsOneWidget);
    expect(find.text('No visits yet'), findsOneWidget);
  });

  _testVisits('requires a shop name and an outcome', (tester) async {
    await openApp(tester);
    await _openForm(tester);

    await tester.enterText(_shopField, '   ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);

    await tester.enterText(_shopField, 'Corner Shop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsNothing);
    expect(find.text('Choose an outcome'), findsOneWidget);

    await _chooseOutcome(tester);
    await tester.enterText(_shopField, '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsNothing);
    expect(await tester.runAsync(repository.getUnsyncedVisits), isEmpty);
  });

  _testVisits('shows errors beside overlong shop names and notes', (
    tester,
  ) async {
    await openApp(tester);
    await _openForm(tester);
    await _chooseOutcome(tester);
    await tester.enterText(_shopField, 'A' * 81);
    await tester.enterText(_noteField, 'a' * 501);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Use 80 characters or fewer'), findsOneWidget);
    expect(find.text('Use 500 characters or fewer'), findsOneWidget);
    expect(await tester.runAsync(repository.getUnsyncedVisits), isEmpty);
  });

  _testVisits('a saved visit appears on the list as Waiting', (tester) async {
    await openApp(tester);
    await _openForm(tester);
    await _fillForm(tester);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text("Today's visits"), findsOneWidget);
    expect(find.text('Corner Shop'), findsOneWidget);
    expect(find.text('Return next week'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
  });

  _testVisits('a failed save preserves the form and allows a retry', (
    tester,
  ) async {
    final failingRepository = _FailingVisitRepository(database);
    repository = failingRepository;
    await openApp(tester);
    await _openForm(tester);
    await _fillForm(tester);

    await tester.tap(find.text('Save'));
    await tester.pump();
    final save = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Saving…'),
    );
    expect(save.onPressed, isNull);
    failingRepository.pendingSave.completeError(
      StateError('Test write failure'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not save the visit. Try again.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(_shopField).controller!.text,
      'Corner Shop',
    );
    expect(
      tester.widget<TextFormField>(_noteField).controller!.text,
      'Return next week',
    );
    expect(find.text('Follow-up').hitTestable(), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNotNull,
    );
  });

  _testVisits('resuming on a new day shows that day’s visits', (tester) async {
    await tester.runAsync(() async {
      await repository.addVisit(
        shopName: 'First day',
        outcome: VisitOutcome.noOrder,
      );
      now = DateTime(2026, 12, 18, 12);
      await repository.addVisit(
        shopName: 'Second day',
        outcome: VisitOutcome.noOrder,
      );
      now = DateTime(2026, 12, 17, 12);
    });
    await openApp(tester);
    expect(find.text('First day'), findsOneWidget);
    expect(find.text('Second day'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = DateTime(2026, 12, 18, 12);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('First day'), findsNothing);
    expect(find.text('Second day'), findsOneWidget);
  });

  _testVisits('scrolls through 200 visits to the oldest row', (tester) async {
    await tester.runAsync(() async {
      final first = DateTime(2026, 12, 17, 8);
      for (var index = 1; index <= 200; index++) {
        now = first.add(Duration(minutes: index));
        await repository.addVisit(
          shopName: 'Shop $index',
          outcome: VisitOutcome.noOrder,
        );
      }
    });
    await openApp(tester);
    expect(find.text('Shop 200'), findsOneWidget);
    expect(find.text('Shop 1'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Shop 1'),
      480,
      scrollable: find.byType(Scrollable),
      maxScrolls: 100,
    );
    await tester.pumpAndSettle();
    expect(find.text('Shop 1').hitTestable(), findsOneWidget);
    expect(find.text('Shop 200'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

void _testVisits(String description, WidgetTesterCallback body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}

final _shopField = find.widgetWithText(TextFormField, 'Shop name');
final _noteField = find.widgetWithText(TextFormField, 'Note (optional)');

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Log a visit'));
  await tester.pumpAndSettle();
}

Future<void> _chooseOutcome(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<VisitOutcome>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Follow-up').last);
  await tester.pumpAndSettle();
}

Future<void> _fillForm(WidgetTester tester) async {
  await tester.enterText(_shopField, 'Corner Shop');
  await _chooseOutcome(tester);
  await tester.enterText(_noteField, 'Return next week');
}

class _FailingVisitRepository extends VisitRepository {
  _FailingVisitRepository(super.database);

  final pendingSave = Completer<Visit>();

  @override
  Future<Visit> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String? note,
  }) => pendingSave.future;
}
