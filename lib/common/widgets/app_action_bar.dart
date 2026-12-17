import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppActionBar extends StatelessWidget {
  const AppActionBar({required this.child, this.fullWidth = true, super.key});

  final Widget child;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 552),
            child: SizedBox(
              width: double.infinity,
              child: fullWidth
                  ? child
                  : Align(
                      alignment: AlignmentDirectional.centerEnd,
                      heightFactor: 1,
                      child: child,
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}
