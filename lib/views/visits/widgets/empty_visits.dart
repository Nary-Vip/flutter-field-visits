import 'package:material_ui/material_ui.dart';

import '../../../common/theme/app_theme.dart';

class EmptyVisits extends StatelessWidget {
  const EmptyVisits({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.paleGreen,
              borderRadius: BorderRadius.all(Radius.circular(28)),
            ),
            child: Padding(
              padding: EdgeInsets.all(26),
              child: Icon(
                Icons.storefront_outlined,
                size: 36,
                color: AppColors.ink,
              ),
            ),
          ),
          SizedBox(height: 20),
          Text(
            'No visits yet',
            style: AppTextStyles.title,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
