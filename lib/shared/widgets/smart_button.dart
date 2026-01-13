part of '../../app.dart';

class SmartButton extends StatelessWidget {
  const SmartButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.isFullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final bool isFullWidth;

  @override
  Widget build(BuildContext context) {
    final buttonChild = isLoading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label);

    final effectiveOnPressed = isLoading ? null : onPressed;

    final Widget button = isOutlined
        ? (icon == null
            ? OutlinedButton(
                onPressed: effectiveOnPressed,
                child: buttonChild,
              )
            : OutlinedButton.icon(
                onPressed: effectiveOnPressed,
                icon: Icon(icon),
                label: buttonChild,
              ))
        : (icon == null
            ? ElevatedButton(
                onPressed: effectiveOnPressed,
                child: buttonChild,
              )
            : ElevatedButton.icon(
                onPressed: effectiveOnPressed,
                icon: Icon(icon),
                label: buttonChild,
              ));

    if (!isFullWidth) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
