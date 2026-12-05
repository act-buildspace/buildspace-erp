import 'package:flutter/material.dart';

/// Shows [message] in a snack bar, replacing any one already showing.
void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
