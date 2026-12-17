import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    required this.label,
    required this.options,
    required this.labelFor,
    required this.onChanged,
    this.initialValue,
    this.validator,
    super.key,
  });

  final String label;
  final List<T> options;
  final String Function(T) labelFor;
  final ValueChanged<T?>? onChanged;
  final T? initialValue;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: initialValue,
    decoration: InputDecoration(labelText: label),
    style: AppTextStyles.body,
    isExpanded: true,
    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.ink),
    dropdownColor: AppColors.white,
    borderRadius: const BorderRadius.all(Radius.circular(16)),
    items: [
      for (final option in options)
        DropdownMenuItem(value: option, child: Text(labelFor(option))),
    ],
    onChanged: onChanged,
    validator: validator,
  );
}
