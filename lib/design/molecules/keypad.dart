import 'package:flutter/material.dart';

import '../foundation.dart';

/// Teclado numérico do app. O valor usa sempre vírgula; [separator] é só o que aparece na tecla.
class NumericKeypad extends StatelessWidget {
  final String separator;
  final ValueChanged<String> onKey;
  const NumericKeypad({
    super.key,
    required this.separator,
    required this.onKey,
  });

  static const erase = '<';

  static String apply(
    String value,
    String key, {
    required int whole,
    required int decimals,
  }) {
    if (key == erase) {
      return value.isEmpty ? '' : value.substring(0, value.length - 1);
    }
    final parts = value.split(',');
    if (key == ',') {
      if (parts.length > 1) return value;
      return value.isEmpty ? '0,' : '$value,';
    }
    if (parts.length > 1) {
      return parts.last.length < decimals ? '$value$key' : value;
    }
    if (value == '0') return key;
    return value.length < whole ? '$value$key' : value;
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: Gap.xs,
    children: [
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
        [',', '0', erase],
      ])
        Row(
          spacing: Gap.xs,
          children: [
            for (final key in row) Expanded(child: _key(context, key)),
          ],
        ),
    ],
  );

  Widget _key(BuildContext context, String key) {
    final button = TextButton(
      onPressed: () => onKey(key),
      style: TextButton.styleFrom(
        minimumSize: const Size(double.infinity, Dim.cell),
        backgroundColor: context.surface,
        foregroundColor: context.ink,
        shape: RoundedRectangleBorder(borderRadius: Corners.field),
      ),
      child: key == erase
          ? const Mark(Symbols.eraseDigit)
          : Text(key == ',' ? separator : key, style: Type.heading),
    );
    return key == erase
        ? Tooltip(message: S.eraseDigit, child: button)
        : button;
  }
}

/// Campo preenchido pelo [NumericKeypad], sem abrir o teclado do aparelho.
class KeypadField extends StatelessWidget {
  final String label, value;
  final String? prefix;
  final bool active;
  final VoidCallback onTap;
  const KeypadField({
    super.key,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
    this.prefix,
  });

  // Mesmo padrão dos campos de lançamento: rótulo acima e moldura do tema.
  // O toque cobre o rótulo também, para o centro do campo ser sempre clicável.
  @override
  Widget build(BuildContext context) => InkWell(
    enableFeedback: false,
    borderRadius: Corners.field,
    onTap: onTap,
    child: LabeledInput(
      label,
      child: InputDecorator(
        isFocused: active,
        decoration: InputDecoration(
          prefixIcon: prefix == null
              ? null
              : Padding(
                  padding: Pad.input,
                  child: Text(prefix!, style: Type.lead),
                ),
        ),
        child: Text(value, maxLines: 1, style: Type.input),
      ),
    ),
  );
}

/// Teclado de letras do app. Começa o texto com maiúscula e, ao segurar, oferece os acentos.
class LetterKeypad extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onDone;
  const LetterKeypad({
    super.key,
    required this.controller,
    required this.onDone,
  });

  static const _accents = {
    'a': ['á', 'à', 'â', 'ã'],
    'e': ['é', 'ê'],
    'i': ['í'],
    'o': ['ó', 'ô', 'õ'],
    'u': ['ú'],
  };

  // Troca a seleção por [text]; sem texto, apaga a seleção ou o caractere anterior.
  void _write(String text) {
    final value = controller.text;
    final selection = controller.selection;
    var start = selection.isValid ? selection.start : value.length;
    final end = selection.isValid ? selection.end : value.length;
    if (text.isEmpty && start == end && start > 0) {
      start -= value.substring(0, start).characters.last.length;
    }
    controller.value = TextEditingValue(
      text: value.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  Future<void> _accent(BuildContext context, String letter, bool upper) async {
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero);
    final picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        origin.dx,
        origin.dy - Dim.tap,
        origin.dx + box.size.width,
        origin.dy,
      ),
      items: [
        for (final accent in _accents[letter]!)
          PopupMenuItem(
            value: upper ? accent.toUpperCase() : accent,
            child: Text(
              upper ? accent.toUpperCase() : accent,
              style: Type.heading,
            ),
          ),
      ],
    );
    if (picked != null) _write(picked);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) {
      final upper = value.text.isEmpty;
      Widget letter(String key) {
        final shown = upper ? key.toUpperCase() : key;
        return Expanded(
          child: Builder(
            builder: (context) => _key(
              context,
              Text(shown, style: Type.lead),
              () => _write(shown),
              onLongPress: _accents.containsKey(key)
                  ? () => _accent(context, key, upper)
                  : null,
            ),
          ),
        );
      }

      Widget row(List<Widget> keys) => Row(spacing: Gap.xs, children: keys);
      return Column(
        spacing: Gap.xs,
        children: [
          row([for (final k in 'qwertyuiop'.split('')) letter(k)]),
          row([for (final k in 'asdfghjklç'.split('')) letter(k)]),
          row([
            for (final k in 'zxcvbnm'.split('')) letter(k),
            Expanded(
              flex: 2,
              child: Tooltip(
                message: S.eraseLetter,
                child: _key(
                  context,
                  const Mark(Symbols.eraseDigit),
                  () => _write(''),
                ),
              ),
            ),
          ]),
          row([
            Expanded(
              flex: 4,
              child: _key(context, const Text(S.space), () => _write(' ')),
            ),
            Expanded(
              child: Tooltip(
                message: S.done,
                child: _key(context, const Mark(Symbols.check), onDone),
              ),
            ),
          ]),
        ],
      );
    },
  );

  Widget _key(
    BuildContext context,
    Widget child,
    VoidCallback onPressed, {
    VoidCallback? onLongPress,
  }) => TextButton(
    onPressed: onPressed,
    onLongPress: onLongPress,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, Dim.cell),
      padding: Pad.none,
      backgroundColor: context.surface,
      foregroundColor: context.ink,
      shape: RoundedRectangleBorder(borderRadius: Corners.field),
    ),
    child: child,
  );
}
