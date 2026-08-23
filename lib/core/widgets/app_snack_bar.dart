import 'package:flutter/material.dart';

/// One snack bar helper, so success and failure never look alike by accident.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  SnackBarAction? action,
}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? scheme.error : null,
        action: action,
        duration: Duration(seconds: isError ? 5 : 3),
      ),
    );
}
