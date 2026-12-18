import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/connection_profile.dart';
import '../../../data/models/group_member.dart';
import '../../../data/repositories/connection_repository.dart';
import '../../../data/models/place.dart';
import '../../../services/geocoding/geocoding_service.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../../../shared/widgets/map_markers.dart';
import '../../../shared/widgets/spring_motion.dart';
import '../../../shared/widgets/section_header.dart';
import '../../groups/group_controller.dart';
import '../../home/home_controller.dart';
import 'member_row.dart';
import 'sheet_lists.dart';

sealed class MapSearchSelection {
  const MapSearchSelection();
}

final class MapSearchMemberSelection extends MapSearchSelection {
  const MapSearchMemberSelection(this.member);
  final GroupMember member;
}

final class MapSearchAddressSelection extends MapSearchSelection {
  const MapSearchAddressSelection(this.match);
  final AddressMatch match;
}

/// Conexão que não está no grupo ativo: não há posição dela neste mapa, então a
/// busca leva à aba Conexões em vez de inventar um pin.
final class MapSearchConnectionSelection extends MapSearchSelection {
  const MapSearchConnectionSelection(this.connection);
  final ConnectionProfile connection;
}

final class MapSearchPlaceSelection extends MapSearchSelection {
  const MapSearchPlaceSelection(this.place);
  final Place place;
}

Future<MapSearchSelection?> showMapSearchSheet(
  BuildContext context, {
  required GroupController groups,
  required HomeController home,
  required Formatters fmt,
  required GeocodingService geocoding,
  ConnectionRepository? connections,
}) => showModalBottomSheet<MapSearchSelection>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
  shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
  sheetAnimationStyle: reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AppMotion.sheet,
  builder: (BuildContext ctx) => _MapSearchSheet(
    groups: groups,
    home: home,
    fmt: fmt,
    geocoding: geocoding,
    connections: connections,
  ),
);

class _MapSearchSheet extends StatefulWidget {
  const _MapSearchSheet({
    required this.groups,
    required this.home,
    required this.fmt,
    required this.geocoding,
    this.connections,
  });

  final ConnectionRepository? connections;
  final GroupController groups;
  final HomeController home;
  final Formatters fmt;
  final GeocodingService geocoding;

  @override
  State<_MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<_MapSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  Timer? _debounce;
  List<AddressMatch> _addresses = const <AddressMatch>[];
  List<ConnectionProfile> _connections = const <ConnectionProfile>[];
  StreamSubscription<List<ConnectionProfile>>? _connectionsSub;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    final String? uid = widget.groups.uid;
    if (widget.connections != null && uid != null) {
      _connectionsSub = widget.connections!.watchConnections(uid).listen((List<ConnectionProfile> c) {
        if (mounted) setState(() => _connections = c);
      });
    }
  }

  void _onChanged() {
    final String next = _controller.text.trim();
    if (next == _query) return;
    setState(() => _query = next);
    // Endereços externos: consulta com debounce e só a partir de 3 caracteres.
    _debounce?.cancel();
    if (next.length < 3) {
      if (_addresses.isNotEmpty) {
        setState(() => _addresses = const <AddressMatch>[]);
      }
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final List<AddressMatch> found = await widget.geocoding.search(next);
      if (mounted && next == _query) setState(() => _addresses = found);
    });
  }

  void _pickAddress(AddressMatch match) =>
      Navigator.of(context).pop(MapSearchAddressSelection(match));

  @override
  void dispose() {
    _connectionsSub?.cancel();
    _debounce?.cancel();
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  /// Pessoas já conectadas (do grupo ativo), compartilhando ou não: quem não
  /// compartilha abre o perfil com "Localização não compartilhada".
  List<GroupMember> _visibleMembers() => widget.groups.members.toList();

  bool _matchesMember(GroupMember m, String q) {
    final String lower = q.toLowerCase();
    return m.fullName.toLowerCase().contains(lower) ||
        (m.location?.placeName?.toLowerCase().contains(lower) ?? false) ||
        (m.location?.address?.toLowerCase().contains(lower) ?? false);
  }

  bool _matchesPlace(Place p, String q) {
    final String lower = q.toLowerCase();
    return p.name.toLowerCase().contains(lower) ||
        (p.address?.toLowerCase().contains(lower) ?? false);
  }

  void _pickMember(GroupMember member) {
    widget.home.recordRecentMember(member.uid);
    Navigator.of(context).pop(MapSearchMemberSelection(member));
  }

  void _pickPlace(Place place) {
    widget.home.recordRecentPlace(place.id);
    Navigator.of(context).pop(MapSearchPlaceSelection(place));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateTime now = DateTime.now();
    final double bottomInset = MediaQueryData.fromView(View.of(context))
        .padding
        .bottom;
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final List<GroupMember> allMembers = _visibleMembers();
    final List<Place> allPlaces = widget.groups.places;
    final Set<String> withAlerts = widget.groups.placesWithAlerts;

    final List<GroupMember> recentMembers = <GroupMember>[
      for (final String uid in widget.home.recentMemberUids)
        if (allMembers.where((GroupMember m) => m.uid == uid).firstOrNull
            case final GroupMember m)
          m,
    ];
    final List<Place> recentPlaces = <Place>[
      for (final String id in widget.home.recentPlaceIds)
        if (allPlaces.where((Place p) => p.id == id).firstOrNull
            case final Place p)
          p,
    ];

    final bool searching = _query.isNotEmpty;
    final List<GroupMember> matchedMembers = searching
        ? allMembers
              .where((GroupMember m) => _matchesMember(m, _query))
              .toList()
        : allMembers;
    final List<Place> matchedPlaces = searching
        ? allPlaces.where((Place p) => _matchesPlace(p, _query)).toList()
        : allPlaces;

    // Conexões que não estão no grupo ativo (só aparecem ao buscar por nome).
    final Set<String> inGroup = allMembers.map((GroupMember m) => m.uid).toSet();
    final List<ConnectionProfile> matchedConnections = searching
        ? _connections
              .where((ConnectionProfile c) =>
                  c.uid != widget.groups.uid &&
                  !inGroup.contains(c.uid) &&
                  c.fullName.toLowerCase().contains(_query.toLowerCase()))
              .toList()
        : const <ConnectionProfile>[];

    final bool noResults =
        searching &&
        matchedMembers.isEmpty &&
        matchedPlaces.isEmpty &&
        matchedConnections.isEmpty &&
        _addresses.isEmpty;

    Widget placeTile(Place p) => AppListTile(
      leading: const AddRowIcon(icon: AppIcons.place),
      title: p.name,
      subtitle: p.address,
      trailing: withAlerts.contains(p.id)
          ? const AppIcon(
              AppIcons.notifications,
              size: IconSizes.sm,
              color: AppColors.primary,
            )
          : null,
      showChevron: true,
      onTap: () => _pickPlace(p),
    );

    Widget memberTile(GroupMember m) => MemberRow(
      member: m,
      isMe: m.uid == widget.groups.uid,
      fmt: widget.fmt,
      now: now,
      onTap: () => _pickMember(m),
    );

    final double topInset = MediaQueryData.fromView(View.of(context))
        .padding
        .top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Spacings.lg,
        topInset + Spacings.xs,
        Spacings.lg,
        keyboardInset > 0 ? keyboardInset : bottomInset,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 1.0,
        minChildSize: 0.45,
        maxChildSize: 1.0,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) =>
            GlassSurface(
              key: const ValueKey<String>('map-search-sheet'),
              borderRadius: Radii.sheet,
              color: Glass.sheetTint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Spacings.lg,
                      Spacings.xs,
                      Spacings.lg,
                      Spacings.sm,
                    ),
                    child: Text(l10n.searchTitle, style: TextStyles.headline),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Spacings.lg,
                      0,
                      Spacings.lg,
                      Spacings.md,
                    ),
                    child: AppSearchField(
                      key: const ValueKey<String>('map-search-input'),
                      controller: _controller,
                      hint: l10n.searchHint,
                      onClear: _controller.clear,
                    ),
                  ),
                  Expanded(
                    child: noResults
                        ? Center(
                            child: EmptyState(
                              icon: AppIcons.search,
                              title: l10n.searchEmptyTitle,
                              message: l10n.searchEmptyBody,
                            ),
                          )
                        : ListView(
                            controller: scrollController,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.only(bottom: Spacings.xl),
                            children: <Widget>[
                              if (!searching &&
                                  (recentMembers.isNotEmpty ||
                                      recentPlaces.isNotEmpty)) ...<Widget>[
                                if (recentMembers.isNotEmpty) ...<Widget>[
                                  SectionHeader(
                                    '${l10n.searchRecents} · ${l10n.sheetPeople}',
                                  ),
                                  for (final GroupMember m in recentMembers)
                                    memberTile(m),
                                ],
                                if (recentPlaces.isNotEmpty) ...<Widget>[
                                  SectionHeader(
                                    '${l10n.searchRecents} · ${l10n.sheetPlaces}',
                                  ),
                                  for (final Place p in recentPlaces)
                                    placeTile(p),
                                ],
                              ],
                              if (matchedMembers.isNotEmpty) ...<Widget>[
                                SectionHeader(l10n.sheetPeople),
                                for (final GroupMember m in matchedMembers)
                                  memberTile(m),
                              ],
                              if (matchedConnections.isNotEmpty) ...<Widget>[
                                SectionHeader(l10n.searchConnectionsSection),
                                for (final ConnectionProfile c in matchedConnections)
                                  AppListTile(
                                    key: ValueKey<String>('search-connection-${c.uid}'),
                                    leadingIcon: AppIcons.user,
                                    title: c.fullName,
                                    subtitle: l10n.searchConnectionNotInGroup,
                                    showChevron: true,
                                    onTap: () => Navigator.of(context).pop(MapSearchConnectionSelection(c)),
                                  ),
                              ],
                              if (matchedPlaces.isNotEmpty) ...<Widget>[
                                SectionHeader(l10n.sheetPlaces),
                                for (final Place p in matchedPlaces)
                                  placeTile(p),
                              ],
                              if (_addresses.isNotEmpty) ...<Widget>[
                                SectionHeader(l10n.searchAddressesSection),
                                for (final AddressMatch a in _addresses)
                                  AppListTile(
                                    key: ValueKey<String>(
                                      'search-address-${a.label}',
                                    ),
                                    leading: const AddRowIcon(
                                      icon: AppIcons.place,
                                    ),
                                    title: a.label,
                                    showChevron: true,
                                    onTap: () => _pickAddress(a),
                                  ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}
