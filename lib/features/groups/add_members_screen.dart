import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../data/models/connection_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../groups/group_controller.dart';

class AddMembersScreen extends StatefulWidget {
  /// Se [groupId] for nulo, usa o grupo ativo no mapa.
  const AddMembersScreen({super.key, this.groupId});

  final String? groupId;

  @override
  State<AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<AddMembersScreen> {
  String? _id;
  Stream<List<ConnectionProfile>>? _connections;
  final Set<String> _busy = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_connections != null) return;
    final GroupController groups = context.services.groups;
    _id = widget.groupId ?? groups.activeGroup?.id;
    _connections = groups.watchConnections();
  }

  Future<void> _add(Group group, ConnectionProfile person) async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy.add(person.uid));
    try {
      await context.services.groups.addMember(group.id, person);
      if (mounted) {
        showAppSnack(context, l10n.groupMemberAdded(person.firstName));
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy.remove(person.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.groupAddPeople, divider: false),
      body: ListenableBuilder(
        listenable: groups,
        builder: (BuildContext context, _) {
          final Group? group = _id == null ? null : groups.groupById(_id!);
          if (group == null) return const SizedBox.shrink();
          return StreamBuilder<List<ConnectionProfile>>(
            stream: _connections,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<List<ConnectionProfile>> snapshot,
                ) {
                  final List<ConnectionProfile> people =
                      snapshot.data ?? const <ConnectionProfile>[];
                  if (people.isEmpty) {
                    return Center(
                      child: EmptyState(
                        icon: AppIcons.tabConnections,
                        title: l10n.groupAddNoConnectionsTitle,
                        message: l10n.groupAddNoConnectionsBody,
                      ),
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.only(
                      top: Spacings.sm,
                      bottom:
                          MediaQuery.paddingOf(context).bottom + Spacings.xl,
                    ),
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
                      for (final ConnectionProfile p in people)
                        _row(context, group, p),
                    ],
                  );
                },
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, Group group, ConnectionProfile person) {
    final AppLocalizations l10n = context.l10n;
    final bool inGroup = group.hasMember(person.uid);
    return AppListTile(
      key: ValueKey<String>('connection-${person.uid}'),
      leading: AppAvatar(
        seed: person.uid,
        initials: person.initials,
        photoUrl: person.photoUrl,
        size: Sizes.avatarSm,
      ),
      title: person.fullName,
      showDivider: false,
      subtitle: inGroup ? l10n.groupAddAlreadyIn : null,
      trailing: inGroup
          ? null
          : AppButton(
              key: ValueKey<String>('add-${person.uid}'),
              label: l10n.groupAddAction,
              expand: false,
              loading: _busy.contains(person.uid),
              onPressed: () => _add(group, person),
            ),
    );
  }
}
