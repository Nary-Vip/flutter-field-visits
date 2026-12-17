import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class AppEntrance extends StatelessWidget {
  const AppEntrance({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context);
    if (duration == Duration.zero) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: AppMotion.curve,
      child: child,
      builder: (context, progress, child) => Transform.translate(
        offset: Offset(0, 8 * (1 - progress)),
        child: Opacity(opacity: progress, child: child),
      ),
    );
  }
}
