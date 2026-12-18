import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/group.dart';
import '../../data/models/group_member.dart';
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
import '../../shared/widgets/app_search_field.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/permission_sheet.dart';
import '../../shared/widgets/section_header.dart';
import '../groups/group_controller.dart';
import '../onboarding/photo_source_sheet.dart';

class PlaceEditorScreen extends StatefulWidget {
  const PlaceEditorScreen({
    super.key,
    this.placeId,
    this.initialCenter,
    this.initialAddress,
    this.initialName,
  });

  final String? placeId;
  final GeoCoordinate? initialCenter;
  final String? initialAddress;
  final String? initialName;

  /// Limites do raio em metros (valores estimados conforme MECHANICS.md).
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
  PlaceCategory _category = PlaceCategory.other;
  bool _scheduleEnabled = false;
  Set<int> _daysOfWeek = <int>{1, 2, 3, 4, 5};
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 18, minute: 0);
  final Map<String, ({bool onArrive, bool onLeave})> _draftAlerts =
      <String, ({bool onArrive, bool onLeave})>{};
  /// Grupos que enxergam o local. Vazio = "Somente eu" (padrão).
  Set<String> _shareWith = <String>{};
  Uint8List? _photoBytes;
  String? _photoUrl;
  bool _photoRemoved = false;
  bool _saving = false;
  bool _submitted = false;
  List<AddressMatch> _matches = const <AddressMatch>[];
  Object? _error;

  Place? get _existing => widget.placeId == null
      ? null
      : context.services.groups.placeById(widget.placeId!);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_center != null) return;
    final Place? p = _existing;
    if (p != null) {
      _name.text = p.name;
      _shareWith = (context.services.groups.ownPlaceById(p.id)?.sharedGroupIds ?? const <String>[]).toSet();
      _center = p.center;
      _radius = p.radiusMeters;
      _category = p.category;
      _address = p.address;
      _photoUrl = p.photoUrl;
      if (p.schedule != null) {
        _scheduleEnabled = true;
        _daysOfWeek = p.schedule!.daysOfWeek.toSet();
        _startTime = TimeOfDay(
          hour: p.schedule!.startMinute ~/ 60,
          minute: p.schedule!.startMinute % 60,
        );
        _endTime = TimeOfDay(
          hour: p.schedule!.endMinute ~/ 60,
          minute: p.schedule!.endMinute % 60,
        );
      }
    } else {
      _center =
          widget.initialCenter ??
          context.services.tracker.lastFix?.coordinate ??
          context.services.groups.me?.location?.coordinate;
      _address = widget.initialCenter != null
          ? widget.initialAddress
          : context.services.tracker.lastAddress;
      if (widget.initialName != null) _name.text = widget.initialName!;
      for (final GroupMember m in context.services.groups.members) {
        if (m.uid != context.services.groups.uid && m.sharingLocation) {
          _draftAlerts[m.uid] = (onArrive: true, onLeave: true);
        }
      }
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

  PlaceSchedule? _buildSchedule() {
    if (!_scheduleEnabled || _daysOfWeek.isEmpty) return null;
    final List<int> sortedDays = _daysOfWeek.toList()..sort();
    return PlaceSchedule(
      daysOfWeek: sortedDays,
      startMinute: _startTime.hour * 60 + _startTime.minute,
      endMinute: _endTime.hour * 60 + _endTime.minute,
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final TimeOfDay initial = isStart ? _startTime : _endTime;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _pickPhoto() async {
    final Uint8List? bytes = await pickProfilePhoto(context);
    if (bytes == null || !mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoRemoved = false;
    });
  }

  Widget _photoRow(AppLocalizations l10n) {
    final bool has = _photoBytes != null || (_photoUrl != null && !_photoRemoved);
    final Widget preview = _photoBytes != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(Radii.md),
            child: Image.memory(_photoBytes!, width: 64, height: 64, fit: BoxFit.cover),
          )
        : (_photoUrl != null && !_photoRemoved)
        ? AppAvatar(
            seed: widget.placeId ?? 'new-place',
            initials: '',
            photoUrl: _photoUrl,
            size: 64,
            cornerRadius: Radii.md,
          )
        : Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: BackgroundColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: const Center(child: AppIcon(AppIcons.camera, size: IconSizes.lg)),
          );
    return Row(
      key: const ValueKey<String>('place-photo-row'),
      children: <Widget>[
        GestureDetector(
          key: const ValueKey<String>('place-photo'),
          onTap: _canEdit ? _pickPhoto : null,
          child: preview,
        ),
        const SizedBox(width: Spacings.md),
        Expanded(
          child: Wrap(
            children: <Widget>[
              TextButton(
                onPressed: _canEdit ? _pickPhoto : null,
                child: Text(has ? l10n.changePhoto : l10n.addPhoto,
                    style: TextStyles.footnote.copyWith(color: TextColors.brand)),
              ),
              if (has)
                TextButton(
                  key: const ValueKey<String>('place-photo-remove'),
                  onPressed: _canEdit
                      ? () => setState(() {
                          _photoBytes = null;
                          _photoRemoved = true;
                        })
                      : null,
                  child: Text(l10n.placePhotoRemove,
                      style: TextStyles.footnote.copyWith(color: TextColors.brand)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _canEdit =>
      _existing?.canBeEditedBy(context.services.groups.uid) ?? true;

  Future<void> _save() async {
    if (!_canEdit) return;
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
      final PlaceSchedule? schedule = _buildSchedule();
      await context.services.groups.savePlace(
        id: widget.placeId,
        name: _name.text,
        center: center,
        radiusMeters: _radius,
        category: _category,
        schedule: schedule,
        clearSchedule: !_scheduleEnabled,
        address: address,
        shareWith: _shareWith,
        initialAlerts: widget.placeId == null ? _draftAlerts : null,
        photoBytes: _photoBytes,
        clearPhoto: _photoRemoved,
      );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (!_canEdit) return;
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
      await context.services.groups.deletePlace(widget.placeId!);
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
    if (widget.placeId == null) {
      final ({bool onArrive, bool onLeave}) current =
          _draftAlerts[memberUid] ?? (onArrive: false, onLeave: false);
      setState(() {
        _draftAlerts[memberUid] = (
          onArrive: arrive ?? current.onArrive,
          onLeave: leave ?? current.onLeave,
        );
      });
      return;
    }
    try {
      await context.services.groups.setAlert(
        widget.placeId!,
        memberUid,
        onArrive: arrive,
        onLeave: leave,
      );
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    }
  }

  String _categoryLabel(AppLocalizations l10n, PlaceCategory category) =>
      switch (category) {
        PlaceCategory.home => l10n.placeCategoryHome,
        PlaceCategory.school => l10n.placeCategorySchool,
        PlaceCategory.work => l10n.placeCategoryWork,
        PlaceCategory.gym => l10n.placeCategoryGym,
        PlaceCategory.college => l10n.placeCategoryCollege,
        PlaceCategory.other => l10n.placeCategoryOther,
      };

  AppIconData _categoryIcon(PlaceCategory category) => switch (category) {
    PlaceCategory.home => AppIcons.placeHome,
    PlaceCategory.school => AppIcons.placeSchool,
    PlaceCategory.work => AppIcons.placeWork,
    PlaceCategory.gym => AppIcons.speed,
    PlaceCategory.college => AppIcons.placeSchool,
    PlaceCategory.other => AppIcons.place,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final bool editing = widget.placeId != null;
    // Alertas só fazem sentido onde o local é visível ao grupo ativo: um local de
    // outra pessoa compartilhado com o grupo, ou o meu já compartilhado com ele.
    final String? activeId = groups.activeGroup?.id;
    final Place? master = editing ? groups.ownPlaceById(widget.placeId!) : null;
    final bool alertsApply = activeId != null &&
        (editing
            ? (master == null
                  ? true
                  : master.sharedGroupIds.contains(activeId))
            : _shareWith.contains(activeId));
    final List<GroupMember> otherMembers = groups.members
        .where((GroupMember m) => m.uid != groups.uid)
        .toList();

    return Scaffold(
      appBar: AppTopBar(
        title: editing ? l10n.editPlace : l10n.addPlace,
        actions: <Widget>[
          if (editing && _canEdit)
            IconButton(
              key: const ValueKey<String>('delete-place'),
              onPressed: _delete,
              icon: const AppIcon(AppIcons.delete, color: AppColors.danger),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: groups,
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
                  _photoRow(l10n),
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
                  Text(l10n.placeCategory, style: TextStyles.bodyStrong),
                  const SizedBox(height: Spacings.sm),
                  Wrap(
                    spacing: Spacings.sm,
                    runSpacing: Spacings.sm,
                    children: <Widget>[
                      for (final PlaceCategory cat in PlaceCategory.values)
                        _CategoryChip(
                          key: ValueKey<String>('place-category-${cat.name}'),
                          icon: _categoryIcon(cat),
                          label: _categoryLabel(l10n, cat),
                          selected: _category == cat,
                          onTap: () => setState(() => _category = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacings.lg),
                  AppSearchField(
                    controller: _search,
                    label: l10n.placeAddress,
                    hint: _address ?? l10n.searchAddressHint,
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
                ],
              ),
            ),
            SectionHeader(l10n.placeScheduleHeader),
            Padding(
              padding: Paddings.listTile,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.placeScheduleToggle,
                          style: TextStyles.bodyStrong,
                        ),
                        if (!_scheduleEnabled)
                          Text(
                            l10n.placeScheduleAlways,
                            style: TextStyles.footnote,
                          ),
                      ],
                    ),
                  ),
                  AppSwitch(
                    key: const ValueKey<String>('place-schedule-toggle'),
                    value: _scheduleEnabled,
                    onChanged: (bool v) => setState(() => _scheduleEnabled = v),
                  ),
                ],
              ),
            ),
            if (_scheduleEnabled) ...<Widget>[
              Padding(
                padding: Paddings.screen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _WeekdaySelector(
                      selectedDays: _daysOfWeek,
                      onToggle: (int day) {
                        setState(() {
                          if (_daysOfWeek.contains(day)) {
                            if (_daysOfWeek.length > 1) _daysOfWeek.remove(day);
                          } else {
                            _daysOfWeek.add(day);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: Spacings.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: AppButton(
                            key: const ValueKey<String>('place-schedule-start'),
                            label:
                                '${l10n.placeScheduleStart}: ${_startTime.format(context)}',
                            variant: AppButtonVariant.secondary,
                            small: true,
                            onPressed: () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: Spacings.sm),
                        Expanded(
                          child: AppButton(
                            key: const ValueKey<String>('place-schedule-end'),
                            label:
                                '${l10n.placeScheduleEnd}: ${_endTime.format(context)}',
                            variant: AppButtonVariant.secondary,
                            small: true,
                            onPressed: () => _pickTime(isStart: false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacings.md),
            ],
            if (_canEdit && groups.groups.isNotEmpty) ...<Widget>[
              SectionHeader(l10n.placeVisibilityHeader),
              Padding(
                padding: Paddings.listTile,
                child: Text(
                  _shareWith.isEmpty
                      ? l10n.placeVisibilityOnlyMe
                      : l10n.placeVisibilityShared(_shareWith.length),
                  key: const ValueKey<String>('place-visibility'),
                  style: TextStyles.footnote,
                ),
              ),
              for (final Group g in groups.groups)
                AppListTile(
                  key: ValueKey<String>('place-share-row-${g.id}'),
                  title: g.name,
                  showDivider: false,
                  trailing: AppSwitch(
                    key: ValueKey<String>('place-share-${g.id}'),
                    value: _shareWith.contains(g.id),
                    onChanged: (bool v) => setState(() {
                      if (v) {
                        _shareWith.add(g.id);
                      } else {
                        _shareWith.remove(g.id);
                      }
                    }),
                  ),
                ),
            ],
            if (alertsApply) SectionHeader(l10n.placeAlertsHeader),
            if (alertsApply)
            for (final GroupMember m in otherMembers)
              _AlertRow(
                member: m,
                alert: editing
                    ? groups.alertFor(widget.placeId!, m.uid)
                    : PlaceAlert(
                        groupId: groups.activeGroup?.id ?? '',
                        placeId: '',
                        subscriberUid: groups.uid ?? '',
                        memberUid: m.uid,
                        onArrive: _draftAlerts[m.uid]?.onArrive ?? false,
                        onLeave: _draftAlerts[m.uid]?.onLeave ?? false,
                      ),
                onArrive: m.sharingLocation
                    ? (bool v) => _toggle(m.uid, arrive: v)
                    : null,
                onLeave: m.sharingLocation
                    ? (bool v) => _toggle(m.uid, leave: v)
                    : null,
              ),
            if (alertsApply && otherMembers.isEmpty)
              Padding(
                padding: Paddings.listTile,
                child: Text(
                  l10n.placeAlertsNoMembers,
                  style: TextStyles.footnote,
                ),
              ),
            Padding(
              padding: Paddings.screenAll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_error != null) ...<Widget>[
                    ErrorMessage(message: l10n.errorMessage(_error)),
                    const SizedBox(height: Spacings.md),
                  ],
                  AppButton(
                    key: const ValueKey<String>('save-place'),
                    label: l10n.actionSave,
                    loading: _saving,
                    // Local de outra pessoa é somente leitura: só o criador edita.
                    onPressed: _canEdit ? _save : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Spacings.xl),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? BackgroundColors.brand : BackgroundColors.chip,
    borderRadius: Radii.chip,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacings.md,
          vertical: Spacings.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(
              icon,
              size: IconSizes.sm,
              color: selected ? TextColors.onBrand : TextColors.primary,
            ),
            const SizedBox(width: Spacings.xs),
            Text(
              label,
              style: TextStyles.caption.copyWith(
                color: selected ? TextColors.onBrand : TextColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WeekdaySelector extends StatelessWidget {
  const _WeekdaySelector({
    required this.selectedDays,
    required this.onToggle,
  });

  final Set<int> selectedDays;
  final ValueChanged<int> onToggle;

  static const List<String> _labels = <String>[
    'S',
    'T',
    'Q',
    'Q',
    'S',
    'S',
    'D',
  ];

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      for (int i = 0; i < 7; i++)
        GestureDetector(
          key: ValueKey<String>('place-weekday-${i + 1}'),
          onTap: () => onToggle(i + 1),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selectedDays.contains(i + 1)
                  ? BackgroundColors.brand
                  : BackgroundColors.chip,
            ),
            child: Center(
              child: Text(
                _labels[i],
                style: TextStyles.caption.copyWith(
                  color: selectedDays.contains(i + 1)
                      ? TextColors.onBrand
                      : TextColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.member,
    required this.alert,
    required this.onArrive,
    required this.onLeave,
  });

  final GroupMember member;
  final PlaceAlert alert;
  final ValueChanged<bool>? onArrive;
  final ValueChanged<bool>? onLeave;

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(member.firstName, style: TextStyles.bodyStrong),
                if (!member.sharingLocation)
                  Text(
                    l10n.placeMemberNotSharing,
                    style: TextStyles.footnote.copyWith(
                      color: TextColors.tertiary,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            children: <Widget>[
              Text(l10n.alertArrives, style: TextStyles.caption),
              AppSwitch(
                value: member.sharingLocation && alert.onArrive,
                onChanged: onArrive,
              ),
            ],
          ),
          const SizedBox(width: Spacings.sm),
          Column(
            children: <Widget>[
              Text(l10n.alertLeaves, style: TextStyles.caption),
              AppSwitch(
                value: member.sharingLocation && alert.onLeave,
                onChanged: onLeave,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
