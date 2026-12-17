import 'package:material_ui/material_ui.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  }) : _textOnly = false;

  const AppButton.text({
    required this.label,
    required this.onPressed,
    super.key,
  }) : icon = null,
       _textOnly = true;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool _textOnly;

  @override
  Widget build(BuildContext context) {
    if (_textOnly) return TextButton(onPressed: onPressed, child: Text(label));

    final leadingIcon = icon;
    return FilledButton(
      onPressed: onPressed,
      child: leadingIcon == null
          ? Text(label)
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(leadingIcon, size: 22),
                const SizedBox(width: 8),
                Flexible(child: Text(label)),
              ],
            ),
    );
  }
}
