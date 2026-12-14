import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/connection_user.dart';
import '../../domain/connections/user_code.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/loading_indicator.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/segmented_tabs.dart';
import 'connections_controller.dart';
import 'widgets/connection_list_item.dart';
import 'widgets/connection_qr_sheets.dart';
import 'widgets/connection_user_sheet.dart';

/// Connections area: search people by name or code, scan or show QR codes,
/// manage pending follow requests, and view Following / Followers lists.
class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({
    super.key,
    this.initialTab = ConnectionsTab.following,
    this.initialCode,
  });

  final ConnectionsTab initialTab;
  final String? initialCode;

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen>
    with WidgetsBindingObserver {
  final TextEditingController _search = TextEditingController();
  ConnectionsController? _controller;
  String? _uid;
  bool _handledInitialCode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String? uid =
        context.services.session.user?.uid ??
        context.services.session.session?.uid;
    if (uid != null && uid != _uid) {
      _controller?.dispose();
      _uid = uid;
      _controller = ConnectionsController(
        repository: context.services.backends.connections,
        uid: uid,
        initialTab: widget.initialTab,
      );
      unawaited(_controller!.refresh());
      if (!_handledInitialCode && widget.initialCode != null) {
        _handledInitialCode = true;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _findCode(widget.initialCode!),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ConnectionsController? controller = _controller;
    if (controller == null) return;
    if (state == AppLifecycleState.resumed) {
      controller.resume();
    } else {
      controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _findCode(String raw) async {
    final ConnectionsController? controller = _controller;
    final String? code = UserCode.normalize(raw);
    if (!mounted || controller == null || code == null) return;
    _search.text = code;
    controller.search(code);
    try {
      final ConnectionUser? user = await controller.lookupCode(code);
      if (mounted && user != null) {
        await _openUser(user);
      }
    } on Object catch (_) {
      if (mounted) {
        showAppSnack(context, context.l10n.connectionsLoadErrorTitle);
      }
    }
  }

  Future<void> _openUser(ConnectionUser user) async {
    final ConnectionsController? controller = _controller;
    if (controller == null) return;
    FocusScope.of(context).unfocus();
    await showConnectionUserSheet(
      context,
      user: user,
      controller: controller,
    );
    if (mounted) {
      await controller.refresh();
    }
  }

  Future<void> _scan() async {
    final ConnectionsController? controller = _controller;
    if (controller == null) return;
    FocusScope.of(context).unfocus();
    final ConnectionUser? user = await showConnectionScanSheet(
      context,
      controller: controller,
    );
    if (!mounted || user == null) return;
    await _openUser(user);
  }

  Future<void> _showMyQr() async {
    final ConnectionsController? controller = _controller;
    if (controller == null) return;
    FocusScope.of(context).unfocus();
    await showConnectionMyQrSheet(
      context,
      controller: controller,
      initialCode: context.services.session.user?.userCode,
    );
  }

  Future<void> _update(ConnectionUser user, ConnectionAction action) async {
    final ConnectionsController? controller = _controller;
    if (controller == null) return;
    final bool ok = await controller.update(user, action);
    if (!mounted) return;
    final AppLocalizations l10n = context.l10n;
    if (!ok) {
      showAppSnack(context, l10n.connectionsActionError);
      return;
    }
    if (action == ConnectionAction.reject) {
      showAppSnack(context, l10n.connectionsRejected);
    }
  }

  void _onSearchChanged(String value) {
    _controller?.search(value);
    setState(() {});
  }

  void _clearSearch() {
    _search.clear();
    _controller?.search('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ConnectionsController? controller = _controller;
    final double bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(
        title: l10n.tabConnections,
        showBack: false,
        centerTitle: false,
        divider: false,
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('connections-scan'),
            tooltip: l10n.connectionsScan,
            onPressed: controller == null ? null : _scan,
            icon: const AppIcon(AppIcons.scan),
          ),
          IconButton(
            key: const ValueKey<String>('connections-my-qr'),
            tooltip: l10n.connectionsMyQr,
            onPressed: controller == null ? null : _showMyQr,
            icon: const AppIcon(AppIcons.qrCode),
          ),
          const SizedBox(width: Spacings.xs),
        ],
      ),
      body: controller == null
          ? const Center(child: LoadingIndicator())
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Spacings.lg,
                    Spacings.xs,
                    Spacings.lg,
                    Spacings.md,
                  ),
                  child: AppTextField(
                    key: const ValueKey<String>('connections-search'),
                    controller: _search,
                    hint: l10n.connectionsSearchHint,
                    prefixIcon: AppIcons.search,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey<String>(
                              'connections-search-clear',
                            ),
                            tooltip: l10n.actionCancel,
                            onPressed: _clearSearch,
                            icon: const AppIcon(
                              AppIcons.close,
                              size: IconSizes.sm,
                              color: TextColors.tertiary,
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: ListenableBuilder(
                    listenable: controller,
                    builder: (BuildContext context, _) {
                      final List<ConnectionUser> requests = controller.requests;
                      final List<ConnectionUser> connections =
                          controller.connections;
                      final bool searching = controller.query.isNotEmpty;
                      final bool isFollowers =
                          controller.tab == ConnectionsTab.followers;

                      return Column(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Spacings.lg,
                            ),
                            child: SegmentedTabs(
                              labels: <String>[
                                l10n.connectionsTabFollowing,
                                l10n.connectionsTabFollowers,
                              ],
                              keys: const <Key>[
                                ValueKey<String>('connections-tab-following'),
                                ValueKey<String>('connections-tab-followers'),
                              ],
                              selected: controller.tab.index,
                              onChanged: (int index) {
                                FocusScope.of(context).unfocus();
                                controller.selectTab(
                                  ConnectionsTab.values[index],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: Spacings.sm),
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: () => controller.refresh(force: true),
                              child: ListView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.only(
                                  bottom: bottom + Spacings.xl,
                                ),
                                children: <Widget>[
                                  if (controller.loading &&
                                      controller.users.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: Spacings.xxxl,
                                      ),
                                      child: Center(child: LoadingIndicator()),
                                    )
                                  else if (controller.error != null &&
                                      controller.users.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: Spacings.lg,
                                        vertical: Spacings.xl,
                                      ),
                                      child: Column(
                                        children: <Widget>[
                                          EmptyState(
                                            icon: AppIcons.warning,
                                            title:
                                                l10n.connectionsLoadErrorTitle,
                                            message:
                                                l10n.connectionsLoadErrorBody,
                                          ),
                                          const SizedBox(height: Spacings.md),
                                          AppButton(
                                            label: l10n.connectionsRetry,
                                            expand: false,
                                            onPressed: () => controller.refresh(
                                              force: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...<Widget>[
                                    if (controller.users.isEmpty &&
                                        controller.nextCursor == null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: Spacings.xl,
                                        ),
                                        child: EmptyState(
                                          icon: searching
                                              ? AppIcons.search
                                              : AppIcons.tabConnections,
                                          title: searching
                                              ? l10n.connectionsNoResultsTitle
                                              : isFollowers
                                              ? l10n.connectionsFollowersEmptyTitle
                                              : l10n.connectionsFollowingEmptyTitle,
                                          message: searching
                                              ? l10n.connectionsNoResultsBody
                                              : isFollowers
                                              ? l10n.connectionsFollowersEmptyBody
                                              : l10n.connectionsFollowingEmptyBody,
                                        ),
                                      ),
                                    if (requests.isNotEmpty) ...<Widget>[
                                      SectionHeader(
                                        l10n.connectionsPendingRequests,
                                      ),
                                      for (final ConnectionUser user
                                          in requests)
                                        ConnectionListItem(
                                          key: ValueKey<String>(
                                            'request-${user.id}',
                                          ),
                                          user: user,
                                          isIncomingRequest: isFollowers,
                                          actionLabel: isFollowers
                                              ? null
                                              : l10n.connectionsCancelRequest,
                                          actionPrimary: false,
                                          busy: controller.updating.contains(
                                            user.id,
                                          ),
                                          onTap: () => _openUser(user),
                                          onAction: () => _update(
                                            user,
                                            isFollowers
                                                ? ConnectionAction.accept
                                                : ConnectionAction.cancel,
                                          ),
                                          onReject: isFollowers
                                              ? () => _update(
                                                  user,
                                                  ConnectionAction.reject,
                                                )
                                              : null,
                                        ),
                                    ],
                                    if (connections.isNotEmpty &&
                                        !searching)
                                      SectionHeader(
                                        isFollowers
                                            ? l10n.connectionsTabFollowers
                                            : l10n.connectionsTabFollowing,
                                      ),
                                    for (final ConnectionUser user
                                        in connections)
                                      _buildConnectionItem(
                                        l10n: l10n,
                                        controller: controller,
                                        user: user,
                                        searching: searching,
                                        isFollowers: isFollowers,
                                      ),
                                    if (controller.loadingMore)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: Spacings.lg,
                                        ),
                                        child: Center(
                                          child: LoadingIndicator(),
                                        ),
                                      )
                                    else if (controller.nextCursor != null)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: Spacings.md,
                                        ),
                                        child: Center(
                                          child: AppButton(
                                            key: const ValueKey<String>(
                                              'connections-load-more',
                                            ),
                                            label: controller.error != null
                                                ? l10n.connectionsRetry
                                                : l10n.connectionsLoadMore,
                                            variant: AppButtonVariant.text,
                                            expand: false,
                                            small: true,
                                            onPressed: controller.loadMore,
                                          ),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildConnectionItem({
    required AppLocalizations l10n,
    required ConnectionsController controller,
    required ConnectionUser user,
    required bool searching,
    required bool isFollowers,
  }) {
    if (searching && user.incomingRequest) {
      return ConnectionListItem(
        key: ValueKey<String>('connection-${user.id}'),
        user: user,
        isIncomingRequest: true,
        busy: controller.updating.contains(user.id),
        onTap: () => _openUser(user),
        onAction: () => _update(user, ConnectionAction.accept),
        onReject: () => _update(user, ConnectionAction.reject),
      );
    }

    final bool removeFollower =
        isFollowers && (user.follower || !searching);
    final bool removeFollowing = !isFollowers && user.following;
    final String? actionLabel = (removeFollower || removeFollowing)
        ? l10n.connectionsRemove
        : null;
    final ConnectionAction action = removeFollower
        ? ConnectionAction.removeFollower
        : connectionPrimaryAction(user);

    return ConnectionListItem(
      key: ValueKey<String>('connection-${user.id}'),
      user: user,
      actionLabel: actionLabel,
      actionPrimary: (removeFollower || removeFollowing) ? false : null,
      busy: controller.updating.contains(user.id),
      onTap: () => _openUser(user),
      onAction: () => _update(user, action),
    );
  }
}
