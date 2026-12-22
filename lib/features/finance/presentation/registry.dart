import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../design/ui.dart';
import '../data/card_secret.dart';
import '../data/store.dart';
import '../domain/money.dart';
import 'catalog_field.dart';
import '../data/catalog.dart';
import 'validation.dart';

/// Agrupa dígitos em blocos de 4, com até 19 dígitos.
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue value,
  ) {
    final digits = value.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 19 ? digits.substring(0, 19) : digits;
    final text = RegExp(r'.{1,4}')
        .allMatches(clipped)
        .map((m) => m.group(0)!)
        .join(' ');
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

/// Tela de cadastro de cartão de crédito. Devolve o nome salvo.
class NewCardPage extends StatefulWidget {
  final Store store;
  final String currency;
  const NewCardPage(this.store, this.currency, {super.key});
  @override
  State<NewCardPage> createState() => _NewCardPageState();
}

class _NewCardPageState extends State<NewCardPage> {
  final name = TextEditingController(),
      bank = TextEditingController(),
      brand = TextEditingController(),
      limit = TextEditingController(),
      expiry = TextEditingController(),
      number = TextEditingController(),
      holder = TextEditingController(),
      closing = TextEditingController(),
      due = TextEditingController();
  final key = GlobalKey<FormState>();
  String? error;
  bool busy = false;

  @override
  void dispose() {
    for (final c in [
      name,
      bank,
      brand,
      limit,
      expiry,
      number,
      holder,
      closing,
      due,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    final nickname = name.text.trim();
    if (widget.store.book.cards.any((c) => c['name'] == nickname)) {
      setState(() => error = S.nameTaken);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final digits = number.text.replaceAll(' ', '');
      final sealed = await CardSecret.seal(digits);
      await widget.store.write(
        (book) => book.cards.add({
          'id': const Uuid().v4(),
          'name': nickname,
          'numberEnc': sealed,
          'holder': holder.text.trim(),
          'bank': bank.text.trim(),
          'brand': brand.text.trim(),
          'limit': parseCents(limit.text)!,
          'expiry': expiry.text.trim(),
          'last': digits.substring(digits.length - 4),
          'closing': int.parse(closing.text.trim()),
          'due': int.parse(due.text.trim()),
        }),
      );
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

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      header: CloseHeader(S.newCard),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.s,
        children: [
          if (error != null) ErrorLabel(error!),
          SaveButton(onPressed: busy ? null : save),
        ],
      ),
      child: Form(
        key: key,
        child: stack([
          field(
            S.nickname,
            name,
            required: true,
            validate: InputRules.safeText,
            hint: S.nicknameHint,
          ),
          field(
            S.cardNumber,
            number,
            integer: true,
            required: true,
            validate: InputRules.cardNumber,
            formatters: [_CardNumberFormatter()],
            hint: S.cardNumberHint,
          ),
          field(
            S.holderName,
            holder,
            required: true,
            validate: InputRules.holderName,
            hint: S.holderHint,
          ),
          CatalogField(
            S.bank,
            bank,
            asset: institutionsAsset,
            searchHint: S.searchInstitutions,
            hint: S.cardBankHint,
          ),
          CatalogField(
            S.brand,
            brand,
            asset: brandsAsset,
            searchHint: S.searchBrands,
            isRequired: true,
            hint: S.brandHint,
          ),
          field(
            S.limit,
            limit,
            currency: widget.currency,
            required: true,
            validate: (text) => InputRules.amount(text, allowZero: true),
          ),
          field(
            S.expiry,
            expiry,
            integer: true,
            required: true,
            validate: InputRules.expiry,
            formatters: [_ExpiryFormatter()],
            hint: S.expiryHint,
          ),
          field(
            S.closing,
            closing,
            integer: true,
            required: true,
            validate: InputRules.day,
            formatters: _dayInput,
            hint: S.closingHint,
          ),
          field(
            S.due,
            due,
            integer: true,
            required: true,
            validate: InputRules.day,
            formatters: _dayInput,
            hint: S.dueHint,
          ),
        ]),
      ),
    );
  }
}

/// Tela de cadastro de conta bancária. Devolve o nome salvo.
class NewAccountPage extends StatefulWidget {
  final Store store;
  const NewAccountPage(this.store, {super.key});
  @override
  State<NewAccountPage> createState() => _NewAccountPageState();
}

class _NewAccountPageState extends State<NewAccountPage> {
  final name = TextEditingController(),
      bank = TextEditingController(),
      agency = TextEditingController(),
      number = TextEditingController();
  final key = GlobalKey<FormState>();
  int kind = 0;
  String? error;
  bool busy = false;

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
    if (widget.store.book.accounts.any((a) => a['name'] == nickname)) {
      setState(() => error = S.nameTaken);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final sealed = await CardSecret.seal(number.text.trim());
      await widget.store.write(
        (book) => book.accounts.add({
          'id': const Uuid().v4(),
          'name': nickname,
          'bank': bank.text.trim(),
          'type': kind,
          'agency': agency.text.trim(),
          'numberEnc': sealed,
        }),
      );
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

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      header: CloseHeader(S.newAccount),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.s,
        children: [
          if (error != null) ErrorLabel(error!),
          SaveButton(onPressed: busy ? null : save),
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
          ),
          CatalogField(
            S.bank,
            bank,
            asset: institutionsAsset,
            searchHint: S.searchInstitutions,
            isRequired: true,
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
          ),
          field(
            S.accountNumber,
            number,
            required: true,
            validate: InputRules.safeText,
          ),
        ]),
      ),
    );
  }
}
