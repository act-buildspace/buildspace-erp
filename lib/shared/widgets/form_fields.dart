import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// True when nothing but spaces has been typed.
bool isBlank(TextEditingController c) => c.text.trim().isEmpty;

/// The error shown under a required field once someone has tried to save.
/// [fix] says what to enter. Null while the field is filled in or while
/// [show] is false.
String? requiredError(TextEditingController c, bool show, String fix) =>
    show && isBlank(c) ? fix : null;

/// The app's text input: a label that gains a `*` when the field is
/// required, and the keyboard and filtering that suit what goes in it.
class FormTextField extends StatelessWidget {
  const FormTextField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.required = false,
    this.errorText,
    this.helperText,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.prefixText,
    this.textCapitalization = TextCapitalization.none,
    this.minLines,
    this.maxLines = 1,
    this.autocorrect = true,
    this.errorMaxLines,
  });

  /// A rupee amount: digits, a decimal point and commas.
  FormTextField.rupees({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.required = false,
    this.errorText,
    this.helperText,
  }) : hintText = null,
       keyboardType = const TextInputType.numberWithOptions(decimal: true),
       inputFormatters = [
         FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
       ],
       prefixText = '₹ ',
       textCapitalization = TextCapitalization.none,
       minLines = null,
       maxLines = 1,
       autocorrect = true,
       errorMaxLines = null;

  /// A number that may have a fraction, such as grams or a quantity.
  FormTextField.decimal({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.required = false,
    this.errorText,
    this.helperText,
  }) : hintText = null,
       keyboardType = const TextInputType.numberWithOptions(decimal: true),
       inputFormatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
       prefixText = null,
       textCapitalization = TextCapitalization.none,
       minLines = null,
       maxLines = 1,
       autocorrect = true,
       errorMaxLines = null;

  /// A whole number such as a count or the minutes of a duration.
  FormTextField.whole({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.required = false,
    this.errorText,
    this.helperText,
    this.errorMaxLines,
  }) : hintText = null,
       keyboardType = TextInputType.number,
       inputFormatters = [FilteringTextInputFormatter.digitsOnly],
       prefixText = null,
       textCapitalization = TextCapitalization.none,
       minLines = null,
       maxLines = 1,
       autocorrect = true;

  final TextEditingController controller;
  final String label;
  final VoidCallback? onChanged;
  final bool required;
  final String? errorText;
  final String? helperText;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final TextCapitalization textCapitalization;
  final int? minLines;
  final int maxLines;
  final bool autocorrect;
  final int? errorMaxLines;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    textCapitalization: textCapitalization,
    minLines: minLines,
    maxLines: maxLines,
    autocorrect: autocorrect,
    onChanged: (_) => onChanged?.call(),
    decoration: InputDecoration(
      labelText: required ? '$label *' : label,
      prefixText: prefixText,
      helperText: helperText,
      helperMaxLines: 2,
      hintText: hintText,
      errorText: errorText,
      errorMaxLines: errorMaxLines,
    ),
  );
}
