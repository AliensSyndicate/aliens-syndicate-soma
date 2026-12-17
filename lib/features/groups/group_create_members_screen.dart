import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../domain/plus/plus_plans.dart';
import '../plus/plus_controller.dart';
import '../plus/plus_upsell_sheet.dart';
import '../../data/models/connection_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

class GroupDraft {
  const GroupDraft({
    required this.name,
    this.description = '',
    this.photo,
    this.plusTier,
  });

  final String name;
  final String description;
  final Uint8List? photo;

  /// Faixa Plus escolhida; a compra acontece depois que o grupo é criado.
  final PlusTier? plusTier;
}

/// Retorna `true` ao concluir a criação do grupo.
class GroupCreateMembersScreen extends StatefulWidget {
  const GroupCreateMembersScreen({super.key, required this.draft});

  final GroupDraft draft;

  @override
  State<GroupCreateMembersScreen> createState() =>
      _GroupCreateMembersScreenState();
}

class _GroupCreateMembersScreenState extends State<GroupCreateMembersScreen> {
  final Set<String> _selected = <String>{};
  Stream<List<ConnectionProfile>>? _connections;
  bool _busy = false;

  /// Exclui o criador, que já entra automaticamente.
  int get _maxPicked =>
      (widget.draft.plusTier?.maxMembers ?? Group.maxMembers) - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connections ??= context.services.groups.watchConnections();
  }

  void _toggle(ConnectionProfile person, bool value) {
    if (value && _selected.length >= _maxPicked) {
      final PlusTier? plus = widget.draft.plusTier;
      showAppSnack(
        context,
        plus == null
            ? context.l10n.errorGroupFull(Group.maxMembers)
            : context.l10n.plusTierPeople(plus.maxMembers),
      );
      return;
    }
    setState(() {
      if (value) {
        _selected.add(person.uid);
      } else {
        _selected.remove(person.uid);
      }
    });
  }

  Future<void> _create(
    List<ConnectionProfile> connections, {
    required bool withMembers,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final groups = context.services.groups;
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final GroupDraft draft = widget.draft;
    Group group;
    try {
      group = await groups.createGroup(draft.name);
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showAppSnack(context, l10n.errorMessage(e));
      }
      return;
    }
    // O grupo já foi criado: falhas seguintes apenas exibem erro sem desfazer a criação.
    Object? failure;
    try {
      if (draft.description.trim().isNotEmpty) {
        await groups.updateGroup(group.id, description: draft.description);
      }
      if (draft.photo != null) {
        await groups.uploadGroupPhoto(group.id, draft.photo!);
      }
    } on Object catch (e) {
      failure = e;
    }
    if (withMembers) {
      for (final ConnectionProfile p in connections) {
        if (!_selected.contains(p.uid)) continue;
        try {
          await groups.addMember(group.id, p);
        } on Object catch (e) {
          failure = e;
        }
      }
    }
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.errorMessage(failure))),
      );
    }
    // Grupo Plus: só depois de existir (e já com os membros) vai à loja. Se a
    // compra não sair, ele continua como grupo comum e pode virar Plus depois.
    final PlusTier? plusTier = draft.plusTier;
    if (plusTier != null && mounted) {
      final PlusPurchaseResult? r = await purchasePlus(
        context,
        groupId: group.id,
        tier: plusTier,
      );
      if (r == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.groupCreatePlusFailed)));
      }
    }
    if (navigator.mounted) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.groupAddPeople, divider: false),
      body: StreamBuilder<List<ConnectionProfile>>(
        stream: _connections,
        builder:
            (
              BuildContext context,
              AsyncSnapshot<List<ConnectionProfile>> snapshot,
            ) {
              final List<ConnectionProfile> people =
                  snapshot.data ?? const <ConnectionProfile>[];
              final bool picked = _selected.isNotEmpty;
              return Column(
                children: <Widget>[
                  Expanded(
                    child: people.isEmpty
                        ? Center(
                            child: EmptyState(
                              icon: AppIcons.tabConnections,
                              title: l10n.groupAddNoConnectionsTitle,
                              message: l10n.groupCreateNoConnections,
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.only(top: Spacings.sm),
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Spacings.lg,
                                  vertical: Spacings.sm,
                                ),
                                child: Text(
                                  l10n.groupAddConnectionsOnly,
                                  style: TextStyles.caption,
                                ),
                              ),
                              for (final ConnectionProfile p in people) _row(p),
                            ],
                          ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      Spacings.lg,
                      Spacings.sm,
                      Spacings.lg,
                      MediaQuery.paddingOf(context).bottom + Spacings.md,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (picked) ...<Widget>[
                          AppButton(
                            key: const ValueKey<String>('group-create'),
                            label: l10n.groupCreateWithMembers(
                              _selected.length,
                            ),
                            loading: _busy,
                            onPressed: () => _create(people, withMembers: true),
                          ),
                          const SizedBox(height: Spacings.sm),
                        ],
                        AppButton(
                          key: const ValueKey<String>('group-create-alone'),
                          label: l10n.groupCreateWithoutMembers,
                          variant: picked
                              ? AppButtonVariant.text
                              : AppButtonVariant.primary,
                          loading: _busy && !picked,
                          onPressed: _busy
                              ? null
                              : () => _create(people, withMembers: false),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
      ),
    );
  }

  Widget _row(ConnectionProfile person) {
    final bool picked = _selected.contains(person.uid);
    return AppListTile(
      key: ValueKey<String>('pick-${person.uid}'),
      leading: AppAvatar(
        seed: person.uid,
        initials: person.initials,
        photoUrl: person.photoUrl,
        size: Sizes.avatarSm,
      ),
      title: person.fullName,
      showDivider: false,
      onTap: () => _toggle(person, !picked),
      trailing: AppCheckbox(
        value: picked,
        onChanged: (bool v) => _toggle(person, v),
      ),
    );
  }
}
