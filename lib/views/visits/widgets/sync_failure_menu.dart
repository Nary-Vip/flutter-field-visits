import 'package:material_ui/material_ui.dart';

import '../../../core/sync/fake_visit_api.dart';

class SyncFailureMenu extends StatefulWidget {
  const SyncFailureMenu({required this.fakeApi, super.key});

  final FakeVisitApi fakeApi;

  @override
  State<SyncFailureMenu> createState() => _SyncFailureMenuState();
}

class _SyncFailureMenuState extends State<SyncFailureMenu> {
  final _menu = MenuController();

  @override
  Widget build(BuildContext context) => MenuAnchor(
    controller: _menu,
    menuChildren: [
      SizedBox(
        width: 240,
        child: SwitchListTile(
          title: const Text('Simulate failure'),
          value: widget.fakeApi.simulateFailure,
          onChanged: (value) {
            setState(() => widget.fakeApi.simulateFailure = value);
            _menu.close();
          },
        ),
      ),
    ],
    builder: (context, controller, child) => IconButton(
      tooltip: 'Sync options',
      icon: const Icon(Icons.more_vert),
      onPressed: () =>
          controller.isOpen ? controller.close() : controller.open(),
    ),
  );
}
