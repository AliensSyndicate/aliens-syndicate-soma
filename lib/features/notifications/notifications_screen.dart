import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/localized_alert_texts.dart';
import '../../data/models/group_event.dart';
import '../../data/models/group_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/skeleton.dart';
import '../../bootstrap/layout_samples.dart';
import '../groups/group_controller.dart';
import '../home/home_controller.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.includeMockSamples = kLayoutSamples,
  });

  /// Amostras fictícias só para validar layout (`--dart-define=LAYOUT_SAMPLES=true`).
  final bool includeMockSamples;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Duration _window = Duration(days: 30);

  StreamSubscription<List<GroupEvent>>? _eventsSub;
  String? _subscribedGroupId;
  List<GroupEvent> _liveEvents = const <GroupEvent>[];

  /// Falso até a primeira resposta do grupo ativo (mostra skeleton).
  bool _eventsLoaded = false;

  @override
  void dispose() {
    _eventsSub?.cancel();
    super.dispose();
  }

  void _syncStream(GroupController groups) {
    final String? groupId = groups.activeGroup?.id;
    if (groupId == _subscribedGroupId) return;
    _subscribedGroupId = groupId;
    _eventsSub?.cancel();
    _eventsSub = null;
    _eventsLoaded = false;
    if (groupId == null) {
      if (_liveEvents.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _liveEvents = const <GroupEvent>[]);
        });
      }
      return;
    }
    _eventsSub = groups
        .recentEvents(_window)
        .listen(
          (List<GroupEvent> events) {
            if (!mounted) return;
            setState(() {
              _liveEvents = events;
              _eventsLoaded = true;
            });
          },
          onError: (Object _) {
            if (mounted) setState(() => _eventsLoaded = true);
          },
        );
  }

  List<GroupEvent> _notificationsFor(GroupController groups, DateTime now) {
    final String? uid = groups.uid;
    final List<GroupEvent> items = <GroupEvent>[
      for (final GroupEvent e in _liveEvents)
        if (_isNotificationEvent(e, uid)) e,
    ];
    if (widget.includeMockSamples) {
      final Set<GroupEventType> present = items
          .map((GroupEvent e) => e.type)
          .toSet();
      final String groupId = groups.activeGroup?.id ?? 'mock-group';
      final String groupName = groups.activeGroup?.name ?? 'Família';
      for (final GroupEvent sample in _mockSamples(
        now: now,
        groupId: groupId,
        groupName: groupName,
        targetUid: uid,
      )) {
        if (!present.contains(sample.type)) {
          items.add(sample);
        }
      }
    }
    items.sort(
      (GroupEvent a, GroupEvent b) => b.createdAt.compareTo(a.createdAt),
    );
    return items;
  }

  bool _isNotificationEvent(GroupEvent e, String? uid) {
    if (e.actorUid == uid) return false;
    return switch (e.type) {
      GroupEventType.checkIn ||
      GroupEventType.arrival ||
      GroupEventType.departure ||
      GroupEventType.lowBattery ||
      GroupEventType.destinationDeparted ||
      GroupEventType.destinationArrived ||
      GroupEventType.destinationEnded ||
      GroupEventType.destinationStopped ||
      GroupEventType.destinationDelayed ||
      GroupEventType.memberJoined => true,
      _ => false,
    };
  }

  List<GroupEvent> _mockSamples({
    required DateTime now,
    required String groupId,
    required String groupName,
    required String? targetUid,
  }) => <GroupEvent>[
    GroupEvent(
      id: 'mock-checkin',
      groupId: groupId,
      type: GroupEventType.checkIn,
      actorUid: 'mock-marina',
      actorName: 'Marina Costa',
      placeName: 'Parque Ibirapuera',
      address: 'Av. Pedro Álvares Cabral, São Paulo',
      groupName: groupName,
      createdAt: now.subtract(const Duration(minutes: 2)),
    ),
    GroupEvent(
      id: 'mock-arrival',
      groupId: groupId,
      type: GroupEventType.arrival,
      actorUid: 'mock-sofia',
      actorName: 'Sofia Almeida',
      placeName: 'Casa',
      groupName: groupName,
      createdAt: now.subtract(const Duration(minutes: 25)),
    ),
    GroupEvent(
      id: 'mock-departure',
      groupId: groupId,
      type: GroupEventType.departure,
      actorUid: 'mock-pedro',
      actorName: 'Pedro Santos',
      placeName: 'Trabalho',
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 1)),
    ),
    GroupEvent(
      id: 'mock-low-battery',
      groupId: groupId,
      type: GroupEventType.lowBattery,
      actorUid: 'mock-rafael',
      actorName: 'Rafael Lima',
      batteryLevel: 12,
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 2)),
    ),
    GroupEvent(
      id: 'mock-member-joined',
      groupId: groupId,
      type: GroupEventType.memberJoined,
      actorUid: 'mock-clara',
      actorName: 'Clara Nunes',
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
  ];

  (String title, String? subtitle) _copyFor(
    GroupEvent e,
    LocalizedAlertTexts texts,
    String fallbackGroup,
  ) {
    final String group = e.groupName ?? fallbackGroup;
    return switch (e.type) {
      GroupEventType.checkIn => (
        texts.checkInTitle(e.actorName),
        texts.checkInBody(e.placeName ?? e.address),
      ),
      GroupEventType.arrival => (
        texts.arrivedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.departure => (
        texts.leftTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.lowBattery => (
        texts.lowBatteryTitle(e.actorName),
        texts.lowBatteryBody(e.batteryLevel ?? 0),
      ),
      GroupEventType.destinationDeparted => (
        texts.destDepartedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.destinationArrived => (
        texts.destArrivedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.destinationEnded => (
        texts.destEndedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.destinationStopped => (
        texts.destStoppedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.destinationDelayed => (
        texts.destDelayedTitle(e.actorName, e.placeName ?? ''),
        texts.groupBody(group),
      ),
      GroupEventType.memberJoined => (
        texts.joinedTitle(e.actorName, group),
        texts.groupBody(group),
      ),
      _ => (e.actorName, e.message),
    };
  }

  String _initialsOf(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _onTapNotification(
    GroupEvent e,
    HomeController home,
    GroupController groups,
  ) {
    home.markNotificationRead(e.id);
    // Todos os eventos operacionais levam ao mapa, focando a pessoa quando conhecida.
    home.selectTab(HomeTab.home);
    if (groups.memberById(e.actorUid) != null) {
      home.selectMember(e.actorUid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    final HomeController home = context.services.home;
    final LocalizedAlertTexts texts = LocalizedAlertTexts(l10n);
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(
        title: l10n.notificationsTitle,
        showBack: false,
        centerTitle: false,
        divider: false,
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[groups, home]),
        builder: (BuildContext context, _) {
          _syncStream(groups);
          final DateTime now = DateTime.now();
          final List<GroupEvent> items = _notificationsFor(groups, now);
          final bool loading = groups.activeGroup == null
              ? !groups.groupsLoaded
              : !_eventsLoaded;
          if (items.isEmpty && loading) {
            return SkeletonList(
              count: 7,
              trailing: const SkeletonBox(width: 28, height: 12),
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
            );
          }
          if (items.isEmpty) {
            return Center(
              child: EmptyState(
                icon: AppIcons.notifications,
                title: l10n.notificationsEmptyTitle,
                message: l10n.notificationsEmptyBody,
              ),
            );
          }
          final String fallbackGroup = groups.activeGroup?.name ?? '';
          return ListView.builder(
            key: const ValueKey<String>('notifications-list'),
            // Já inclui o menu flutuante (extendBody no shell) e a área segura.
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: items.length,
            itemBuilder: (BuildContext context, int index) {
              final GroupEvent e = items[index];
              final GroupMember? member = groups.memberById(e.actorUid);
              final (String title, String? subtitle) = _copyFor(
                e,
                texts,
                fallbackGroup,
              );
              final bool unread = !home.isNotificationRead(e.id);
              return AppListTile(
                key: ValueKey<String>('notification-${e.id}'),
                backgroundColor: unread ? BackgroundColors.unread : null,
                showDivider: false,
                leading: AppAvatar(
                  seed: e.actorUid,
                  initials: member?.initials ?? _initialsOf(e.actorName),
                  photoUrl: e.actorPhotoUrl ?? member?.photoUrl,
                  size: Sizes.avatarMd,
                ),
                title: title,
                subtitle: subtitle,
                trailing: Text(
                  fmt.relative(e.createdAt, now),
                  style: TextStyles.caption,
                ),
                onTap: () => _onTapNotification(e, home, groups),
              );
            },
          );
        },
      ),
    );
  }
}
