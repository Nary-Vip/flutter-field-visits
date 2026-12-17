import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppActionBar extends StatelessWidget {
  const AppActionBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 552),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}
