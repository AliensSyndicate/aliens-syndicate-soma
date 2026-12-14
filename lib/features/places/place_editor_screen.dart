import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/place.dart';
import '../../data/models/place_alert.dart';
import '../../services/geocoding/geocoding_service.dart';
import '../../services/permissions/permission_service.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/permission_sheet.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';

/// Create or edit a place: name, centre (search or drag the map), radius and
/// arrival/departure alerts per member.
class PlaceEditorScreen extends StatefulWidget {
  const PlaceEditorScreen({super.key, this.placeId});

  final String? placeId;

  /// Radius limits in meters (estimated, see MECHANICS.md).
  static const double minRadius = 75;
  static const double maxRadius = 1500;
  static const double defaultRadius = 150;

  @override
  State<PlaceEditorScreen> createState() => _PlaceEditorScreenState();
}

class _PlaceEditorScreenState extends State<PlaceEditorScreen> {
  final MapController _map = MapController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _search = TextEditingController();
  GeoCoordinate? _center;
  String? _address;
  double _radius = PlaceEditorScreen.defaultRadius;
  bool _saving = false;
  bool _submitted = false;
  List<AddressMatch> _matches = const <AddressMatch>[];
  Object? _error;

  Place? get _existing => widget.placeId == null
      ? null
      : context.services.circles.placeById(widget.placeId!);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_center != null) return;
    final Place? p = _existing;
    if (p != null) {
      _name.text = p.name;
      _center = p.center;
      _radius = p.radiusMeters;
      _address = p.address;
    } else {
      _center =
          context.services.tracker.lastFix?.coordinate ??
          context.services.circles.me?.location?.coordinate;
      _address = context.services.tracker.lastAddress;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final List<AddressMatch> matches = await context.services.backends.geocoding
        .search(_search.text);
    if (!mounted) return;
    setState(() => _matches = matches);
    if (matches.isEmpty) showAppSnack(context, context.l10n.addressNotFound);
  }

  void _useMatch(AddressMatch m) {
    setState(() {
      _center = m.coordinate;
      _address = m.label;
      _matches = const <AddressMatch>[];
      _search.clear();
    });
    _map.move(toLatLng(m.coordinate), MapTokens.defaultZoom);
  }

  Future<void> _onMapMoved(GeoCoordinate c) async {
    setState(() => _center = c);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final GeoCoordinate? center = _center;
    if (_name.text.trim().isEmpty || center == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final String? address =
          await context.services.backends.geocoding.addressFor(center) ??
          _address;
      if (!mounted) return;
      await context.services.circles.savePlace(
        id: widget.placeId,
        name: _name.text,
        center: center,
        radiusMeters: _radius,
        address: address,
      );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.deletePlaceTitle,
      message: l10n.deletePlaceBody(_name.text),
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.services.circles.deletePlace(widget.placeId!);
      if (mounted) Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  Future<void> _toggle(String memberUid, {bool? arrive, bool? leave}) async {
    if (arrive == true || leave == true) {
      final bool granted = await ensureAppPermission(
        context,
        AppPermission.notifications,
      );
      if (!granted || !mounted) return;
    }
    try {
      await context.services.circles.setAlert(
        widget.placeId!,
        memberUid,
        onArrive: arrive,
        onLeave: leave,
      );
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final bool editing = widget.placeId != null;
    return Scaffold(
      appBar: AppTopBar(
        title: editing ? l10n.editPlace : l10n.addPlace,
        actions: <Widget>[
          if (editing)
            IconButton(
              onPressed: _delete,
              icon: const AppIcon(AppIcons.delete, color: AppColors.danger),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: circles,
        builder: (BuildContext context, _) => ListView(
          children: <Widget>[
            SizedBox(
              height: Heights.mapPreview,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: AppMap(
                      controller: _map,
                      initialCenter: _center,
                      style: context.services.settings.value.mapStyle,
                      onPositionChanged: _onMapMoved,
                      circles: <AppMapCircle>[
                        if (_center != null)
                          AppMapCircle(center: _center!, radiusMeters: _radius),
                      ],
                    ),
                  ),
                  const IgnorePointer(
                    child: Center(
                      child: AppIcon(
                        AppIcons.place,
                        size: Sizes.placeCenterPin,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: Paddings.screenAll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.placeMapHint, style: TextStyles.caption),
                  const SizedBox(height: Spacings.md),
                  AppTextField(
                    key: const ValueKey<String>('place-name'),
                    controller: _name,
                    label: l10n.placeName,
                    hint: l10n.placeNameHint,
                    textCapitalization: TextCapitalization.words,
                    errorText: _submitted && _name.text.trim().isEmpty
                        ? l10n.validationPlaceNameRequired
                        : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: Spacings.lg),
                  AppTextField(
                    controller: _search,
                    label: l10n.placeAddress,
                    hint: _address ?? l10n.searchAddressHint,
                    prefixIcon: AppIcons.search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                  ),
                  for (final AddressMatch m in _matches)
                    AppListTile(
                      leadingIcon: AppIcons.address,
                      title: m.label,
                      dense: true,
                      onTap: () => _useMatch(m),
                    ),
                  if (_submitted && _center == null) ...<Widget>[
                    const SizedBox(height: Spacings.sm),
                    Text(
                      l10n.validationPlaceLocationRequired,
                      style: TextStyles.caption.copyWith(
                        color: TextColors.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: Spacings.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.placeRadius,
                          style: TextStyles.bodyStrong,
                        ),
                      ),
                      Text(fmt.distance(_radius), style: TextStyles.body),
                    ],
                  ),
                  Slider(
                    value: _radius,
                    min: PlaceEditorScreen.minRadius,
                    max: PlaceEditorScreen.maxRadius,
                    onChanged: (double v) => setState(() => _radius = v),
                  ),
                  if (_error != null) ...<Widget>[
                    ErrorMessage(message: l10n.errorMessage(_error)),
                    const SizedBox(height: Spacings.md),
                  ],
                  AppButton(
                    key: const ValueKey<String>('save-place'),
                    label: l10n.actionSave,
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
            if (editing) ...<Widget>[
              SectionHeader(l10n.placeAlertsHeader),
              for (final CircleMember m in circles.members.where(
                (CircleMember m) => m.uid != circles.uid,
              ))
                _AlertRow(
                  member: m,
                  alert: circles.alertFor(widget.placeId!, m.uid),
                  onArrive: (bool v) => _toggle(m.uid, arrive: v),
                  onLeave: (bool v) => _toggle(m.uid, leave: v),
                ),
              if (circles.members.length < 2)
                Padding(
                  padding: Paddings.listTile,
                  child: Text(
                    l10n.placeAlertsNoMembers,
                    style: TextStyles.footnote,
                  ),
                ),
              const SizedBox(height: Spacings.xl),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.member,
    required this.alert,
    required this.onArrive,
    required this.onLeave,
  });

  final CircleMember member;
  final PlaceAlert alert;
  final ValueChanged<bool> onArrive;
  final ValueChanged<bool> onLeave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Padding(
      padding: Paddings.listTile,
      child: Row(
        children: <Widget>[
          AppAvatar(
            seed: member.uid,
            initials: member.initials,
            photoUrl: member.photoUrl,
            size: Sizes.avatarSm,
          ),
          const SizedBox(width: Spacings.md),
          Expanded(child: Text(member.firstName, style: TextStyles.bodyStrong)),
          Column(
            children: <Widget>[
              Text(l10n.alertArrives, style: TextStyles.caption),
              AppSwitch(value: alert.onArrive, onChanged: onArrive),
            ],
          ),
          const SizedBox(width: Spacings.sm),
          Column(
            children: <Widget>[
              Text(l10n.alertLeaves, style: TextStyles.caption),
              AppSwitch(value: alert.onLeave, onChanged: onLeave),
            ],
          ),
        ],
      ),
    );
  }
}
