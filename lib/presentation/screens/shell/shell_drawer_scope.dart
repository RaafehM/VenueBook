import 'package:flutter/widgets.dart';

/// Provides access to the shell scaffold's drawer when rendered in compact mode.
class ShellDrawerScope extends InheritedWidget {
  const ShellDrawerScope({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  final VoidCallback openDrawer;

  static ShellDrawerScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShellDrawerScope>();
  }

  @override
  bool updateShouldNotify(covariant ShellDrawerScope oldWidget) {
    return openDrawer != oldWidget.openDrawer;
  }
}

