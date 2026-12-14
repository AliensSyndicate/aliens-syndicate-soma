import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

/// Rounded filled text field with label and inline validation message.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.inputFormatters,
    this.maxLength,
    this.textInputAction,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final AppIconData? prefixIcon;
  final Widget? suffixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
        borderRadius: Radii.input,
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (label != null) ...<Widget>[
            Text(label!, style: TextStyles.footnote),
            const SizedBox(height: Spacings.xs),
          ],
          TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            textInputAction: textInputAction,
            textAlign: textAlign,
            maxLines: maxLines,
            style: style ?? TextStyles.body,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyles.body.copyWith(color: TextColors.tertiary),
              filled: true,
              fillColor: BackgroundColors.input,
              counterText: '',
              contentPadding: Paddings.input,
              prefixIcon: prefixIcon == null
                  ? null
                  : Padding(
                      padding: Paddings.iconButton,
                      child: AppIcon(prefixIcon!, size: IconSizes.sm, color: TextColors.tertiary),
                    ),
              suffixIcon: suffixIcon,
              errorText: errorText,
              errorStyle: TextStyles.caption.copyWith(color: TextColors.danger),
              enabledBorder: _border(BorderColors.subtle, BorderWidths.thin),
              focusedBorder: _border(BorderColors.focus, BorderWidths.regular),
              errorBorder: _border(BorderColors.error, BorderWidths.thin),
              focusedErrorBorder: _border(BorderColors.error, BorderWidths.regular),
            ),
          ),
        ],
      );
}
