import 'package:material_ui/material_ui.dart';

import 'flow_button.dart';

/// The app's main button is the unified FlowButton.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FlowButton(
      label: label,
      icon: icon,
      isLoading: isLoading,
      onPressed: onPressed,
    );
  }
}
