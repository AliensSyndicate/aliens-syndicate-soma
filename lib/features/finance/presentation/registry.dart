import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../design/organisms/card_preview.dart';
import '../../../design/organisms/card_stack.dart';
import '../../../design/ui.dart';
import '../data/card_secret.dart';
import '../data/catalog.dart';
import '../data/store.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import 'catalog_field.dart';
import 'validation.dart';

String _formatCardDigits(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  final clipped = digits.length > 19 ? digits.substring(0, 19) : digits;
  return RegExp(r'.{1,4}')
      .allMatches(clipped)
      .map((m) => m.group(0)!)
      .join(' ');
}

bool _sameRecord(Json a, Json b) {
  final idA = a['id'] as String?;
  final idB = b['id'] as String?;
  if (idA != null && idB != null) return idA == idB;
  return a['name'] == b['name'];
}

/// Dados do cartão como aparecem na pilha.
StackedCard stackedCard(
  Json card,
  String currency,
  VoidCallback onTap, {
  bool selected = false,
}) => (
  title: card['name'] as String? ?? '',
  amount: card['limit'] is int ? money(card['limit'] as int, currency) : '',
  brand: card['brand'] as String? ?? '',
  onTap: onTap,
  selected: selected,
);

/// Pede confirmação e exclui um cartão de crédito, enfileirando a remoção na nuvem.
Future<bool> deleteCardRecord(
  BuildContext context,
  Store store,
  Json record,
) async {
  if (!await confirm(context, S.deleteCardQuestion) || !context.mounted) {
    return false;
  }
  final overlay = Overlay.of(context, rootOverlay: true);
  final id = record['id'] as String?;
  try {
    await store.write(
      (book) => book.cards.removeWhere((c) => _sameRecord(c, record)),
      removeRecords: [if (id != null) 'creditCards/$id'],
    );
    if (overlay.mounted) {
      showMessage(overlay, S.cardDeleted, status: MessageStatus.success);
    }
    return true;
  } catch (_) {
    if (overlay.mounted) {
      showMessage(overlay, S.error, status: MessageStatus.error);
    }
    return false;
  }
}

/// Pede confirmação e exclui uma conta bancária, enfileirando a remoção na nuvem.
Future<bool> deleteAccountRecord(
  BuildContext context,
  Store store,
  Json record,
) async {
  if (!await confirm(context, S.deleteBankAccountQuestion) ||
      !context.mounted) {
    return false;
  }
  final overlay = Overlay.of(context, rootOverlay: true);
  final id = record['id'] as String?;
  try {
    await store.write(
      (book) => book.accounts.removeWhere((a) => _sameRecord(a, record)),
      removeRecords: [if (id != null) 'accounts/$id'],
    );
    if (overlay.mounted) {
      showMessage(overlay, S.bankAccountDeleted, status: MessageStatus.success);
    }
    return true;
  } catch (_) {
    if (overlay.mounted) {
      showMessage(overlay, S.error, status: MessageStatus.error);
    }
    return false;
  }
}

/// Agrupa dígitos em blocos de 4, com até 19 dígitos.
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue value,
  ) {
    final text = _formatCardDigits(value.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Insere a barra em MM/AA enquanto o usuário digita.
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue value,
  ) {
    final digits = value.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 4 ? digits.substring(0, 4) : digits;
    final text = clipped.length > 2
        ? '${clipped.substring(0, 2)}/${clipped.substring(2)}'
        : clipped;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Dia de 2 dígitos: só números, no máximo duas casas.
final _dayInput = [
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(2),
];

final _cvvInput = [
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(4),
];

Widget _copySuffix(BuildContext context, String Function() read) =>
    action(S.copy, Symbols.copy, () {
      final text = read().trim();
      if (text.isEmpty) return;
      unawaited(Clipboard.setData(ClipboardData(text: text)));
      message(context, S.copied, status: MessageStatus.success);
    });

/// Tela de cadastro e edição de cartão de crédito. Devolve o nome salvo.
class NewCardPage extends StatefulWidget {
  final Store store;
  final String currency;
  final Json? initial;
  const NewCardPage(this.store, this.currency, {this.initial, super.key});
  @override
  State<NewCardPage> createState() => _NewCardPageState();
}

class _NewCardPageState extends State<NewCardPage> {
  late final name = TextEditingController(
        text: widget.initial?['name'] as String? ?? '',
      ),
      bank = TextEditingController(
        text: widget.initial?['bank'] as String? ?? '',
      ),
      brand = TextEditingController(
        text: widget.initial?['brand'] as String? ?? '',
      ),
      limit = TextEditingController(
        text: widget.initial?['limit'] is int
            ? decimal(widget.initial!['limit'] as int)
            : '',
      ),
      expiry = TextEditingController(
        text: widget.initial?['expiry'] as String? ?? '',
      ),
      cvv = TextEditingController(),
      number = TextEditingController(),
      holder = TextEditingController(
        text: widget.initial?['holder'] as String? ?? '',
      ),
      closing = TextEditingController(
        text: widget.initial?['closing'] is int
            ? (widget.initial!['closing'] as int).toString().padLeft(2, '0')
            : '',
      ),
      due = TextEditingController(
        text: widget.initial?['due'] is int
            ? (widget.initial!['due'] as int).toString().padLeft(2, '0')
            : '',
      );
  final key = GlobalKey<FormState>();
  String? error;
  bool busy = false;
  late final controllers = [
    name,
    bank,
    brand,
    limit,
    expiry,
    cvv,
    number,
    holder,
    closing,
    due,
  ];
  // Valores na abertura: Salvar só habilita quando algum deles mudar.
  late final original = _values();

  bool get editing => widget.initial != null;
  bool get changed => !listEquals(_values(), original);

  List<String> _values() => [for (final c in controllers) c.text];

  @override
  void initState() {
    super.initState();
    original;
    final sealed = widget.initial?['numberEnc'] as String?;
    if (sealed != null && sealed.isNotEmpty) {
      unawaited(_loadNumber(sealed));
    }
    final sealedCvv = widget.initial?['cvvEnc'] as String?;
    if (sealedCvv != null && sealedCvv.isNotEmpty) {
      unawaited(_loadCvv(sealedCvv));
    }
  }

  Future<void> _loadNumber(String sealed) async {
    try {
      final plain = await CardSecret.open(sealed);
      if (mounted && number.text.isEmpty) {
        final text = _formatCardDigits(plain);
        original[controllers.indexOf(number)] = text;
        number.text = text;
      }
    } catch (_) {
      // Cartão sincronizado de outro aparelho pode usar outra chave local.
    }
  }

  Future<void> _loadCvv(String sealed) async {
    try {
      final plain = await CardSecret.open(sealed);
      if (mounted && cvv.text.isEmpty) {
        original[controllers.indexOf(cvv)] = plain;
        cvv.text = plain;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    final nickname = name.text.trim();
    if (widget.store.book.cards.any(
      (c) =>
          (widget.initial == null || !_sameRecord(c, widget.initial!)) &&
          c['name'] == nickname,
    )) {
      setState(() => error = S.nameTaken);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final digits = number.text.replaceAll(' ', '');
      final String? sealed;
      final String? last;
      if (digits.isNotEmpty) {
        sealed = await CardSecret.seal(digits);
        last = digits.substring(digits.length - 4);
      } else {
        sealed = widget.initial?['numberEnc'] as String?;
        last = widget.initial?['last'] as String?;
      }
      final rawCvv = cvv.text.trim();
      final sealedCvv = rawCvv.isNotEmpty
          ? await CardSecret.seal(rawCvv)
          : widget.initial?['cvvEnc'] as String?;
      final record = <String, dynamic>{
        'id': (widget.initial?['id'] as String?) ?? const Uuid().v4(),
        'name': nickname,
        'numberEnc': ?sealed,
        'cvvEnc': ?sealedCvv,
        'holder': holder.text.trim(),
        'bank': bank.text.trim(),
        'brand': brand.text.trim(),
        'limit': parseCents(limit.text)!,
        'expiry': expiry.text.trim(),
        'last': ?last,
        'closing': int.parse(closing.text.trim()),
        'due': int.parse(due.text.trim()),
      };
      await widget.store.write((book) {
        if (widget.initial != null) {
          final index = book.cards.indexWhere(
            (c) => _sameRecord(c, widget.initial!),
          );
          if (index >= 0) {
            book.cards[index] = record;
            return;
          }
        }
        book.cards.add(record);
      });
      if (mounted) Navigator.of(context).pop(nickname);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = S.error;
        });
      }
    }
  }

  Future<void> remove() async {
    if (widget.initial == null) return;
    setState(() => busy = true);
    final deleted = await deleteCardRecord(
      context,
      widget.store,
      widget.initial!,
    );
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasStoredNumber =
        widget.initial?['numberEnc'] != null || widget.initial?['last'] != null;
    return PageFrame(
      header: CloseHeader(editing ? S.editCard : S.newCard),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.s,
        children: [
          if (error != null) ErrorLabel(error!),
          ListenableBuilder(
            listenable: Listenable.merge(controllers),
            builder: (context, _) =>
                SaveButton(onPressed: busy || !changed ? null : save),
          ),
          if (editing)
            boxAction(
              onPressed: busy ? null : remove,
              title: S.remove,
              color: InkTone.red,
            ),
        ],
      ),
      child: Form(
        key: key,
        child: stack([
          CardPreview(
            name: name,
            holder: holder,
            bank: bank,
            number: number,
            expiry: expiry,
            brand: brand,
            cvv: cvv,
            last: widget.initial?['last'] as String?,
          ),
          field(
            S.nickname,
            name,
            required: true,
            validate: InputRules.safeText,
            hint: S.nicknameHint,
            suffix: editing ? _copySuffix(context, () => name.text) : null,
          ),
          field(
            S.cardNumber,
            number,
            integer: true,
            required: !editing || !hasStoredNumber,
            validate: InputRules.cardNumber,
            formatters: [_CardNumberFormatter()],
            hint: S.cardNumberHint,
            suffix: editing
                ? _copySuffix(context, () => number.text.replaceAll(' ', ''))
                : null,
          ),
          field(
            S.holderName,
            holder,
            required: true,
            validate: InputRules.holderName,
            hint: S.holderHint,
            suffix: editing ? _copySuffix(context, () => holder.text) : null,
          ),
          CatalogField(
            S.bank,
            bank,
            asset: institutionsAsset,
            searchHint: S.searchInstitutions,
            hint: S.cardBankHint,
            trailing: editing ? _copySuffix(context, () => bank.text) : null,
          ),
          CatalogField(
            S.brand,
            brand,
            asset: brandsAsset,
            searchHint: S.searchBrands,
            isRequired: true,
            hint: S.brandHint,
            trailing: editing ? _copySuffix(context, () => brand.text) : null,
          ),
          field(
            S.limit,
            limit,
            currency: widget.currency,
            required: true,
            validate: (text) => InputRules.amount(text, allowZero: true),
            suffix: editing ? _copySuffix(context, () => limit.text) : null,
          ),
          field(
            S.expiry,
            expiry,
            integer: true,
            required: true,
            validate: InputRules.expiry,
            formatters: [_ExpiryFormatter()],
            hint: S.expiryHint,
            suffix: editing ? _copySuffix(context, () => expiry.text) : null,
          ),
          field(
            S.cvv,
            cvv,
            integer: true,
            required: !editing,
            validate: InputRules.cvv,
            formatters: _cvvInput,
            hint: S.cvvHint,
            suffix: editing ? _copySuffix(context, () => cvv.text) : null,
          ),
          field(
            S.closing,
            closing,
            integer: true,
            required: true,
            validate: InputRules.day,
            formatters: _dayInput,
            hint: S.closingHint,
            suffix: editing ? _copySuffix(context, () => closing.text) : null,
          ),
          field(
            S.due,
            due,
            integer: true,
            required: true,
            validate: InputRules.day,
            formatters: _dayInput,
            hint: S.dueHint,
            suffix: editing ? _copySuffix(context, () => due.text) : null,
          ),
        ]),
      ),
    );
  }
}

/// Tela de cadastro e edição de conta bancária. Devolve o nome salvo.
class NewAccountPage extends StatefulWidget {
  final Store store;
  final Json? initial;
  const NewAccountPage(this.store, {this.initial, super.key});
  @override
  State<NewAccountPage> createState() => _NewAccountPageState();
}

class _NewAccountPageState extends State<NewAccountPage> {
  late final name = TextEditingController(
        text: widget.initial?['name'] as String? ?? '',
      ),
      bank = TextEditingController(
        text: widget.initial?['bank'] as String? ?? '',
      ),
      agency = TextEditingController(
        text: widget.initial?['agency'] as String? ?? '',
      ),
      number = TextEditingController();
  final key = GlobalKey<FormState>();
  late int kind = (widget.initial?['type'] as int?) ?? 0;
  String? error;
  bool busy = false;

  bool get editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final sealed = widget.initial?['numberEnc'] as String?;
    if (sealed != null && sealed.isNotEmpty) {
      unawaited(_loadNumber(sealed));
    }
  }

  Future<void> _loadNumber(String sealed) async {
    try {
      final plain = await CardSecret.open(sealed);
      if (mounted && number.text.isEmpty) {
        number.text = plain;
      }
    } catch (_) {
      // Conta sincronizada de outro aparelho pode usar outra chave local.
    }
  }

  @override
  void dispose() {
    for (final c in [name, bank, agency, number]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    final nickname = name.text.trim();
    if (widget.store.book.accounts.any(
      (a) =>
          (widget.initial == null || !_sameRecord(a, widget.initial!)) &&
          a['name'] == nickname,
    )) {
      setState(() => error = S.nameTaken);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final rawNumber = number.text.trim();
      final sealed = rawNumber.isNotEmpty
          ? await CardSecret.seal(rawNumber)
          : widget.initial?['numberEnc'] as String?;
      final record = <String, dynamic>{
        'id': (widget.initial?['id'] as String?) ?? const Uuid().v4(),
        'name': nickname,
        'bank': bank.text.trim(),
        'type': kind,
        'agency': agency.text.trim(),
        'numberEnc': ?sealed,
      };
      await widget.store.write((book) {
        if (widget.initial != null) {
          final index = book.accounts.indexWhere(
            (a) => _sameRecord(a, widget.initial!),
          );
          if (index >= 0) {
            book.accounts[index] = record;
            return;
          }
        }
        book.accounts.add(record);
      });
      if (mounted) Navigator.of(context).pop(nickname);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = S.error;
        });
      }
    }
  }

  Future<void> remove() async {
    if (widget.initial == null) return;
    setState(() => busy = true);
    final deleted = await deleteAccountRecord(
      context,
      widget.store,
      widget.initial!,
    );
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasStoredNumber = widget.initial?['numberEnc'] != null;
    return PageFrame(
      header: CloseHeader(editing ? S.editAccount : S.newAccount),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.s,
        children: [
          if (error != null) ErrorLabel(error!),
          SaveButton(onPressed: busy ? null : save),
          if (editing)
            boxAction(
              onPressed: busy ? null : remove,
              title: S.remove,
              color: InkTone.red,
            ),
        ],
      ),
      child: Form(
        key: key,
        child: stack([
          field(
            S.accountNickname,
            name,
            required: true,
            validate: InputRules.safeText,
            suffix: editing ? _copySuffix(context, () => name.text) : null,
          ),
          CatalogField(
            S.bank,
            bank,
            asset: institutionsAsset,
            searchHint: S.searchInstitutions,
            isRequired: true,
            trailing: editing ? _copySuffix(context, () => bank.text) : null,
          ),
          ChoiceField<int>(
            S.accountType,
            kind,
            {0: S.checking, 1: S.savings},
            (v) => setState(() => kind = v),
            barrierColor: InkTone.movementScrim,
          ),
          field(
            S.agency,
            agency,
            required: true,
            validate: InputRules.safeText,
            suffix: editing ? _copySuffix(context, () => agency.text) : null,
          ),
          field(
            S.accountNumber,
            number,
            required: !editing || !hasStoredNumber,
            validate: InputRules.safeText,
            suffix: editing ? _copySuffix(context, () => number.text) : null,
          ),
        ]),
      ),
    );
  }
}
