import 'package:flutter/widgets.dart';

import 'state/app_state.dart';

/// مشاركة حالة التطبيق مع كل الشاشات.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope مش موجود فوق الشاشة');
    return scope!.notifier!;
  }
}
