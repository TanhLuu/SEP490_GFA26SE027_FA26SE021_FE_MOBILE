import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Labelled single-line text field. Labels stay visible (floating); hints never replace labels.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.validator,
    this.errorText,
    this.helper,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onFieldSubmitted,
    this.obscureText = false,
    this.suffix,
    this.maxLength,
    this.inputFormatters,
    this.enabled = true,
    this.autocorrect = false,
    this.textCapitalization = TextCapitalization.none,
    this.isRequired = false,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;

  /// Server-side error for this field; shown in place of the validator message.
  final String? errorText;
  final Widget? helper;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onFieldSubmitted;
  final bool obscureText;
  final Widget? suffix;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool autocorrect;
  final TextCapitalization textCapitalization;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: enabled ? autofillHints : null,
      onFieldSubmitted: onFieldSubmitted,
      obscureText: obscureText,
      enableSuggestions: !obscureText && autocorrect,
      autocorrect: autocorrect,
      textCapitalization: textCapitalization,
      enabled: enabled,
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ...?inputFormatters,
      ],
      decoration: InputDecoration(
        labelText: isRequired ? '$label *' : label,
        errorText: errorText,
        helper: helper,
        suffixIcon: suffix,
      ),
    );
  }
}

/// Password field with an accessible show/hide toggle (48px touch target).
class PasswordTextField extends StatefulWidget {
  const PasswordTextField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.validator,
    this.errorText,
    this.helper,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onFieldSubmitted,
    this.enabled = true,
    this.isRequired = true,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final String? errorText;
  final Widget? helper;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;
  final bool isRequired;

  @override
  State<PasswordTextField> createState() => _PasswordTextFieldState();
}

class _PasswordTextFieldState extends State<PasswordTextField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label.toLowerCase();
    return AppTextField(
      label: widget.label,
      controller: widget.controller,
      focusNode: widget.focusNode,
      validator: widget.validator,
      errorText: widget.errorText,
      helper: widget.helper,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onFieldSubmitted,
      obscureText: !_visible,
      enabled: widget.enabled,
      isRequired: widget.isRequired,
      maxLength: 128,
      suffix: IconButton(
        tooltip: _visible ? 'Ẩn $label' : 'Hiện $label',
        icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
        onPressed: () => setState(() => _visible = !_visible),
      ),
    );
  }
}
