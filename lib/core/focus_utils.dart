import 'package:flutter/material.dart';

/// Dismisses the keyboard when the user taps anywhere outside a text field.
void unfocusOnTapOutside(PointerDownEvent _) {
  FocusManager.instance.primaryFocus?.unfocus();
}

/// Pushes [route] after clearing focus.
///
/// A route remembers the field that was focused when it was pushed and
/// refocuses it on pop. Without this, returning from the transaction form
/// reopened the keyboard on the history search field and hid the bottom bar.
Future<T?> pushWithoutFocus<T extends Object?>(
  BuildContext context,
  Route<T> route,
) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context).push(route);
}
