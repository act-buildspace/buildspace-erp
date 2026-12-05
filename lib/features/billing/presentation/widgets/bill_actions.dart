import 'package:flutter/material.dart';

import '../../../../shared/widgets/feedback.dart';
import '../../domain/bill_repository.dart';

/// Runs a bill action and tells the person how it went. [action] returns the
/// message to show, or null to stay quiet; a [BillFailure] becomes its message.
Future<void> runBillAction(
  BuildContext context,
  Future<String?> Function() action,
) async {
  String? message;
  try {
    message = await action();
  } on BillFailure catch (e) {
    message = e.message;
  }
  if (message != null && context.mounted) showMessage(context, message);
}
