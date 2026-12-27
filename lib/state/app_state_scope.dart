import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'No AppStateScope found in context');
    return scope!.notifier!;
  }
}

class AppColors {
  static const Color receivable = Color(0xFF0E9F6E);
  static const Color debt = Color(0xFFE02424);
  static const Color warning = Color(0xFFD97706);
}
