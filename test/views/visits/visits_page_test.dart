import 'dart:async';

import 'package:drift/native.dart';
import 'package:field_visits/core/sync/fake_visit_api.dart';
import 'package:field_visits/data/database.dart';
import 'package:field_visits/data/visit_repository.dart';
import 'package:field_visits/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late VisitRepository repository;
  late FakeVisitApi fakeApi;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 12, 17, 12);
    database = AppDatabase(NativeDatabase.memory());
    repository = VisitRepository(database, now: () => now);
    fakeApi = FakeVisitApi(
      checkConnection: () async => true,
      latency: _testLatency,
    );
  });

  tearDown(() => database.close());

  Future<void> openApp(
    WidgetTester tester, {
    Stream<bool> connectionChanges = const Stream.empty(),
  }) async {
    await tester.runAsync(() => repository.getUnsyncedVisits());
    await tester.pumpWidget(
      FieldVisitsApp(
        repository: repository,
        fakeApi: fakeApi,
        connectionChanges: connectionChanges,
        now: () => now,
      ),
    );
    await tester.pumpAndSettle();
  }

  _testVisits('opens to an empty visits screen', (tester) async {
    await openApp(tester);

    expect(find.text("Today's visits"), findsOneWidget);
    expect(find.text('No visits yet'), findsOneWidget);
  });

  _testVisits('long visit details fit a narrow screen with aligned gutters', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.runAsync(
      () => repository.addVisit(
        shopName: 'West Market Corner Shop and General Store',
        outcome: VisitOutcome.followUp,
        note: 'Bring the updated catalogue and check which items to reorder.',
      ),
    );
    await openApp(tester);

    final card = tester.getRect(find.byType(Card));
    final button = tester.getRect(
      find.widgetWithText(FilledButton, 'Log a visit'),
    );
    expect(card.left, closeTo(320 - card.right, 0.1));
    expect(button.right, closeTo(card.right, 0.1));
    expect(button.width, lessThanOrEqualTo(card.width));
    expect(tester.takeException(), isNull);
  });

  _testVisits('Try again reloads the visit list after a query error', (
    tester,
  ) async {
    final failingRepository = _FirstVisitQueryFails(database);
    repository = failingRepository;
    await tester.runAsync(
      () => repository.addVisit(
        shopName: 'Corner Shop',
        outcome: VisitOutcome.followUp,
      ),
    );
    await openApp(tester);

    expect(failingRepository.watchCalls, 1);
    expect(find.text('Could not load visits.'), findsOneWidget);
    expect(find.text('Corner Shop'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(failingRepository.watchCalls, 2);
    expect(find.text('Corner Shop'), findsOneWidget);
    expect(find.text('Could not load visits.'), findsNothing);
    expect(find.text('Try again'), findsNothing);
  });

  _testVisits('a count error hides the sync banner until the count recovers', (
    tester,
  ) async {
    final counts = StreamController<int>();
    addTearDown(counts.close);
    repository = _ControlledPendingCountRepository(database, counts.stream);
    await tester.runAsync(
      () => repository.addVisit(
        shopName: 'Corner Shop',
        outcome: VisitOutcome.noOrder,
      ),
    );
    await openApp(tester);

    counts.add(2);
    await tester.pumpAndSettle();
    expect(find.text('2 visits waiting to sync'), findsOneWidget);

    counts.addError(StateError('Test pending-count failure'));
    await tester.pumpAndSettle();
    expect(find.text('2 visits waiting to sync'), findsNothing);
    expect(find.text('Sync now'), findsNothing);
    expect(find.text('Corner Shop'), findsOneWidget);
    expect(find.text('Could not load visits.'), findsNothing);

    counts.add(1);
    await tester.pumpAndSettle();
    expect(find.text('1 visit waiting to sync'), findsOneWidget);
    expect(find.text('Sync now'), findsOneWidget);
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

  _testVisits('a field error clears once that field is corrected', (
    tester,
  ) async {
    await openApp(tester);
    await _openForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);

    await tester.enterText(_shopField, 'Corner Shop');
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsNothing);
    expect(find.text('Choose an outcome'), findsOneWidget);

    await _chooseOutcome(tester);
    expect(find.text('Choose an outcome'), findsNothing);
  });

  _testVisits('Save stays above the keyboard while typing', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openApp(tester);
    await _openForm(tester);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.getRect(save).bottom, lessThanOrEqualTo(720 - 300));
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  _testVisits('the landscape keyboard leaves the typed field visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openApp(tester);
    await _openForm(tester);

    tester.view.viewInsets = const FakeViewPadding(bottom: 225);
    await tester.showKeyboard(_shopField);
    await tester.pumpAndSettle();

    final field = tester.getRect(
      find.descendant(of: _shopField, matching: find.byType(EditableText)),
    );
    expect(field.bottom, lessThanOrEqualTo(360 - 225));
    expect(_shopField.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    fakeApi = FakeVisitApi(
      checkConnection: () async => true,
      latency: const Duration(seconds: 3),
    );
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

  _testVisits('a visit saved after midnight appears without leaving the app', (
    tester,
  ) async {
    now = DateTime(2026, 12, 17, 23, 58);
    await openApp(tester);

    now = DateTime(2026, 12, 18, 0, 2);
    await _openForm(tester);
    await _fillForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Corner Shop'), findsOneWidget);
    expect(find.text('No visits yet'), findsNothing);
  });

  _testVisits('the failure switch and Sync now update the saved row', (
    tester,
  ) async {
    await openApp(tester);
    await _toggleFailure(tester);
    expect(fakeApi.simulateFailure, isTrue);
    await _openForm(tester);
    await _fillForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.pump(_testLatency);
    expect(find.text('Retrying'), findsOneWidget);
    expect(find.text('1 visit waiting to sync'), findsOneWidget);

    await _toggleFailure(tester);
    expect(fakeApi.simulateFailure, isFalse);
    await tester.tap(find.text('Sync now'));
    await tester.pump();
    await tester.pump(_testLatency);
    expect(find.text('Synced'), findsOneWidget);
    expect(find.text('Sync now'), findsNothing);
  });

  _testVisits(
    'the banner counts earlier visits and reconnecting retries them',
    (tester) async {
      var online = false;
      final connections = StreamController<bool>();
      addTearDown(connections.close);
      fakeApi = FakeVisitApi(
        checkConnection: () async => online,
        latency: _testLatency,
      );
      await tester.runAsync(() async {
        now = DateTime(2026, 12, 16, 12);
        await repository.addVisit(
          shopName: 'Earlier shop',
          outcome: VisitOutcome.noOrder,
        );
        now = DateTime(2026, 12, 17, 12);
        await repository.addVisit(
          shopName: 'Today’s shop',
          outcome: VisitOutcome.noOrder,
        );
      });
      await openApp(tester, connectionChanges: connections.stream);
      expect(find.text('Earlier shop'), findsNothing);
      expect(find.text('2 visits waiting to sync'), findsOneWidget);
      await tester.pump(_testLatency);
      await tester.pump(_testLatency);
      expect(find.text('Retrying'), findsOneWidget);

      online = true;
      connections.add(true);
      await tester.pump();
      await tester.pump(_testLatency);
      expect(find.text('1 visit waiting to sync'), findsOneWidget);
      await tester.pump(_testLatency);
      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('Sync now'), findsNothing);
    },
  );

  _testVisits('scrolls to the oldest of 200 visits during sync', (
    tester,
  ) async {
    fakeApi = FakeVisitApi(
      checkConnection: () async => true,
      latency: const Duration(milliseconds: 50),
    );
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
    final syncedBeforeScrolling = fakeApi.storedVisitCount;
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
    expect(fakeApi.storedVisitCount, greaterThan(syncedBeforeScrolling));
    expect(fakeApi.storedVisitCount, lessThan(200));
    expect(tester.takeException(), isNull);
  });
}

void _testVisits(String description, WidgetTesterCallback body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      // A send already in flight can finish after the widget tree is disposed.
      await tester.pump(const Duration(seconds: 4));
    }
  });
}

const _testLatency = Duration(milliseconds: 700);

final _shopField = find.widgetWithText(TextFormField, 'Shop name');
final _noteField = find.widgetWithText(TextFormField, 'Note (optional)');

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Log a visit'));
  await tester.pumpAndSettle();
}

Future<void> _toggleFailure(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Sync options'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Simulate failure'));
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

class _FirstVisitQueryFails extends VisitRepository {
  _FirstVisitQueryFails(super.database);

  int watchCalls = 0;

  @override
  Stream<List<Visit>> watchVisitsForDay(DateTime day) {
    watchCalls++;
    if (watchCalls == 1) {
      return Stream.error(StateError('Test visit query failure'));
    }
    return super.watchVisitsForDay(day);
  }
}

class _ControlledPendingCountRepository extends VisitRepository {
  _ControlledPendingCountRepository(super.database, this.counts);

  final Stream<int> counts;

  @override
  Stream<int> watchUnsyncedCount() => counts;
}
