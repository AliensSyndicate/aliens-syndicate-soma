import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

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
    this.obscureText = false,
    this.autofillHints,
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
  final bool obscureText;
  final Iterable<String>? autofillHints;

  OutlineInputBorder _border({Color? errorColor}) => OutlineInputBorder(
    borderRadius: maxLines == 1 ? Radii.chip : Radii.card,
    borderSide: errorColor == null
        ? BorderSide.none
        : BorderSide(color: errorColor, width: BorderWidths.thin),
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
            obscureText: obscureText,
            autofillHints: autofillHints,
            style: style ?? TextStyles.body,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyles.body.copyWith(color: TextColors.tertiary),
              filled: true,
              fillColor: GlassScope.of(context)
                  ? Glass.secondary
                  : BackgroundColors.input,
              counterText: '',
              contentPadding: Paddings.input,
              prefixIcon: prefixIcon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(
                        left: Spacings.md,
                        right: Spacings.xs,
                      ),
                      child: AppIcon(
                        prefixIcon!,
                        size: IconSizes.search,
                        color: TextColors.tertiary,
                      ),
                    ),
              prefixIconConstraints: prefixIcon == null
                  ? null
                  : const BoxConstraints(minWidth: 36, minHeight: 36),
              suffixIcon: suffixIcon,
              errorText: errorText,
              errorStyle: TextStyles.caption.copyWith(color: TextColors.danger),
              border: _border(),
              enabledBorder: _border(),
              focusedBorder: _border(),
              errorBorder: _border(errorColor: BorderColors.error),
              focusedErrorBorder: _border(errorColor: BorderColors.error),
            ),
          ),
        ],
      );
}
