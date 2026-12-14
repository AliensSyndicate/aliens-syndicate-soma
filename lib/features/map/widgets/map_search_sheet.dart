import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/circle_member.dart';
import '../../../data/models/place.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../../../shared/widgets/section_header.dart';
import '../../circles/circle_controller.dart';
import '../../home/home_controller.dart';
import 'member_row.dart';
import 'sheet_lists.dart';

/// Result returned when the user picks a person or a place from [MapSearchSheet].
sealed class MapSearchSelection {
  const MapSearchSelection();
}

final class MapSearchMemberSelection extends MapSearchSelection {
  const MapSearchMemberSelection(this.member);
  final CircleMember member;
}

final class MapSearchPlaceSelection extends MapSearchSelection {
  const MapSearchPlaceSelection(this.place);
  final Place place;
}

/// Opens an expandable glass modal sheet for searching circle members and
/// places, matching Bruci's visual identity (drag pill, no close "X" button).
Future<MapSearchSelection?> showMapSearchSheet(
  BuildContext context, {
  required CircleController circles,
  required HomeController home,
  required Formatters fmt,
}) => showModalBottomSheet<MapSearchSelection>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
  shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
  builder: (BuildContext ctx) => _MapSearchSheet(
    circles: circles,
    home: home,
    fmt: fmt,
  ),
);

class _MapSearchSheet extends StatefulWidget {
  const _MapSearchSheet({
    required this.circles,
    required this.home,
    required this.fmt,
  });

  final CircleController circles;
  final HomeController home;
  final Formatters fmt;

  @override
  State<_MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<_MapSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    final String next = _controller.text.trim();
    if (next != _query) setState(() => _query = next);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  List<CircleMember> _visibleMembers() => widget.circles.members
      .where((CircleMember m) => m.uid == widget.circles.uid || m.sharingLocation)
      .toList();

  bool _matchesMember(CircleMember m, String q) {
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

  void _pickMember(CircleMember member) {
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
    final double bottomInset = MediaQueryData.fromView(View.of(context)).padding.bottom;
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final List<CircleMember> allMembers = _visibleMembers();
    final List<Place> allPlaces = widget.circles.places;
    final Set<String> withAlerts = widget.circles.placesWithAlerts;

    final List<CircleMember> recentMembers = <CircleMember>[
      for (final String uid in widget.home.recentMemberUids)
        if (allMembers.where((CircleMember m) => m.uid == uid).firstOrNull
            case final CircleMember m)
          m,
    ];
    final List<Place> recentPlaces = <Place>[
      for (final String id in widget.home.recentPlaceIds)
        if (allPlaces.where((Place p) => p.id == id).firstOrNull
            case final Place p)
          p,
    ];

    final bool searching = _query.isNotEmpty;
    final List<CircleMember> matchedMembers = searching
        ? allMembers.where((CircleMember m) => _matchesMember(m, _query)).toList()
        : allMembers;
    final List<Place> matchedPlaces = searching
        ? allPlaces.where((Place p) => _matchesPlace(p, _query)).toList()
        : allPlaces;

    final bool noResults = searching && matchedMembers.isEmpty && matchedPlaces.isEmpty;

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

    Widget memberTile(CircleMember m) => MemberRow(
      member: m,
      isMe: m.uid == widget.circles.uid,
      fmt: widget.fmt,
      now: now,
      onTap: () => _pickMember(m),
    );

    final double topInset = MediaQueryData.fromView(View.of(context)).padding.top;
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
                    child: Text(
                      l10n.searchTitle,
                      style: TextStyles.headline,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Spacings.lg,
                      0,
                      Spacings.lg,
                      Spacings.md,
                    ),
                    child: AppTextField(
                      key: const ValueKey<String>('map-search-input'),
                      controller: _controller,
                      hint: l10n.searchHint,
                      prefixIcon: AppIcons.search,
                      textInputAction: TextInputAction.search,
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: _controller.clear,
                              icon: const AppIcon(
                                AppIcons.close,
                                size: IconSizes.sm,
                                color: TextColors.secondary,
                              ),
                            ),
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
                                  for (final CircleMember m in recentMembers)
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
                                for (final CircleMember m in matchedMembers)
                                  memberTile(m),
                              ],
                              if (matchedPlaces.isNotEmpty) ...<Widget>[
                                SectionHeader(l10n.sheetPlaces),
                                for (final Place p in matchedPlaces)
                                  placeTile(p),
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
