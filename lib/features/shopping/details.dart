import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/permissions.dart';
import '../../design/ui.dart';
import '../finance/data/store.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import 'cart.dart';
import 'form.dart';
import 'label/label_review.dart';
import 'label/measurement.dart';
import 'label/scanned_product.dart';
import 'receipt/receipt_capture.dart';
import 'receipt/receipt_draft.dart';
import 'receipt/receipt_model.dart';
import 'receipt/receipt_review.dart';
import 'receipt/receipt_validation_service.dart';
import 'row.dart';
import 'scanner.dart';

class CartDetails extends StatefulWidget {
  final CartStore carts;
  final Store store;
  final String id, currency;
  // Nota fotografada na criação do carrinho, ainda por conferir.
  final ReceiptScan? scan;
  const CartDetails(
    this.carts,
    this.store,
    this.id,
    this.currency, {
    super.key,
    this.scan,
  });
  @override
  State<CartDetails> createState() => _CartDetailsState();
}

class _CartDetailsState extends State<CartDetails> {
  // Guardados à parte porque a remoção pendente ainda é gravada no dispose.
  late final carts = widget.carts;
  late final id = widget.id;
  late final store = widget.store;
  // Último estado do carrinho que já foi levado ao lançamento.
  late Cart synced = cart;
  Future<void> mirroring = Future.value();
  bool syncing = false;
  Cart get cart => carts.find(id)!;
  final bar = GlobalKey<_ProductBarState>();
  late bool barOpen = widget.scan == null;
  bool sending = false, busy = false;
  // O UUID do carrinho é também a chave da série no livro sincronizado.
  bool get sent => widget.store.book.series.any((s) => s.id == id);

  final pending = <String>{};
  Timer? removal;
  Future<void> queue = Future.value();

  // Nota lida à espera de confirmação.
  ReceiptDraft? draft;
  final receiptStore = TextEditingController();
  final receiptDate = TextEditingController();
  // Fotos já confirmadas, para a mesma captura não entrar duas vezes.
  final imported = <String>{};
  final scroll = ScrollController();
  bool confirming = false;

  @override
  void initState() {
    super.initState();
    synced = cart;
    carts.addListener(changed);
    if (widget.scan case final scan?) {
      // O nome escolhido pelo usuário vale mais que o da nota.
      if (cart.name != S.cartReceiptName) receiptStore.text = cart.name;
      WidgetsBinding.instance.addPostFrameCallback((_) => receive(scan));
    }
  }

  @override
  void dispose() {
    draft?.dispose();
    receiptStore.dispose();
    receiptDate.dispose();
    scroll.dispose();
    removeZeroed();
    // A remoção pendente ainda precisa chegar ao lançamento.
    queue.whenComplete(() => carts.removeListener(changed));
    super.dispose();
  }

  void changed() {
    final before = synced, after = carts.find(id);
    if (after == null) return;
    synced = after;
    if (before.total == after.total && before.name == after.name) return;
    mirroring = mirroring.then((_) => mirror(before.name, after));
  }

  Future<void> mirror(String oldName, Cart current) async {
    if (!store.book.series.any((s) => s.id == id)) return;
    if (mounted) setState(() => syncing = true);
    // A gravação é instantânea; a espera deixa o indicador visível.
    final shown = Future<void>.delayed(Motion.syncing);
    try {
      while (store.writing) {
        await Future<void>.delayed(Motion.quick);
      }
      await store.write(
        (book) => book.retotal(id, current.total, oldName, current.name),
      );
    } catch (_) {
      if (mounted) {
        message(context, S.entryNotUpdated, status: MessageStatus.error);
      }
    }
    await shown;
    if (mounted) setState(() => syncing = false);
  }

  // Grava em fila para toques seguidos não partirem do mesmo estado antigo.
  Future<bool> apply(Cart Function(Cart) change, {CartLine? product}) {
    final result = queue.then((_) async {
      final current = carts.find(id);
      if (current == null) return false;
      try {
        await carts.save(change(current), product: product);
        return true;
      } catch (_) {
        if (mounted) message(context, S.error, status: MessageStatus.error);
        return false;
      }
    });
    queue = result;
    return result;
  }

  // Ler de novo o mesmo produto soma na linha que já existe.
  Future<bool> add(CartLine line) => apply((cart) {
    final same = cart.items
        .where(
          (item) =>
              line.barcode != null &&
              !line.weight &&
              !item.weight &&
              !pending.contains(item.id) &&
              item.barcode == line.barcode &&
              item.name == line.name &&
              item.price == line.price &&
              item.units + line.units < 100000000,
        )
        .firstOrNull;
    return cart.withItems(
      same == null
          ? [...cart.items, line]
          : [
              for (final item in cart.items)
                item.id == same.id
                    ? item.withUnits(item.units + line.units)
                    : item,
            ],
    );
  }, product: line);

  void removeZeroed() {
    removal?.cancel();
    if (pending.isEmpty) return;
    final ids = {...pending};
    apply(
      (cart) => cart.withItems([
        for (final item in cart.items)
          if (!ids.contains(item.id)) item,
      ]),
    ).then((saved) {
      if (saved) pending.removeAll(ids);
    });
  }

  // A espera recomeça a cada toque em qualquer item.
  void postponeRemoval() {
    removal?.cancel();
    if (pending.isNotEmpty) removal = Timer(Motion.cartRemoval, removeZeroed);
  }

  void step(String lineId, int delta) {
    apply(
      (cart) => cart.withItems([
        for (final item in cart.items)
          item.id == lineId && item.units + delta > 0
              ? item.withUnits(item.units + delta)
              : item,
      ]),
    );
    postponeRemoval();
  }

  void decrease(CartLine line) {
    if (line.units > 1000) return step(line.id, -1000);
    setState(() => pending.add(line.id));
    postponeRemoval();
  }

  void increase(CartLine line) {
    if (pending.contains(line.id)) {
      setState(() => pending.remove(line.id));
      postponeRemoval();
    } else if (line.units + 1000 < 100000000) {
      step(line.id, 1000);
    }
  }

  void receive(ReceiptScan scan) {
    final current = draft ?? (ReceiptDraft()..addListener(refresh));
    if (imported.contains(scan.fingerprint) || !current.add(scan)) {
      if (draft == null) current.dispose();
      message(context, S.receiptRepeated, status: MessageStatus.info);
      return;
    }
    final receipt = current.receipt;
    if (receiptStore.text.isEmpty) receiptStore.text = receipt.store ?? '';
    if (receiptDate.text.isEmpty && receipt.date != null) {
      receiptDate.text = shortDate(receipt.date!);
    }
    setState(() => draft = current);
    bar.currentState?.close();
    if (current.incomplete) {
      message(context, S.receiptUnread, status: MessageStatus.info);
    }
  }

  void refresh() => setState(() {});

  // Nota fotografada volta à câmera de foto; a de QR Code, à aba de leitura.
  Future<void> retake() async {
    final photo = draft?.photographed ?? false;
    discard();
    if (!photo) return bar.currentState?.openReceipt();
    final scan = await captureReceipt(bar.currentContext!);
    if (scan != null && mounted) receive(scan);
  }

  void discard() {
    final old = draft;
    setState(() => draft = null);
    receiptStore.clear();
    receiptDate.clear();
    // Os campos ainda usam o rascunho neste quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  Future<void> confirmReceipt() async {
    final current = draft;
    if (current == null || confirming) return;
    final receipt = current.receipt;
    final title = receiptStore.text.trim();
    final date = parseInputDate(receiptDate.text);
    setState(() => confirming = true);
    final saved = await apply((cart) {
      var next = cart;
      if (cart.items.isEmpty) {
        if (title.isNotEmpty) next = next.renamed(title, next.budget);
        if (date != null) next = next.dated(date);
      }
      next = next.withItems([
        ...next.items,
        for (final (i, item) in receipt.items.indexed)
          item.toCartLine(S.itemNumber(cart.items.length + i + 1)),
      ]);
      return next.discounted(
        next.discount + ReceiptValidationService.check(receipt).discount,
      );
    });
    if (!mounted) return;
    setState(() => confirming = false);
    if (!saved) return;
    imported.addAll(current.fingerprints);
    discard();
  }

  Future<void> leave() async {
    if (await confirm(context, S.discardReceiptQuestion) && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> send() async {
    if (sending || sent) return;
    setState(() => sending = true);
    try {
      removeZeroed();
      await queue;
      if (!mounted || cart.total <= 0) return;
      final bill = Bill(
        cart.name,
        cart.total,
        day(cart.purchased ?? DateTime.now()),
        currency: widget.currency,
        description: cart.name,
      );
      while (store.writing) {
        await Future<void>.delayed(Motion.quick);
      }
      await store.write((book) => book.create(bill, sourceId: cart.id));
      if (mounted) message(context, S.sentCart, status: MessageStatus.success);
    } catch (_) {
      if (mounted) message(context, S.error, status: MessageStatus.error);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> removeCart() async {
    if (!await confirm(context, S.deleteCartQuestion) || !mounted) return;
    removal?.cancel();
    pending.clear();
    setState(() => busy = true);
    try {
      await carts.remove(id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      message(context, S.error, status: MessageStatus.error);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.carts, widget.store]),
    builder: (context, _) {
      if (widget.carts.find(widget.id) == null) return const SizedBox.shrink();
      // O teclado encolhe a área útil; resumo e barra precisam caber nela.
      final visibleHeight =
          MediaQuery.sizeOf(context).height -
          MediaQuery.paddingOf(context).vertical -
          MediaQuery.viewInsetsOf(context).bottom;
      final pinned =
          visibleHeight >= Dim.cartSummaryHeight &&
          MediaQuery.textScalerOf(context).scale(TypeSize.body) <=
              TypeSize.lead;
      final counted = cart.withItems([
        for (final item in cart.items)
          if (!pending.contains(item.id)) item,
      ]);
      final empty = cart.items.isEmpty && draft == null;
      final summary = Align(
        alignment: Alignment.centerLeft,
        child: CartSummary(counted, widget.currency),
      );
      final review = draft == null
          ? const <Widget>[]
          : receiptReview(
              context,
              draft: draft!,
              currency: widget.currency,
              store: receiptStore,
              date: receiptDate,
              keepsName: cart.items.isNotEmpty,
              confirm: confirming || draft!.receipt.items.isEmpty
                  ? null
                  : confirmReceipt,
              retake: retake,
              discard: discard,
            );
      return PopScope(
        canPop: draft == null,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) leave();
        },
        child: Theme(
          data: cartTheme(context),
          child: Scaffold(
            body: Stack(
              children: [
                ExcludeSemantics(
                  excluding: barOpen,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Semantics(
                          label: S.cart,
                          child: cartHeader(
                            context,
                            cart.name,
                            actions: [
                              if (syncing)
                                busyAction(S.updatingEntry)
                              else if (sent)
                                action(S.sentCart, Symbols.check, null)
                              else
                                action(
                                  S.sendCart,
                                  // O mesmo ícone da aba de Lançamentos.
                                  Symbols.wallet,
                                  sending ||
                                          busy ||
                                          draft != null ||
                                          counted.total == 0
                                      ? null
                                      : send,
                                ),
                              action(
                                S.editCart,
                                Symbols.edit,
                                () => editCart(
                                  context,
                                  widget.carts,
                                  widget.currency,
                                  cart: cart,
                                ),
                              ),
                              action(
                                S.deleteCart,
                                Symbols.remove,
                                busy || sending ? null : removeCart,
                              ),
                            ],
                          ),
                        ),
                        if (pinned) Padding(padding: Pad.page, child: summary),
                        Expanded(
                          child: ListView.builder(
                            controller: scroll,
                            padding: Pad.page,
                            itemCount: empty
                                ? 2
                                : cart.items.length + 1 + review.length,
                            itemBuilder: (context, index) {
                              if (empty && index == 1) {
                                return const CartEmptyLine();
                              }
                              if (index > cart.items.length) {
                                return review[index - cart.items.length - 1];
                              }
                              if (index == 0) {
                                return pinned
                                    ? const SizedBox.shrink()
                                    : summary;
                              }
                              final line = cart.items[index - 1];
                              final zeroed = pending.contains(line.id);
                              return CartItemLine(
                                key: ValueKey(line.id),
                                name: line.name,
                                quantity:
                                    '${zeroed ? 0 : line.quantity} ${line.unit?.toLowerCase() ?? (line.weight ? S.kg : S.un)}',
                                unit: money(line.price, widget.currency),
                                total: money(
                                  zeroed ? 0 : line.subtotal,
                                  widget.currency,
                                ),
                                pending: zeroed,
                                decrease: () => decrease(line),
                                increase: () => increase(line),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: Dim.tap + Gap.s),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !barOpen,
                    child: Semantics(
                      label: S.close,
                      button: true,
                      onTap: () => bar.currentState?.close(),
                      child: GestureDetector(
                        key: const ValueKey('cart-sheet-overlay'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => bar.currentState?.close(),
                        child: AnimatedOpacity(
                          duration: Motion.sheet,
                          opacity: barOpen ? 1 : 0,
                          child: const ColoredBox(color: InkTone.scrim),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: visibleHeight * Dim.cartBarFraction,
                      ),
                      child: Padding(
                        padding: Pad.page.copyWith(top: 0, bottom: 0),
                        child: FrostedBar(
                          floating: true,
                          tint: 0.4,
                          child: ProductBar(
                            carts,
                            widget.currency,
                            add,
                            key: bar,
                            itemCount: cart.items.length,
                            onReceipt: receive,
                            closed: widget.scan != null,
                            onOpenChanged: (open) {
                              if (mounted && barOpen != open) {
                                setState(() => barOpen = open);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class CartSummary extends StatelessWidget {
  final Cart cart;
  final String currency;
  const CartSummary(this.cart, this.currency, {super.key});
  @override
  Widget build(BuildContext context) {
    final balance = cart.balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.xs,
      children: [
        if (cart.budget != null)
          ReceiptLine(S.budgetShort, money(cart.budget!, currency)),
        if (balance != null)
          ReceiptLine(
            balance < 0 ? S.excess : S.balanceShort,
            money(balance.abs(), currency),
            color: balance < 0
                ? context.error
                : balance == 0
                ? context.warning
                : context.success,
          ),
        if (cart.discount > 0)
          ReceiptLine(S.generalDiscount, money(cart.discount, currency)),
        ReceiptLine(S.total, money(cart.total, currency)),
        ReceiptLine(S.totalUnits, '${cart.quantity}'),
        const DashedLine(),
        const CartColumnTitles(),
        const DashedLine(),
      ],
    );
  }
}

class ProductBar extends StatefulWidget {
  final CartStore carts;
  final String currency;
  final Future<bool> Function(CartLine) submit;
  final int itemCount;
  final ValueChanged<ReceiptScan>? onReceipt;
  final ValueChanged<bool>? onOpenChanged;
  final bool closed;
  const ProductBar(
    this.carts,
    this.currency,
    this.submit, {
    super.key,
    required this.itemCount,
    this.onReceipt,
    this.onOpenChanged,
    this.closed = false,
  });
  @override
  State<ProductBar> createState() => _ProductBarState();
}

enum _Mode { manual, scan, label }

class _ProductBarState extends State<ProductBar> {
  final name = TextEditingController();
  String quantity = '1', price = '';
  // Campo que recebe o teclado; o primeiro dígito substitui o que já estava nele.
  bool onPrice = true, replace = true;
  bool onName = false, onContent = false;
  // Última etiqueta lida, enquanto o item dela não é adicionado.
  ScannedProduct? label;
  String contents = '';
  MeasureUnit unit = MeasureUnit.un;
  late _Mode? mode = widget.closed ? null : _Mode.manual;
  ProductCode? code;
  bool weight = false, saving = false, askingPermission = false;
  // Aba da câmera que preencheu o manual e para onde voltar depois.
  _Mode? origin;
  // Último código lido: enquanto continua à vista, não é contado de novo.
  String? recent, added;
  // Leitura que abriu o manual, guardada mesmo depois de vencer a espera.
  String? source;
  Timer? cooldown;

  @override
  void dispose() {
    cooldown?.cancel();
    name.dispose();
    super.dispose();
  }

  void _notifyOpen(bool wasOpen) {
    final isOpen = mode != null;
    if (wasOpen != isOpen) widget.onOpenChanged?.call(isOpen);
  }

  Future<void> select(_Mode value) async {
    FocusScope.of(context).unfocus();
    final closing = mode == value;
    if (!closing && value != _Mode.manual) {
      if (askingPermission) return;
      askingPermission = true;
      final allowed = await AppPermissions.ensure(
        context,
        AppPermission.camera,
      );
      askingPermission = false;
      if (!mounted || !allowed) return;
    }
    final wasOpen = mode != null;
    setState(() {
      onName = false;
      added = null;
      clearLabel();
      mode = closing ? null : value;
      origin = null;
    });
    _notifyOpen(wasOpen);
  }

  // Deixa a lista da nota inteira à vista.
  void close() {
    if (mode == null) return;
    FocusScope.of(context).unfocus();
    setState(() => mode = null);
    widget.onOpenChanged?.call(false);
  }

  void openReceipt() {
    if (mode != _Mode.scan) select(_Mode.scan);
  }

  // Fecha o painel para a lista preenchida aparecer.
  void deliver(ReceiptScan scan) {
    final wasOpen = mode != null;
    setState(() => mode = null);
    _notifyOpen(wasOpen);
    widget.onReceipt?.call(scan);
  }

  void focus(bool priceField) {
    FocusScope.of(context).unfocus();
    setState(() {
      onName = false;
      onContent = false;
      onPrice = priceField;
      replace = true;
    });
  }

  // Quanto o dedo já desceu; com o conteúdo rolável, conta o que passa do topo.
  double pulled = 0;

  void pull(double delta) => pulled = max(0, pulled + delta);

  void release(double speed) {
    final close = pulled > Dim.dismiss || speed / 1000 > Motion.fling;
    pulled = 0;
    if (close && mode != null) select(mode!);
  }

  void clearLabel() {
    label = null;
    contents = '';
    onContent = false;
  }

  void focusContent() {
    FocusScope.of(context).unfocus();
    setState(() {
      onName = false;
      onContent = true;
      replace = true;
    });
  }

  void type(String key) {
    setState(() {
      if (onContent) {
        contents = NumericKeypad.apply(
          replace && key != NumericKeypad.erase ? '' : contents,
          key,
          whole: 5,
          decimals: 3,
        );
        replace = false;
        return;
      }
      var value = onPrice ? price : quantity;
      if (replace && key != NumericKeypad.erase) value = '';
      value = NumericKeypad.apply(
        value,
        key,
        whole: onPrice ? 10 : 5,
        decimals: onPrice ? 2 : 3,
      );
      replace = false;
      if (onPrice) {
        price = value;
      } else {
        quantity = value;
      }
    });
  }

  void fill(ScannedProduct product) {
    if (saving || mode != _Mode.label) return;
    final known = product.barcode == null
        ? null
        : widget.carts.lookup(product.barcode!);
    final size = product.measurement;
    setState(() {
      label = product;
      code = product.barcode == null
          ? null
          : (
              value: product.barcode!,
              format: product.barcode!.length == 8 ? 'ean8' : 'ean13',
            );
      name.text = known?.name ?? product.name ?? '';
      contents = size == null ? '' : decimalContent(size.each);
      unit = size?.unit ?? MeasureUnit.un;
      price = product.price == null ? '' : decimal(product.price!);
      weight = product.byWeight;
      // O peso comprado não está na etiqueta.
      quantity = weight ? '' : '1';
      onName = false;
      onContent = false;
      onPrice = !weight;
      replace = true;
      added = null;
      mode = _Mode.manual;
      origin = _Mode.label;
      source = product.barcode;
    });
  }

  void hold(String raw) {
    recent = raw;
    cooldown?.cancel();
    cooldown = Timer(Motion.rescan, () => recent = null);
  }

  // Com os dados completos o produto entra direto; faltando algo, abre o manual.
  Future<void> read(String raw, ProductCode? result) async {
    if (saving || mode != _Mode.scan) return;
    final repeated = raw == recent;
    hold(raw);
    if (repeated) return;
    final known = result == null ? null : widget.carts.lookup(result.value);
    // Produto por quilo depende do peso, que o código não informa.
    if (known != null && !known.weight) {
      saving = true;
      final ok = await widget.submit(
        CartLine(
          known.name,
          1,
          known.price,
          barcode: result!.value,
          format: result.format,
        ),
      );
      if (!mounted) return;
      setState(() {
        saving = false;
        added = ok ? S.addedItem(known.name) : null;
      });
      return;
    }
    if (result == null) {
      message(context, S.invalidCode, status: MessageStatus.error);
    }
    setState(() {
      clearLabel();
      code = result;
      name.text = known?.name ?? '';
      quantity = '1';
      price = known == null ? '' : decimal(known.price);
      weight = known?.weight ?? false;
      onName = known == null;
      // Falta o peso do produto por quilo; nos outros, o preço.
      onPrice = !weight;
      replace = true;
      added = null;
      mode = _Mode.manual;
      origin = _Mode.scan;
      source = raw;
    });
  }

  Future<void> save() async {
    if (saving) return;
    String complete(String value) => value.replaceFirst(RegExp(r',$'), '');
    final units = parseQuantity(complete(quantity));
    final amount = parseCents(complete(price));
    // Produto com código vai para o catálogo, por isso precisa de um nome de verdade.
    final missingName = code != null && name.text.trim().isEmpty;
    if (missingName || units == null || amount == null) {
      message(
        context,
        missingName
            ? S.required
            : units == null
            ? S.invalidQuantity
            : S.invalidMoney,
        status: MessageStatus.error,
      );
      return;
    }
    final title = name.text.trim();
    final size = measurement;
    final described = title.isEmpty
        ? S.itemNumber(widget.itemCount + 1)
        : title;
    final line = CartLine(
      // O conteúdo da embalagem acompanha o nome na lista.
      label == null || size == null ? described : '$described ${size.label}',
      1,
      amount,
      milli: units,
      barcode: code?.value,
      format: code?.format,
      weight: weight,
    );
    setState(() => saving = true);
    final ok = await widget.submit(line);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!ok) return;
      // O produto recém-digitado ainda pode estar diante da câmera.
      if (origin != null && source != null) hold(source!);
      code = null;
      clearLabel();
      name.clear();
      quantity = '1';
      price = '';
      weight = false;
      onName = false;
      onPrice = true;
      replace = true;
      mode = origin ?? mode;
      origin = null;
    });
  }

  Measurement? get measurement {
    final each = MeasurementNormalizer.milli(contents);
    return each == null
        ? null
        : Measurement(each, unit, items: label?.measurement?.items ?? 1);
  }

  @override
  Widget build(BuildContext context) {
    // Com outra tela por cima, a câmera é desligada.
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    final separator = decimalSeparator(widget.currency);
    String shown(String value) => value.replaceAll(',', separator);
    final content = switch (mode) {
      null => const SizedBox(width: double.infinity),
      _Mode.scan || _Mode.label => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.xs,
        children: [
          ClipRRect(
            borderRadius: Corners.field,
            child: Builder(
              // A câmera desliga assim que a aba começa a sair.
              builder: (context) =>
                  visible && TickerMode.valuesOf(context).enabled
                  ? CartScanner(
                      onRead: read,
                      onLabel: fill,
                      labels: mode == _Mode.label,
                      onReceipt: mode == _Mode.scan ? deliver : null,
                    )
                  : const SizedBox(height: Dim.scannerHeight),
            ),
          ),
          AppText(
            added ?? (mode == _Mode.label ? S.labelGuide : S.scanGuide),
            style: Type.small,
            muted: added == null,
          ),
        ],
      ),
      _Mode.manual => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.s,
        children: [
          if (label != null)
            LabelReview(
              product: label!,
              currency: widget.currency,
              price: parseCents(price.replaceFirst(RegExp(r',$'), '')),
              measurement: measurement,
              contentValue: shown(contents),
              unit: unit,
              active: onContent && !onName,
              onContent: focusContent,
              onUnit: () => setState(
                () => unit = MeasureUnit
                    .values[(unit.index + 1) % MeasureUnit.values.length],
              ),
              onPrice: (cents) => setState(() => price = decimal(cents)),
            )
          else if (code != null)
            AppText(
              widget.carts.lookup(code!.value) == null
                  ? S.unknownCode
                  : S.priceHint,
              style: Type.small,
            ),
          field(
            S.itemName,
            name,
            onTap: () => setState(() {
              onName = true;
              onContent = false;
            }),
          ),
          Row(
            spacing: Gap.xs,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: KeypadField(
                  key: const ValueKey(S.quantity),
                  label: S.quantityShort,
                  value: shown(quantity),
                  active: !onName && !onContent && !onPrice,
                  onTap: () => focus(false),
                ),
              ),
              // Mostra a unidade atual; o toque alterna entre unidade e quilo.
              letterAction(
                S.unitToggle,
                weight ? S.kg : S.un,
                () => setState(() => weight = !weight),
              ),
              // O preço leva mais largura para o valor com a moeda não quebrar.
              Expanded(
                flex: 4,
                child: KeypadField(
                  key: ValueKey(weight ? S.pricePerKg : S.unitPrice),
                  label: weight ? S.pricePerKg : S.unitPrice,
                  prefix: currencySymbol(widget.currency),
                  value: price.isEmpty ? shown('0,00') : shown(price),
                  active: !onName && !onContent && onPrice,
                  onTap: () => focus(true),
                ),
              ),
              sendAction(S.addItem, saving ? null : save),
            ],
          ),
          SlideSwitcher(
            index: onName ? 0 : 1,
            child: onName
                ? LetterKeypad(controller: name, onDone: () => focus(onPrice))
                : NumericKeypad(separator: separator, onKey: type),
          ),
        ],
      ),
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => pulled = 0,
      onVerticalDragUpdate: (drag) => pull(drag.delta.dy),
      onVerticalDragEnd: (drag) => release(drag.primaryVelocity ?? 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SlideSwitcher(
            index: mode == null ? null : 0,
            child: mode == null
                ? const SizedBox(width: double.infinity)
                : SheetHeader(
                    title: S.insertItem,
                    onClose: () => select(mode!),
                  ),
          ),
          AnimatedPadding(
            duration: Motion.slide,
            curve: Curves.easeOutCubic,
            padding: Pad.tile.copyWith(top: 0, bottom: mode == null ? 0 : null),
            child: FilterTabs(
              underline: mode != null,
              labels: const [S.cartManual, S.cartScan, S.cartLabel],
              index: mode?.index ?? -1,
              onChanged: (i) => select(_Mode.values[i]),
            ),
          ),
          Flexible(
            child: NotificationListener<ScrollNotification>(
              onNotification: (scroll) {
                if (scroll is OverscrollNotification &&
                    scroll.dragDetails != null &&
                    scroll.overscroll < 0) {
                  pull(-scroll.overscroll);
                } else if (scroll is ScrollEndNotification) {
                  release(scroll.dragDetails?.primaryVelocity ?? 0);
                }
                return false;
              },
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: SlideSwitcher(
                  index: mode?.index.clamp(0, 1),
                  child: mode == null
                      ? content
                      : Padding(
                          padding: Pad.tile.copyWith(bottom: 0),
                          child: content,
                        ),
                ),
              ),
            ),
          ),
          AnimatedContainer(
            duration: Motion.slide,
            curve: Curves.easeOutCubic,
            height: mode == null ? 0 : Gap.m,
          ),
        ],
      ),
    );
  }
}
