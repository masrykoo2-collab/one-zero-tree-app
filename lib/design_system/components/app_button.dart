import 'package:material_ui/material_ui.dart';

class AppButton extends StatelessWidget {
  const AppButton({required this.onPressed, required this.child, super.key});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FilledButton(onPressed: onPressed, child: child);
  }
}
