import 'package:flutter/material.dart';

import '../../../../shared/widgets/form_fields.dart';

/// Hours, minutes and (for work timed to the second) seconds, side by side.
/// Each box is required; 0 is a valid entry.
class DurationFields extends StatelessWidget {
  const DurationFields({
    super.key,
    required this.hours,
    required this.minutes,
    this.seconds,
    required this.showErrors,
    required this.onChanged,
  });

  final TextEditingController hours;
  final TextEditingController minutes;

  /// Null when the time is only counted to the minute.
  final TextEditingController? seconds;
  final bool showErrors;
  final VoidCallback onChanged;

  Widget _part(TextEditingController c, String label, {bool upTo59 = false}) {
    final over = upTo59 && (int.tryParse(c.text.trim()) ?? 0) > 59;
    return Expanded(
      child: FormTextField.whole(
        controller: c,
        label: label,
        required: true,
        onChanged: onChanged,
        errorMaxLines: 2,
        errorText: over
            ? 'Use 0 to 59.'
            : requiredError(c, showErrors, 'Enter 0 if none.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _part(hours, 'Hours'),
      const SizedBox(width: 12),
      _part(minutes, 'Minutes', upTo59: true),
      if (seconds != null) ...[
        const SizedBox(width: 12),
        _part(seconds!, 'Seconds', upTo59: true),
      ],
    ],
  );
}
