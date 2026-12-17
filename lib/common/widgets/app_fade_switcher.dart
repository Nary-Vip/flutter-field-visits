import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class AppFadeSwitcher extends StatelessWidget {
  const AppFadeSwitcher({
    required this.child,
    this.duration = AppMotion.standard,
    super.key,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.duration(context, duration),
    switchInCurve: AppMotion.curve,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.center,
      children: [
        for (final outgoing in previous)
          IgnorePointer(child: ExcludeSemantics(child: outgoing)),
        ?current,
      ],
    ),
    child: child,
  );
}
