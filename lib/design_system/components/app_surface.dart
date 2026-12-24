import 'package:material_ui/material_ui.dart';

import 'glass_surface.dart';

class AppSurface extends StatelessWidget {
  const AppSurface({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: glassDecoration(),
      child: child,
    );
  }
}
