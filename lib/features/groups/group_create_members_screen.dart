import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../data/models/connection_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// What the first step of creating a group collected.
class GroupDraft {
  const GroupDraft({required this.name, this.description = '', this.photo});

  final String name;
  final String description;
  final Uint8List? photo;
}

/// Second and last step of creating a group: pick members among the person's
/// connections, or create the group with nobody else and add them later.
/// Nothing exists until one of the two buttons is pressed. Pops `true` once
/// the group has been created.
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

  /// Everyone but the creator, who is always in.
  static const int _maxPicked = Circle.maxMembers - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connections ??= context.services.circles.watchConnections();
  }

  void _toggle(ConnectionProfile person, bool value) {
    if (value && _selected.length >= _maxPicked) {
      showAppSnack(context, context.l10n.errorGroupFull(Circle.maxMembers));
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

  /// Creates the group with the picked members ([withMembers]) or alone.
  Future<void> _create(
    List<ConnectionProfile> connections, {
    required bool withMembers,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final circles = context.services.circles;
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final GroupDraft draft = widget.draft;
    Circle group;
    try {
      group = await circles.createCircle(draft.name);
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showAppSnack(context, l10n.errorMessage(e));
      }
      return;
    }
    // The group exists from here on: whatever fails below leaves it created
    // and is reported, instead of undoing it.
    Object? failure;
    try {
      if (draft.description.trim().isNotEmpty) {
        await circles.updateGroup(group.id, description: draft.description);
      }
      if (draft.photo != null) {
        await circles.uploadGroupPhoto(group.id, draft.photo!);
      }
    } on Object catch (e) {
      failure = e;
    }
    if (withMembers) {
      for (final ConnectionProfile p in connections) {
        if (!_selected.contains(p.uid)) continue;
        try {
          await circles.addMember(group.id, p);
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
