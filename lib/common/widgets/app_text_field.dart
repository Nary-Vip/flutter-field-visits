import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    required this.controller,
    this.validator,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.minLines = 1,
    this.maxLines = 1,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    enabled: enabled,
    textCapitalization: textCapitalization,
    minLines: minLines,
    maxLines: maxLines,
    style: AppTextStyles.body,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: minLines > 1,
    ),
  );
}
