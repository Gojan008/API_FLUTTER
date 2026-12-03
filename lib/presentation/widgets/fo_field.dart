import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// ─────────────────────────────────────────────────────────────
// Campo de texto estándar de Fresas del Oriente.
// No usa isDense; contentPadding definido en el tema global.
// ─────────────────────────────────────────────────────────────
class FoTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? suffixText;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function()? onTap;
  final bool readOnly;
  final bool obscureText;
  final int maxLines;
  final int? maxLength;
  final String? initialValue;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;
  final bool autofocus;

  const FoTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.suffixText,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.obscureText = false,
    this.maxLines = 1,
    this.maxLength,
    this.initialValue,
    this.focusNode,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      focusNode: focusNode,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      maxLines: maxLines,
      maxLength: maxLength,
      readOnly: readOnly,
      autofocus: autofocus,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onTap: onTap,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
        suffixIcon: suffixIcon,
        suffixText: suffixText,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Dropdown estándar.
// REGLA CRÍTICA: nunca usar dentro de un Row sin envolver en
// Expanded o SizedBox con ancho explícito — provoca assert 973
// en input_decorator.dart. Este widget añade el envoltorio.
// ─────────────────────────────────────────────────────────────
class FoDropdown<T> extends StatelessWidget {
  final T? value;
  final String label;
  final IconData? prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  /// Si está en un Row sin Expanded, pasa el ancho explícito.
  /// Si está en Column/Expanded, deja null (usa double.infinity).
  final double? fixedWidth;

  const FoDropdown({
    super.key,
    required this.value,
    required this.label,
    this.prefixIcon,
    required this.items,
    required this.onChanged,
    this.fixedWidth,
  });

  @override
  Widget build(BuildContext context) {
    final dropdown = DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
      ),
      items: items,
      onChanged: onChanged,
    );

    // Con fixedWidth el widget queda en un SizedBox de ancho fijo
    // (para usar dentro de Row sin Expanded).
    // Sin fixedWidth queda en SizedBox.expand → usa el ancho del padre.
    if (fixedWidth != null) {
      return SizedBox(width: fixedWidth, child: dropdown);
    }
    return SizedBox(width: double.infinity, child: dropdown);
  }
}

// ─────────────────────────────────────────────────────────────
// Par [TextField | Dropdown] en una misma fila.
// El TextField ocupa el espacio restante (Expanded);
// el Dropdown tiene ancho fijo para evitar el assert 973.
// ─────────────────────────────────────────────────────────────
class FoFieldDropdownRow<T> extends StatelessWidget {
  final TextEditingController? fieldController;
  final String fieldLabel;
  final String? fieldHint;
  final IconData? fieldPrefixIcon;
  final String? Function(String?)? fieldValidator;
  final List<TextInputFormatter>? fieldFormatters;
  final TextInputType fieldKeyboard;

  final T? dropdownValue;
  final String dropdownLabel;
  final List<DropdownMenuItem<T>> dropdownItems;
  final void Function(T?) onDropdownChanged;
  /// Ancho fijo del dropdown (default 140 — suficiente para etiquetas cortas).
  final double dropdownWidth;

  const FoFieldDropdownRow({
    super.key,
    this.fieldController,
    required this.fieldLabel,
    this.fieldHint,
    this.fieldPrefixIcon,
    this.fieldValidator,
    this.fieldFormatters,
    this.fieldKeyboard = TextInputType.text,
    required this.dropdownValue,
    required this.dropdownLabel,
    required this.dropdownItems,
    required this.onDropdownChanged,
    this.dropdownWidth = 140,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: FoTextField(
            controller: fieldController,
            label: fieldLabel,
            hint: fieldHint,
            prefixIcon: fieldPrefixIcon,
            validator: fieldValidator,
            inputFormatters: fieldFormatters,
            keyboardType: fieldKeyboard,
          ),
        ),
        const SizedBox(width: 10),
        // Ancho fijo para que el Dropdown no reciba maxWidth=infinity
        SizedBox(
          width: dropdownWidth,
          child: DropdownButtonFormField<T>(
            initialValue: dropdownValue,
            decoration: InputDecoration(labelText: dropdownLabel),
            items: dropdownItems,
            onChanged: onDropdownChanged,
          ),
        ),
      ],
    );
  }
}
