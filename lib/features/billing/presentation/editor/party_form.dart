import 'package:flutter/material.dart';

import '../../../../shared/widgets/form_fields.dart';
import '../../domain/contact_check.dart';
import 'editor_fields.dart';

/// Name, address and phone or email of one party on the bill. All required.
class PartyForm extends StatelessWidget {
  const PartyForm({
    super.key,
    required this.fields,
    required this.showErrors,
    required this.onChanged,
  });

  final PartyFields fields;
  final bool showErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FormTextField(
        controller: fields.name,
        label: 'Name or institution',
        required: true,
        textCapitalization: TextCapitalization.words,
        onChanged: onChanged,
        errorText: requiredError(
          fields.name,
          showErrors,
          'Enter who the bill is for.',
        ),
      ),
      const SizedBox(height: 12),
      FormTextField(
        controller: fields.address,
        label: 'Address',
        required: true,
        textCapitalization: TextCapitalization.words,
        minLines: 1,
        maxLines: 3,
        onChanged: onChanged,
        errorText: requiredError(
          fields.address,
          showErrors,
          'Enter the address.',
        ),
      ),
      const SizedBox(height: 12),
      FormTextField(
        controller: fields.contact,
        label: 'Phone or email',
        required: true,
        hintText: '98765 43210 or name@example.com',
        // Letters, digits and @ are all on this keyboard.
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        onChanged: onChanged,
        errorText: showErrors
            ? ContactCheck.problem(fields.contact.text)
            : null,
      ),
    ],
  );
}
