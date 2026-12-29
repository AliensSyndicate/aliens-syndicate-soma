import 'package:flutter/material.dart';

import '../../design/organisms/card_stack.dart';
import '../../design/ui.dart';
import '../finance/data/store.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import '../finance/presentation/registry.dart';

void openBankAccounts(BuildContext context, Store store) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => BankAccountsPage(store)));
}

void openCreditCards(BuildContext context, Store store, String currency) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => CreditCardsPage(store, currency)),
  );
}

class BankAccountsPage extends StatelessWidget {
  final Store store;
  const BankAccountsPage(this.store, {super.key});

  Future<void> _openForm(BuildContext context, [Json? initial]) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => NewAccountPage(store, initial: initial),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CloseHeader(
              S.bankAccount,
              trailing: captionAction(
                onPressed: () => _openForm(context),
                title: S.create,
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final accounts = store.book.accounts;
                  if (accounts.isEmpty) {
                    return const Center(
                      child: EmptyState(message: S.noAccount),
                    );
                  }
                  return ListView(
                    padding: Pad.page,
                    children: [
                      ListCard([
                        for (final (index, account) in accounts.indexed)
                          _RecordRow(
                            first: index == 0,
                            last: index == accounts.length - 1,
                            glyph: Symbols.bank,
                            title: account['name'] as String? ?? '',
                            details: [
                              if ((account['bank'] as String? ?? '').isNotEmpty)
                                account['bank'] as String,
                              if (account['type'] is int)
                                account['type'] == 1 ? S.savings : S.checking,
                              if ((account['agency'] as String? ?? '')
                                  .isNotEmpty)
                                '${S.agency} ${account['agency']}',
                            ].join(' • '),
                            onTap: () => _openForm(context, account),
                          ),
                      ]),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreditCardsPage extends StatelessWidget {
  final Store store;
  final String currency;
  const CreditCardsPage(this.store, this.currency, {super.key});

  Future<void> _openForm(BuildContext context, [Json? initial]) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => NewCardPage(store, currency, initial: initial),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CloseHeader(
              S.creditCards,
              trailing: captionAction(
                onPressed: () => _openForm(context),
                title: S.create,
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final cards = store.book.cards;
                  if (cards.isEmpty) {
                    return const Center(child: EmptyState(message: S.noCard));
                  }
                  if (cards.length > 1) {
                    return ListView(
                      padding: Pad.page,
                      children: [
                        CardStack([
                          for (final card in cards)
                            stackedCard(
                              card,
                              currency,
                              () => _openForm(context, card),
                            ),
                        ]),
                      ],
                    );
                  }
                  return ListView(
                    padding: Pad.page,
                    children: [
                      ListCard([
                        for (final (index, card) in cards.indexed)
                          _RecordRow(
                            first: index == 0,
                            last: index == cards.length - 1,
                            glyph: Symbols.card,
                            title: card['name'] as String? ?? '',
                            details: [
                              if ((card['brand'] as String? ?? '').isNotEmpty)
                                card['brand'] as String,
                              if ((card['bank'] as String? ?? '').isNotEmpty)
                                card['bank'] as String,
                              if ((card['last'] as String? ?? '').isNotEmpty)
                                '•••• ${card['last']}',
                            ].join(' • '),
                            meta: [
                              if (card['limit'] is int)
                                '${S.limit} ${money(card['limit'] as int, currency)}',
                              if (card['due'] is int)
                                '${S.due} ${(card['due'] as int).toString().padLeft(2, '0')}',
                            ].join(' • '),
                            onTap: () => _openForm(context, card),
                          ),
                      ]),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  final bool first, last;
  final Glyph glyph;
  final String title, details, meta;
  final VoidCallback onTap;
  const _RecordRow({
    required this.first,
    required this.last,
    required this.glyph,
    required this.title,
    required this.details,
    this.meta = '',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => RowCard(
    first: first,
    last: last,
    onTap: onTap,
    child: Row(
      spacing: Gap.m,
      children: [
        IconCircle(
          glyph,
          size: Dim.avatar,
          iconSize: Dim.avatarIcon,
          color: InkTone.forest,
          background: context.surfaceAlt,
          borderColor: InkTone.transparent,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Gap.xxs,
            children: [
              AppText(
                title,
                style: Type.body.copyWith(
                  fontWeight: Weight.semibold,
                  color: context.ink,
                ),
              ),
              if (details.isNotEmpty)
                AppText(details, style: Type.small, muted: true),
              if (meta.isNotEmpty)
                AppText(meta, style: Type.small, muted: true),
            ],
          ),
        ),
        const Mark(
          Symbols.next,
          color: InkTone.navInactive,
          size: Dim.chevron,
        ),
      ],
    ),
  );
}
