import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Ahmed's rule: leaving any open page takes two back presses.
/// First press shows «دوس تاني للخروج»; a second press within
/// two seconds leaves the page (or exits the app at the root).
class DoubleBackExit extends StatefulWidget {
  const DoubleBackExit({super.key, required this.child});

  final Widget child;

  @override
  State<DoubleBackExit> createState() => _DoubleBackExitState();
}

class _DoubleBackExitState extends State<DoubleBackExit> {
  DateTime? _lastBackPress;

  void _onBackPressed() {
    final now = DateTime.now();
    final last = _lastBackPress;
    if (last != null && now.difference(last) <= const Duration(seconds: 2)) {
      _lastBackPress = null;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        SystemNavigator.pop();
      }
      return;
    }
    _lastBackPress = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('دوس تاني للخروج'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBackPressed();
      },
      child: widget.child,
    );
  }
}
