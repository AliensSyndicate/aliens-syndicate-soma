import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/localized_alert_texts.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/circle_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../circles/circle_controller.dart';
import '../home/home_controller.dart';

/// Notifications inbox following the standard list-screen pattern.
///
/// Unread items use a darker row background ([BackgroundColors.unread]) and
/// return to the default background once tapped. Tapping an item opens its
/// target check-in or comments thread.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.includeMockSamples = true});

  /// Temporarily seeds one mocked notification of each type so the layout can
  /// be validated before live notifications are populated.
  final bool includeMockSamples;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Duration _window = Duration(days: 30);

  StreamSubscription<List<CircleEvent>>? _eventsSub;
  String? _subscribedCircleId;
  List<CircleEvent> _liveEvents = const <CircleEvent>[];

  @override
  void dispose() {
    _eventsSub?.cancel();
    super.dispose();
  }

  void _syncStream(CircleController circles) {
    final String? circleId = circles.activeCircle?.id;
    if (circleId == _subscribedCircleId) return;
    _subscribedCircleId = circleId;
    _eventsSub?.cancel();
    _eventsSub = null;
    if (circleId == null) {
      if (_liveEvents.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _liveEvents = const <CircleEvent>[]);
        });
      }
      return;
    }
    _eventsSub = circles.recentEvents(_window).listen((
      List<CircleEvent> events,
    ) {
      if (!mounted) return;
      setState(() => _liveEvents = events);
    });
  }

  List<CircleEvent> _notificationsFor(CircleController circles, DateTime now) {
    final String? uid = circles.uid;
    final List<CircleEvent> items = <CircleEvent>[
      for (final CircleEvent e in _liveEvents)
        if (_isNotificationEvent(e, uid)) e,
    ];
    if (widget.includeMockSamples) {
      final Set<CircleEventType> present = items
          .map((CircleEvent e) => e.type)
          .toSet();
      final String circleId = circles.activeCircle?.id ?? 'mock-circle';
      final String groupName = circles.activeCircle?.name ?? 'Família';
      for (final CircleEvent sample in _mockSamples(
        now: now,
        circleId: circleId,
        groupName: groupName,
        targetUid: uid,
      )) {
        if (!present.contains(sample.type)) {
          items.add(sample);
        }
      }
    }
    items.sort((CircleEvent a, CircleEvent b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  bool _isNotificationEvent(CircleEvent e, String? uid) {
    if (e.actorUid == uid) return false;
    return switch (e.type) {
      CircleEventType.checkIn ||
      CircleEventType.arrival ||
      CircleEventType.departure ||
      CircleEventType.lowBattery ||
      CircleEventType.memberJoined => true,
      CircleEventType.commentReply => e.targetUid == uid,
      _ => false,
    };
  }

  List<CircleEvent> _mockSamples({
    required DateTime now,
    required String circleId,
    required String groupName,
    required String? targetUid,
  }) => <CircleEvent>[
    CircleEvent(
      id: 'mock-checkin',
      circleId: circleId,
      type: CircleEventType.checkIn,
      actorUid: 'mock-marina',
      actorName: 'Marina Costa',
      placeName: 'Parque Ibirapuera',
      address: 'Av. Pedro Álvares Cabral, São Paulo',
      groupName: groupName,
      createdAt: now.subtract(const Duration(minutes: 2)),
    ),
    CircleEvent(
      id: 'mock-comment-reply',
      circleId: circleId,
      type: CircleEventType.commentReply,
      actorUid: 'mock-lucas',
      actorName: 'Lucas Ferreira',
      targetUid: targetUid,
      targetEventId: 'mock-checkin',
      message: 'Chego aí em 10 minutos!',
      groupName: groupName,
      createdAt: now.subtract(const Duration(minutes: 8)),
    ),
    CircleEvent(
      id: 'mock-arrival',
      circleId: circleId,
      type: CircleEventType.arrival,
      actorUid: 'mock-sofia',
      actorName: 'Sofia Almeida',
      placeName: 'Casa',
      groupName: groupName,
      createdAt: now.subtract(const Duration(minutes: 25)),
    ),
    CircleEvent(
      id: 'mock-departure',
      circleId: circleId,
      type: CircleEventType.departure,
      actorUid: 'mock-pedro',
      actorName: 'Pedro Santos',
      placeName: 'Trabalho',
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 1)),
    ),
    CircleEvent(
      id: 'mock-low-battery',
      circleId: circleId,
      type: CircleEventType.lowBattery,
      actorUid: 'mock-rafael',
      actorName: 'Rafael Lima',
      batteryLevel: 12,
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 2)),
    ),
    CircleEvent(
      id: 'mock-member-joined',
      circleId: circleId,
      type: CircleEventType.memberJoined,
      actorUid: 'mock-clara',
      actorName: 'Clara Nunes',
      groupName: groupName,
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
  ];

  (String title, String? subtitle) _copyFor(
    CircleEvent e,
    LocalizedAlertTexts texts,
    String fallbackGroup,
  ) {
    final String group = e.groupName ?? fallbackGroup;
    return switch (e.type) {
      CircleEventType.checkIn => (
        texts.checkInTitle(e.actorName),
        texts.checkInBody(e.placeName ?? e.address),
      ),
      CircleEventType.commentReply => (
        texts.commentReplyTitle(e.actorName),
        e.message,
      ),
      CircleEventType.arrival => (
        texts.arrivedTitle(e.actorName, e.placeName ?? ''),
        texts.circleBody(group),
      ),
      CircleEventType.departure => (
        texts.leftTitle(e.actorName, e.placeName ?? ''),
        texts.circleBody(group),
      ),
      CircleEventType.lowBattery => (
        texts.lowBatteryTitle(e.actorName),
        texts.lowBatteryBody(e.batteryLevel ?? 0),
      ),
      CircleEventType.memberJoined => (
        texts.joinedTitle(e.actorName, group),
        texts.circleBody(group),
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
    CircleEvent e,
    HomeController home,
    CircleController circles,
  ) {
    home.markNotificationRead(e.id);
    if (e.type == CircleEventType.commentReply) {
      home.openFeedEvent(e.targetEventId ?? e.id, openComments: true);
    } else if (e.type == CircleEventType.checkIn) {
      home.openFeedEvent(e.id, openComments: false);
    } else if (circles.memberById(e.actorUid) != null) {
      home.selectTab(HomeTab.home);
      home.selectMember(e.actorUid);
    } else {
      home.openFeedEvent(e.targetEventId ?? e.id, openComments: false);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    final HomeController home = context.services.home;
    final LocalizedAlertTexts texts = LocalizedAlertTexts(l10n);
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppScreenHeader(
              title: l10n.notificationsTitle,
              backKey: const ValueKey<String>('notifications-back'),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge(<Listenable>[circles, home]),
                builder: (BuildContext context, _) {
                  _syncStream(circles);
                  final DateTime now = DateTime.now();
                  final List<CircleEvent> items = _notificationsFor(
                    circles,
                    now,
                  );
                  if (items.isEmpty) {
                    return Center(
                      child: EmptyState(
                        icon: AppIcons.notifications,
                        title: l10n.notificationsEmptyTitle,
                        message: l10n.notificationsEmptyBody,
                      ),
                    );
                  }
                  final String fallbackGroup = circles.activeCircle?.name ?? '';
                  return ListView.builder(
                    key: const ValueKey<String>('notifications-list'),
                    itemCount: items.length,
                    itemBuilder: (BuildContext context, int index) {
                      final CircleEvent e = items[index];
                      final CircleMember? member = circles.memberById(
                        e.actorUid,
                      );
                      final (String title, String? subtitle) = _copyFor(
                        e,
                        texts,
                        fallbackGroup,
                      );
                      final bool unread = !home.isNotificationRead(e.id);
                      return AppListTile(
                        key: ValueKey<String>('notification-${e.id}'),
                        backgroundColor: unread
                            ? BackgroundColors.unread
                            : null,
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
                        onTap: () => _onTapNotification(e, home, circles),
                      );
                    },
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
