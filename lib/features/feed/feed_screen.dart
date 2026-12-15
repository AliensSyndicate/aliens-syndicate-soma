import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../app/app_services.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/rastro.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../../services/notifications/publish_notification_runner.dart';
import '../../services/permissions/permission_service.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/floating_map_button.dart';
import '../../shared/widgets/map_camera_animator.dart';
import '../../shared/widgets/map_markers.dart';
import '../../shared/widgets/map_pin_layer.dart';
import '../../shared/widgets/permission_sheet.dart';
import '../circles/circle_controller.dart';
import '../home/home_controller.dart';
import '../home/home_feed_map_stage.dart';
import '../rastro/rastro_controller.dart';
import '../rastro/rastro_record_screen.dart';
import '../rastro/rastro_reels_screen.dart';
import '../rastro/widgets/rastro_stories_header.dart';
import 'check_in_controller.dart';
import 'check_in_feed_item.dart';
import 'widgets/check_in_comments_sheet.dart';
import 'widgets/check_in_feed_card.dart';
import 'widgets/check_in_sheet.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    this.items,
    this.onActiveCheckInChanged,
    this.rastroVideoBuilder,
    this.sharedMap,
    this.focusSignal,
  });

  final List<CheckInFeedItem>? items;
  final ValueChanged<CheckInFeedItem>? onActiveCheckInChanged;
  final RastroVideoBuilder? rastroVideoBuilder;
  final SharedMapHandle? sharedMap;
  final ValueListenable<MapFocusRequest?>? focusSignal;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen>
    with SingleTickerProviderStateMixin {
  MapController? _localMap;
  MapCameraAnimator? _localCamera;
  bool _localMapReady = false;
  int _handledFocusSignal = 0;

  MapController get _map =>
      widget.sharedMap?.controller ?? (_localMap ??= MapController());

  MapCameraAnimator get _camera =>
      widget.sharedMap?.camera ??
      (_localCamera ??= MapCameraAnimator(controller: _map, vsync: this));

  bool get _mapReady => widget.sharedMap?.isReady ?? _localMapReady;
  bool get _isMapActive => widget.sharedMap?.isActiveTab(HomeTab.feed) ?? true;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _feedViewportKey = GlobalKey();
  final Map<String, GlobalKey> _cardKeys = <String, GlobalKey>{};
  final Map<String, CheckInReaction?> _localReactions =
      <String, CheckInReaction?>{};

  StreamSubscription<List<CircleEvent>>? _eventsSub;
  String? _subscribedCircleId;
  List<CheckInFeedItem> _streamItems = const <CheckInFeedItem>[];

  int _activeIndex = 0;
  int _handledFeedFocus = 0;
  bool _initialFramed = false;
  bool _isScrolling = false;
  bool _isSnapping = false;

  /// Fração superior da tela reservada ao mapa e pino ativo; o restante exibe o feed.
  static const double _mapHeaderFraction = 0.36;

  /// Faixa superior onde o card que sai da tela esmaece gradualmente sem afetar os abaixo.
  static const double _topFadeHeight = 56;
  static const Duration _feedWindow = Duration(days: 30);

  List<CheckInFeedItem> get _items => widget.items ?? _streamItems;

  @override
  void initState() {
    super.initState();
    widget.focusSignal?.addListener(_onFocusSignal);
  }

  void _onFocusSignal() {
    final MapFocusRequest? req = widget.focusSignal?.value;
    if (req == null || req.id == _handledFocusSignal) return;
    _handledFocusSignal = req.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady || !_isMapActive) return;
      final HomeController home = context.services.home;
      if (home.feedFocusRequest != _handledFeedFocus) return;
      if (_items.isNotEmpty) {
        _initialFramed = true;
        _focusCheckIn(_items[_activeIndex], animate: req.animate);
      } else {
        final GeoCoordinate? fallback = _fallbackCenter(
          context.services.circles,
        );
        if (fallback != null) {
          _camera.fit(
            CameraFit.coordinates(
              coordinates: <GeoCoordinate>[fallback].map(toLatLng).toList(),
              padding: _visibleMapInsets(),
              maxZoom: MapTokens.memberFocusZoom,
            ),
            animate: req.animate && !reduceMotion(context),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    widget.focusSignal?.removeListener(_onFocusSignal);
    _eventsSub?.cancel();
    _localCamera?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusSignal != widget.focusSignal) {
      oldWidget.focusSignal?.removeListener(_onFocusSignal);
      widget.focusSignal?.addListener(_onFocusSignal);
    }
    if (widget.items != null) {
      _eventsSub?.cancel();
      _eventsSub = null;
      _subscribedCircleId = null;
    }
    _clampActiveIndex();
    if (oldWidget.items != widget.items && _items.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_mapReady || !_isMapActive) return;
        _focusCheckIn(_items[_activeIndex], animate: true);
      });
    }
  }

  void _clampActiveIndex() {
    if (_items.isEmpty) {
      _activeIndex = 0;
    } else if (_activeIndex >= _items.length) {
      _activeIndex = _items.length - 1;
    }
  }

  void _syncEventStream(CircleController circles) {
    if (widget.items != null) return;
    final String? circleId = circles.activeCircle?.id;
    if (circleId == _subscribedCircleId) return;
    _subscribedCircleId = circleId;
    _eventsSub?.cancel();
    _eventsSub = null;
    if (circleId == null) {
      if (_streamItems.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _streamItems = const <CheckInFeedItem>[];
            _activeIndex = 0;
          });
        });
      }
      return;
    }
    _eventsSub = circles.recentEvents(_feedWindow).listen((
      List<CircleEvent> events,
    ) {
      if (!mounted) return;
      final List<CheckInFeedItem> next = <CheckInFeedItem>[
        for (final CircleEvent e in events)
          if (CheckInFeedItem.fromEvent(
                e,
                member: circles.memberById(e.actorUid),
              )
              case final CheckInFeedItem item)
            item,
      ];
      final bool wasEmpty = _streamItems.isEmpty;
      setState(() {
        _streamItems = next;
        _clampActiveIndex();
      });
      if (wasEmpty && next.isNotEmpty && _mapReady && _isMapActive) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _items.isEmpty || !_isMapActive) return;
          _initialFramed = true;
          _focusCheckIn(_items[_activeIndex], animate: true);
        });
      }
    });
  }

  GlobalKey _keyFor(String id) => _cardKeys.putIfAbsent(id, GlobalKey.new);

  /// Margens para centralizar o pino ativo na área visível do mapa acima do feed.
  EdgeInsets _visibleMapInsets() {
    final Size screen = MediaQuery.sizeOf(context);
    // A barra de Rastros flutua sobre o topo do mapa, então o pino centraliza abaixo dela.
    final double topInset =
        MediaQuery.paddingOf(context).top +
        Spacings.sm +
        RastroStoriesHeader.height;
    final double feedHeight = _items.isEmpty
        ? MediaQuery.paddingOf(context).bottom + Spacings.lg + 112
        : screen.height * (1 - _mapHeaderFraction);
    return EdgeInsets.fromLTRB(
      MapTokens.fitPadding,
      topInset + MapTokens.fitPadding,
      MapTokens.fitPadding,
      feedHeight + MapTokens.fitPadding,
    );
  }

  void _focusCheckIn(CheckInFeedItem item, {required bool animate}) {
    if (!_mapReady) return;
    _camera.fit(
      CameraFit.coordinates(
        coordinates: <GeoCoordinate>[item.coordinate].map(toLatLng).toList(),
        padding: _visibleMapInsets(),
        maxZoom: MapTokens.memberFocusZoom,
      ),
      animate: animate && !reduceMotion(context),
    );
  }

  double _cardTopOverflow(String id) {
    final RenderBox? viewport =
        _feedViewportKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? card =
        _cardKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null ||
        card == null ||
        !viewport.hasSize ||
        !card.hasSize) {
      return 0;
    }
    final double contentTop =
        viewport.localToGlobal(Offset.zero).dy + _topFadeHeight + Spacings.xs;
    final double cardTop = card.localToGlobal(Offset.zero).dy;
    if (cardTop >= contentTop) return 0;
    return contentTop - cardTop;
  }

  void _onScrollEnd() {
    if (_isScrolling) return;
    if (_isSnapping) {
      setState(() => _isSnapping = false);
      return;
    }
    final List<CheckInFeedItem> items = _items;
    if (items.isEmpty) return;
    final RenderBox? viewport =
        _feedViewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.hasSize) return;
    final double contentTop =
        viewport.localToGlobal(Offset.zero).dy + _topFadeHeight + Spacings.xs;

    int? topIndex;
    double? topCardY;
    double bestDistance = double.infinity;

    for (int i = 0; i < items.length; i++) {
      final RenderBox? card =
          _cardKeys[items[i].id]?.currentContext?.findRenderObject()
              as RenderBox?;
      if (card == null || !card.hasSize) continue;
      final double cardTop = card.localToGlobal(Offset.zero).dy;
      // Ignora cards já além da metade da faixa superior de esmaecimento.
      if (cardTop <= contentTop - _topFadeHeight * 0.5) continue;
      final double distance = (cardTop - contentTop).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        topIndex = i;
        topCardY = cardTop;
      }
    }

    if (topIndex == null) {
      setState(() {});
      return;
    }

    if (topCardY != null && _scroll.hasClients) {
      final double delta = topCardY - contentTop;
      final double targetOffset = (_scroll.offset + delta).clamp(
        _scroll.position.minScrollExtent,
        _scroll.position.maxScrollExtent,
      );
      if ((targetOffset - _scroll.offset).abs() > 1.5) {
        _isSnapping = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll.hasClients) {
            _isSnapping = false;
            return;
          }
          _scroll.animateTo(
            targetOffset,
            duration: MotionDurations.fast,
            curve: MotionCurves.standard,
          );
        });
      }
    }

    if (topIndex == _activeIndex) {
      setState(() {});
      return;
    }
    setState(() => _activeIndex = topIndex!);
    final CheckInFeedItem active = items[_activeIndex];
    _focusCheckIn(active, animate: true);
    widget.onActiveCheckInChanged?.call(active);
  }

  GeoCoordinate? _fallbackCenter(CircleController circles) {
    final String? uid = circles.uid;
    final CircleMember? me = uid == null ? null : circles.memberById(uid);
    if (me?.location != null) return me!.location!.coordinate;
    final String? circleId = circles.activeCircle?.id;
    if (circleId != null) {
      return circles.lastOwnLocationIn(circleId)?.coordinate;
    }
    return null;
  }

  List<MapPin> _buildPins(CircleController circles) {
    final List<CheckInFeedItem> items = _items;
    if (items.isEmpty) return const <MapPin>[];
    final CheckInFeedItem active = items[_activeIndex.clamp(0, items.length - 1)];
    final bool isSelf = active.authorUid == circles.uid;
    return <MapPin>[
      MapPin(
        id: active.id,
        coordinate: active.coordinate,
        isSelf: isSelf,
        selected: true,
        sharing: isSelf ? circles.sharingAnywhere : true,
        child: MemberMarker(
          seed: active.authorUid,
          initials: active.authorInitials,
          photoUrl: active.authorPhotoUrl,
          isSelf: isSelf,
          sharing: isSelf ? circles.sharingAnywhere : true,
        ),
      ),
    ];
  }

  Future<void> _openCheckInSheet() async {
    final CheckInSubmission? submission = await showCheckInSheet(context);
    if (submission == null || !mounted) return;
    final AppServices services = context.services;
    final AppLocalizations l10n = context.l10n;
    // Publica em segundo plano para liberar o Feed imediatamente com notificação de progresso.
    unawaited(
      PublishNotificationRunner.run<CircleEvent?>(
        notifications: services.backends.notifications,
        inProgressTitle: l10n.notifPublishingCheckInTitle,
        inProgressBody: l10n.notifPublishingBody,
        doneTitle: l10n.notifCheckInPublishedTitle,
        doneBody: submission.place.name.isNotEmpty
            ? submission.place.name
            : l10n.notifCheckInPublishedBody,
        failedTitle: l10n.notifPublishFailedTitle,
        failedBody: l10n.checkInFailed,
        task: () => CheckInController.publishSubmission(
          submission,
          circles: services.circles,
          events: services.backends.events,
          rastros: services.rastros,
        ),
      ),
    );
  }

  Future<void> _openRastroRecorder() async {
    final bool granted = await ensureAppPermission(
      context,
      AppPermission.camera,
    );
    if (!granted || !mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const RastroRecordScreen(),
      ),
    );
  }

  /// O visualizador reutiliza as reações e comentários do check-in vinculado ao Rastro.
  CheckInFeedItem? _checkInForRastro(Rastro rastro) {
    for (final CheckInFeedItem item in _items) {
      if (item.rastroId == rastro.id) return item;
    }
    return null;
  }

  CheckInReaction? _reactionFor(CheckInFeedItem item) {
    if (_localReactions.containsKey(item.id)) return _localReactions[item.id];
    final String? uid = context.services.circles.uid;
    return uid == null ? null : item.reactions[uid];
  }

  void _setReaction(CheckInFeedItem item, CheckInReaction? reaction) {
    if (mounted) setState(() => _localReactions[item.id] = reaction);
  }

  void _openRastroReels(RastroController rastros, String startingAuthorUid) {
    final ({List<Rastro> playlist, int initialIndex}) built =
        RastroRules.buildReelsPlaylist(
          groups: rastros.allAuthorGroups,
          startingAuthorUid: startingAuthorUid,
          seenIds: rastros.seenIds,
        );
    if (built.playlist.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RastroReelsScreen(
          initialPlaylist: built.playlist,
          initialIndex: built.initialIndex,
          videoBuilder: widget.rastroVideoBuilder,
          checkInFor: _checkInForRastro,
          reactionFor: _reactionFor,
          onReact: _setReaction,
        ),
      ),
    );
  }

  void _openRastroFromCheckIn(
    RastroController rastros,
    CheckInFeedItem item,
  ) {
    final String? videoUrl = item.rastroVideoUrl;
    if (videoUrl == null || videoUrl.isEmpty) return;
    final Rastro target =
        (item.rastroId != null ? rastros.findById(item.rastroId!) : null) ??
        Rastro(
          id: item.rastroId ?? item.id,
          circleId: context.services.circles.activeCircle?.id ?? '',
          authorUid: item.authorUid,
          authorName: item.authorName,
          authorPhotoUrl: item.authorPhotoUrl,
          videoUrl: videoUrl,
          thumbnailUrl: item.rastroThumbnailUrl,
          storagePath: '',
          durationMs: RastroRules.targetDuration.inMilliseconds,
          createdAt: item.createdAt,
          expiresAt: RastroRules.computeExpiresAt(item.createdAt),
          placeName: item.placeName,
          address: item.address,
          coordinate: item.coordinate,
        );
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RastroReelsScreen(
          initialPlaylist: <Rastro>[target],
          initialIndex: 0,
          videoBuilder: widget.rastroVideoBuilder,
          checkInFor: _checkInForRastro,
          reactionFor: _reactionFor,
          onReact: _setReaction,
        ),
      ),
    );
  }

  void _handlePendingFeedEvent(
    HomeController home,
    CircleController circles,
    Formatters fmt,
  ) {
    if (home.feedFocusRequest == _handledFeedFocus) return;
    _handledFeedFocus = home.feedFocusRequest;
    final String? targetId = home.pendingFeedEventId;
    final bool openComments = home.pendingFeedOpenComments;
    home.clearPendingFeedEvent();
    if (targetId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _items.isEmpty) return;
      int idx = _items.indexWhere((CheckInFeedItem i) => i.id == targetId);
      if (idx < 0) idx = 0;
      final CheckInFeedItem target = _items[idx];
      setState(() => _activeIndex = idx);
      _focusCheckIn(target, animate: true);
      final BuildContext? cardCtx = _cardKeys[target.id]?.currentContext;
      if (cardCtx != null) {
        Scrollable.ensureVisible(
          cardCtx,
          duration: MotionDurations.fast,
          curve: MotionCurves.standard,
        );
      }
      if (openComments) {
        showCheckInCommentsSheet(
          context,
          item: target,
          circles: circles,
          fmt: fmt,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final CircleController circles = context.services.circles;
    final RastroController rastros = context.services.rastros;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      context.l10n,
      context.services.settings.value.distanceUnit,
    );
    final HomeController home = context.services.home;
    final DateTime now = DateTime.now();

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        circles,
        home,
        rastros,
        context.services.settings,
      ]),
      builder: (BuildContext context, _) {
        _syncEventStream(circles);
        _handlePendingFeedEvent(home, circles, fmt);
        final List<CheckInFeedItem> items = _items;
        final GeoCoordinate? initialCenter = items.isNotEmpty
            ? items[_activeIndex].coordinate
            : _fallbackCenter(circles);
        final double bottomInset =
            MediaQuery.paddingOf(context).bottom + Spacings.lg;
        final double feedTop =
            MediaQuery.sizeOf(context).height * _mapHeaderFraction;

        final MapLayerSpec mapSpec = MapLayerSpec(
          initialCenter: initialCenter,
          initialZoom: MapTokens.memberFocusZoom,
          pins: _buildPins(circles),
          clusterBuilder: (BuildContext context, List<MapPin> members) =>
              ClusterMarker(
                count: members.length,
                sharing: true,
                avatars: <ClusterAvatar>[
                  for (final MapPin pin in members)
                    if (items
                        .where((CheckInFeedItem x) => x.id == pin.id)
                        .firstOrNull
                        case final CheckInFeedItem item)
                      ClusterAvatar(
                        seed: item.authorUid,
                        initials: item.authorInitials,
                        photoUrl: item.authorPhotoUrl,
                      ),
                ],
              ),
        );
        widget.sharedMap?.updateLayer(HomeTab.feed, mapSpec);

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (widget.sharedMap == null)
              Positioned.fill(
                child: AppMap(
                  controller: _map,
                  style: context.services.settings.value.mapStyle,
                  initialCenter: mapSpec.initialCenter,
                  initialZoom: mapSpec.initialZoom,
                  pins: mapSpec.pins,
                  clusterBuilder: mapSpec.clusterBuilder,
                ),
              ),
            if (widget.sharedMap == null)
              Builder(
                builder: (_) {
                  if (!_localMapReady) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      _localMapReady = true;
                      if (!_initialFramed && _items.isNotEmpty) {
                        _initialFramed = true;
                        _focusCheckIn(_items[_activeIndex], animate: false);
                      }
                    });
                  }
                  return const SizedBox.shrink();
                },
              ),
            if (items.isEmpty)
              Positioned(
                left: Spacings.lg,
                right: Spacings.lg,
                bottom: bottomInset + Sizes.floatingButton + Spacings.lg,
                child: const CheckInEmptyCard(),
              )
            else
              Positioned(
                key: _feedViewportKey,
                top: (feedTop - _topFadeHeight).clamp(0, feedTop),
                left: 0,
                right: 0,
                bottom: 0,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double minBottomPadding =
                        bottomInset + Sizes.floatingButton + Spacings.xl;
                    final RenderBox? lastCardBox =
                        _cardKeys[items.last.id]?.currentContext
                            ?.findRenderObject() as RenderBox?;
                    final double lastCardHeight =
                        lastCardBox != null && lastCardBox.hasSize
                        ? lastCardBox.size.height
                        : 180;
                    // Garante espaço inferior suficiente para o último post encaixar no topo do feed.
                    final double topAlignedBottomPadding = math.max(
                      minBottomPadding,
                      constraints.maxHeight -
                          _topFadeHeight -
                          Spacings.xs -
                          lastCardHeight,
                    );
                    return NotificationListener<ScrollNotification>(
                      onNotification: (ScrollNotification notification) {
                        if (notification is ScrollStartNotification) {
                          if (notification.dragDetails != null) {
                            _isSnapping = false;
                          }
                          if (!_isScrolling) {
                            setState(() => _isScrolling = true);
                          }
                        } else if (notification is ScrollEndNotification) {
                          _isScrolling = false;
                          _onScrollEnd();
                        }
                        return false;
                      },
                      child: ListView.separated(
                        key: const ValueKey<String>('feed-list'),
                        controller: _scroll,
                        padding: EdgeInsets.fromLTRB(
                          Spacings.lg,
                          _topFadeHeight + Spacings.xs,
                          Spacings.lg,
                          topAlignedBottomPadding,
                        ),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Spacings.md),
                    itemBuilder: (BuildContext context, int index) {
                      final CheckInFeedItem item = items[index];
                      final String? currentUid = circles.uid;
                      final CheckInReaction? myReaction =
                          _localReactions.containsKey(item.id)
                          ? _localReactions[item.id]
                          : (currentUid == null
                                ? null
                                : item.reactions[currentUid]);
                      final bool hidePreviousAtRest =
                          !_isScrolling && !_isSnapping && index < _activeIndex;
                      return KeyedSubtree(
                        key: _keyFor(item.id),
                        child: ListenableBuilder(
                          listenable: _scroll,
                          builder: (BuildContext context, Widget? child) {
                            if (!_isScrolling &&
                                !_isSnapping &&
                                index >= _activeIndex) {
                              return child!;
                            }
                            final double passed = _cardTopOverflow(item.id);
                            if (passed <= 2.0) return child!;
                            return AnimatedOpacity(
                              opacity: hidePreviousAtRest ? 0 : 1,
                              duration: MotionDurations.fast,
                              child: ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (Rect bounds) =>
                                    ui.Gradient.linear(
                                      Offset(0, passed - _topFadeHeight),
                                      Offset(0, passed),
                                      const <Color>[
                                        Color(0x00FFFFFF),
                                        Color(0xFFFFFFFF),
                                      ],
                                    ),
                                child: child,
                              ),
                            );
                          },
                          child: CheckInFeedCard(
                            key: ValueKey<String>('checkin-card-${item.id}'),
                            item: item,
                            fmt: fmt,
                            now: now,
                            userLocation: _fallbackCenter(circles),
                            currentUid: currentUid,
                            myReaction: myReaction,
                            onSelectReaction: (CheckInReaction? reaction) =>
                                setState(
                                  () => _localReactions[item.id] = reaction,
                                ),
                            onComment: () => showCheckInCommentsSheet(
                              context,
                              item: item,
                              circles: circles,
                              fmt: fmt,
                            ),
                            onRoute: () => context.services.backends.actions
                                .openDirections(item.coordinate),
                            onViewOnMap: () {
                              setState(() => _activeIndex = index);
                              _focusCheckIn(item, animate: true);
                              widget.onActiveCheckInChanged?.call(item);
                            },
                            onOpenRastro: item.rastroVideoUrl != null
                                ? () => _openRastroFromCheckIn(rastros, item)
                                : null,
                          ),
                        ),
                      );
                    },
                      ),
                    );
                  },
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomInset,
              child: Center(
                child: FloatingMapButton(
                  key: const ValueKey<String>('check-in'),
                  icon: AppIcons.checkIn,
                  label: context.l10n.checkIn,
                  background: BackgroundColors.brand,
                  foreground: TextColors.onBrand,
                  onPressed: _openCheckInSheet,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: Spacings.sm),
                  child: RastroStoriesHeader(
                    // Rastros próprios vêm primeiro em allAuthorGroups, logo após o botão de gravação.
                    authorGroups: rastros.allAuthorGroups,
                    uploading: rastros.uploading,
                    onTapOwnSlot: _openRastroRecorder,
                    onTapAuthor: (RastroAuthorGroup group) =>
                        _openRastroReels(rastros, group.authorUid),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
