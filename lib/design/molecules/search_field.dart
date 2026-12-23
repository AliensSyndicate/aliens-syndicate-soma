import 'package:flutter/material.dart';

import '../foundation.dart';

/// Campo de busca padrão do app: lupa à esquerda e botão de limpar quando há texto.
class SearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  // Sem controller, o campo cuida do seu próprio.
  final TextEditingController? controller;
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
  });

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController controller =
      widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => TextField(
          controller: controller,
          style: Type.input,
          textInputAction: TextInputAction.search,
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: const Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Mark(Symbols.search),
            ),
            suffixIcon: value.text.isEmpty
                ? null
                : action(S.clearSearch, Symbols.close, () {
                    controller.clear();
                    widget.onChanged('');
                  }),
          ),
        ),
      );
}
