import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/attachments.dart';
import '../finance/data/store.dart';
import '../shopping/cart.dart';

enum StorageArea {
  entries(
    'Lançamentos',
    'Receitas, despesas, parcelas, pagamentos e anexos. Os vencimentos e lembretes também serão removidos.',
  ),
  carts(
    'Carrinhos',
    'Todos os carrinhos, produtos e preços salvos neste aparelho.',
  ),
  calendar(
    'Calendário',
    'Só os lembretes. As datas continuam visíveis enquanto os lançamentos existirem.',
  ),
  calculators(
    'Calculadoras',
    'Simulações salvas em todas as moedas neste aparelho.',
  ),
  records(
    'Cadastros',
    'Categorias personalizadas, cartões e contas bancárias. Os lançamentos mantêm os nomes registrados.',
  );

  const StorageArea(this.title, this.detail);
  final String title, detail;
}

Future<void> clearStorage(
  Store store,
  CartStore carts,
  Set<StorageArea> areas,
) async {
  final entries = areas.contains(StorageArea.entries);
  final reminders = areas.contains(StorageArea.calendar);
  final records = areas.contains(StorageArea.records);
  if (entries || reminders || records) {
    final attachments = {
      if (entries)
        for (final series in store.book.series)
          for (final bill in [
            series.base,
            ...series.exceptions.values.nonNulls,
          ])
            for (final file in bill.attachments) file.id: file,
    };
    await store.write(
      (book) {
        if (entries) {
          book.series.clear();
        } else if (reminders) {
          for (var i = 0; i < book.series.length; i++) {
            book.series[i] = book.series[i].withoutReminders();
          }
        }
        if (records) {
          book.categories.clear();
          book.cards.clear();
          book.accounts.clear();
        }
      },
      clearing: true,
      clearRecords: records,
    );
    for (final file in attachments.values) {
      await deleteAttachment(file);
    }
  }
  if (areas.contains(StorageArea.carts)) await carts.clear();
  if (areas.contains(StorageArea.calculators)) {
    final keys = store.box.keys
        .whereType<String>()
        .where((key) => key.startsWith('simulation/'))
        .toList();
    await store.box.deleteAll(keys);
  }
}

class StorageSelection extends StatefulWidget {
  final Store store;
  final CartStore carts;
  final bool synced;
  const StorageSelection(
    this.store,
    this.carts, {
    super.key,
    required this.synced,
  });
  @override
  State<StorageSelection> createState() => _StorageSelectionState();
}

class _StorageSelectionState extends State<StorageSelection> {
  final selected = <StorageArea>{};
  bool busy = false;
  bool get all => selected.length == StorageArea.values.length;

  Future<void> erase() async {
    final areas = Set.of(selected);
    final names = StorageArea.values
        .where(areas.contains)
        .map((a) => a.title)
        .join(', ');
    final cloud =
        widget.synced &&
        areas.any(
          (a) =>
              a == StorageArea.entries ||
              a == StorageArea.calendar ||
              a == StorageArea.records,
        );
    final prompt =
        'Apagar ${all ? "todos os dados listados" : names}?\n\n${cloud ? "A exclusão dos dados sincronizados será aplicada também nos outros aparelhos desta conta. " : ""}Esta ação não pode ser desfeita.';
    if (!await confirm(context, prompt) || !mounted) return;
    setState(() => busy = true);
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      await clearStorage(widget.store, widget.carts, areas);
      if (!mounted) return;
      setState(() => selected.clear());
      showMessage(
        overlay,
        cloud
            ? 'Dados apagados no aparelho. Confira o estado da sincronização no perfil.'
            : 'Dados selecionados apagados.',
        status: MessageStatus.success,
      );
    } catch (_) {
      if (mounted) {
        showMessage(
          overlay,
          'Não foi possível concluir a limpeza. Confira os dados antes de tentar novamente.',
          status: MessageStatus.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget option(StorageArea? area) {
    final checked = area == null ? all : selected.contains(area);
    void toggle() {
      if (busy) return;
      setState(() {
        if (area == null) {
          if (all) {
            selected.clear();
          } else {
            selected.addAll(StorageArea.values);
          }
        } else if (checked) {
          selected.remove(area);
        } else {
          selected.add(area);
        }
      });
    }

    return MergeSemantics(
      child: Semantics(
        checked: checked,
        enabled: !busy,
        child: RowCard(
          first: area == null,
          last: area == StorageArea.values.last,
          onTap: toggle,
          child: Row(
            spacing: Gap.l,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Gap.xs,
                  children: [
                    AppText(area?.title ?? 'Selecionar tudo', style: Type.lead),
                    if (area != null)
                      AppText(area.detail, style: Type.small, muted: true),
                  ],
                ),
              ),
              SelectionCircle(selected: checked),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      label(
        context,
        widget.synced
            ? 'Escolha o que apagar da conta atual. Seu login e a moeda corrente serão mantidos.'
            : 'Escolha o que apagar deste aparelho. A moeda corrente será mantida.',
      ),
      const SizedBox(height: Gap.m),
      IgnorePointer(
        ignoring: busy,
        child: Column(
          children: [
            option(null),
            for (final area in StorageArea.values) option(area),
          ],
        ),
      ),
      const SizedBox(height: Gap.l),
      if (busy)
        const Center(child: LoadingIndicator())
      else
        primary(
          all ? 'Apagar tudo' : 'Apagar selecionados',
          selected.isEmpty ? null : erase,
        ),
    ],
  );
}
