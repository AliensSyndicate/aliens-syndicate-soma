import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.sentences,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearKey,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final Key? clearKey;
  final String? clearTooltip;

  static const OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: Radii.chip,
    borderSide: BorderSide.none,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      if (label != null) ...<Widget>[
        Text(label!, style: TextStyles.footnote),
        const SizedBox(height: Spacings.xs),
      ],
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (BuildContext context, TextEditingValue value, _) => TextField(
          controller: controller,
          autofocus: autofocus,
          textCapitalization: textCapitalization,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: TextStyles.body,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyles.body.copyWith(color: TextColors.tertiary),
            filled: true,
            fillColor: GlassScope.of(context)
                ? Glass.secondary
                : BackgroundColors.input,
            contentPadding: Paddings.input,
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: Spacings.md, right: Spacings.xs),
              child: AppIcon(
                AppIcons.search,
                size: IconSizes.search,
                color: TextColors.tertiary,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 36,
            ),
            suffixIcon: onClear != null && value.text.isNotEmpty
                ? IconButton(
                    key: clearKey,
                    tooltip: clearTooltip,
                    onPressed: onClear,
                    icon: const AppIcon(
                      AppIcons.close,
                      size: IconSizes.search,
                      color: TextColors.tertiary,
                    ),
                  )
                : null,
            border: _border,
            enabledBorder: _border,
            focusedBorder: _border,
            errorBorder: _border,
            focusedErrorBorder: _border,
          ),
        ),
      ),
    ],
  );
}
