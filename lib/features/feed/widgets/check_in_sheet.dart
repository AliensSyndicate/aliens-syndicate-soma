import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/error_messages.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/circle.dart';
import '../../../data/models/circle_event.dart';
import '../../../data/models/nearby_place.dart';
import '../../../services/permissions/permission_service.dart';
import '../../../services/rastro/rastro_video_compressor.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_checkbox.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/permission_sheet.dart';
import '../../onboarding/photo_source_sheet.dart';
import '../../rastro/rastro_record_screen.dart';
import '../check_in_controller.dart';

/// Exibe o modal inferior de criação de Check-in e retorna o evento publicado, se confirmado.
Future<CircleEvent?> showCheckInSheet(BuildContext context) async {
  final bool granted = await ensureAppPermission(
    context,
    AppPermission.location,
  );
  if (!granted || !context.mounted) return null;
  return showAppBottomSheet<CircleEvent>(
    context,
    title: context.l10n.checkInSheetTitle,
    builder: (BuildContext sheetContext) => const _CheckInSheetBody(),
  );
}

class _CheckInSheetBody extends StatefulWidget {
  const _CheckInSheetBody();

  @override
  State<_CheckInSheetBody> createState() => _CheckInSheetBodyState();
}

class _CheckInSheetBodyState extends State<_CheckInSheetBody> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _customName = TextEditingController();
  final TextEditingController _comment = TextEditingController();
  CheckInController? _controller;
  bool _initialized = false;
  bool _showCustomInput = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final services = context.services;
    _controller = CheckInController(
      circles: services.circles,
      tracker: services.tracker,
      locationSource: services.backends.location,
      geocoding: services.backends.geocoding,
      nearbyPlaces: services.backends.nearbyPlaces,
      events: services.backends.events,
      rastros: services.rastros,
      language: Localizations.localeOf(context).languageCode,
    );
    unawaited(_controller!.initialize());
  }

  @override
  void dispose() {
    _search.dispose();
    _customName.dispose();
    _comment.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final CheckInController? controller = _controller;
    if (controller == null || controller.isSaving) return;
    final Uint8List? bytes = await pickProfilePhoto(context);
    if (bytes != null && mounted) {
      controller.setPhoto(bytes);
    }
  }

  Future<void> _recordRastro() async {
    final CheckInController? controller = _controller;
    if (controller == null || controller.isSaving) return;
    final bool granted = await ensureAppPermission(
      context,
      AppPermission.camera,
    );
    if (!granted || !mounted) return;
    final CompressedRastroVideo? captured = await Navigator.of(context)
        .push<CompressedRastroVideo>(
          MaterialPageRoute<CompressedRastroVideo>(
            builder: (_) => RastroRecordScreen(
              placeName: controller.selectedPlace?.name,
              pickForCheckIn: true,
            ),
          ),
        );
    if (captured != null && mounted) {
      controller.setRastro(captured);
    }
  }

  void _openGroupSelector(CheckInController controller) {
    final AppLocalizations l10n = context.l10n;
    showAppBottomSheet<void>(
      context,
      title: l10n.checkInShareWith,
      builder: (BuildContext ctx) => ListenableBuilder(
        listenable: controller,
        builder: (BuildContext ctx, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final Circle circle in controller.availableCircles)
              AppListTile(
                key: ValueKey<String>('checkin-group-${circle.id}'),
                leadingIcon: AppIcons.tabGroups,
                title: circle.name,
                trailing: AppCheckbox(
                  value: controller.selectedCircleIds.contains(circle.id),
                  onChanged: (_) => controller.toggleCircle(circle.id),
                ),
                onTap: () => controller.toggleCircle(circle.id),
              ),
            Padding(
              padding: Paddings.screenAll,
              child: AppButton(
                label: l10n.actionDone,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _publish(CheckInController controller) async {
    final CircleEvent? created = await controller.publish();
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else if (controller.error != null) {
      showAppSnack(context, context.l10n.errorMessage(controller.error));
    }
  }

  String _selectedGroupsLabel(CheckInController controller) {
    final List<String> names = controller.availableCircles
        .where((Circle c) => controller.selectedCircleIds.contains(c.id))
        .map((Circle c) => c.name)
        .toList();
    if (names.isEmpty) return context.l10n.checkInShareWith;
    if (names.length == 1) return names.first;
    return '${names.first} +${names.length - 1}';
  }

  @override
  Widget build(BuildContext context) {
    final CheckInController? controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    final AppLocalizations l10n = context.l10n;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return ConstrainedBox(
      key: const ValueKey<String>('check-in-sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, _) {
          if (controller.status == CheckInSheetStatus.loading) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: Spacings.xxl),
              child: Center(child: LoadingIndicator()),
            );
          }

          if (controller.status == CheckInSheetStatus.locationError) {
            return Padding(
              padding: Paddings.screenAll,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const AppIcon(
                    AppIcons.locationOff,
                    size: IconSizes.lg,
                    color: TextColors.secondary,
                  ),
                  const SizedBox(height: Spacings.md),
                  Text(
                    l10n.checkInLocationError,
                    style: TextStyles.body.copyWith(color: TextColors.secondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Spacings.lg),
                  AppButton(
                    label: l10n.actionRetry,
                    onPressed: () =>
                        unawaited(controller.initialize(forceRefresh: true)),
                  ),
                ],
              ),
            );
          }

          final List<NearbyPlace> suggestions = controller.visibleSuggestions;
          final NearbyPlace? selected = controller.selectedPlace;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    Spacings.lg,
                    0,
                    Spacings.lg,
                    Spacings.md,
                  ),
                  children: <Widget>[
                    if (selected != null) ...<Widget>[
                      _SelectedPlaceCard(
                        place: selected,
                        addressFallback: controller.currentAddress,
                      ),
                      const SizedBox(height: Spacings.md),
                    ],
                    AppSearchField(
                      key: const ValueKey<String>('checkin-place-search'),
                      controller: _search,
                      hint: l10n.checkInSearchHint,
                      onChanged: controller.setQuery,
                    ),
                    const SizedBox(height: Spacings.sm),
                    if (_showCustomInput) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: AppTextField(
                              key: const ValueKey<String>(
                                'checkin-custom-name',
                              ),
                              controller: _customName,
                              hint: l10n.checkInCustomPlaceHint,
                              textCapitalization: TextCapitalization.sentences,
                              onSubmitted: (String value) {
                                controller.setCustomPlaceName(value);
                                setState(() => _showCustomInput = false);
                              },
                            ),
                          ),
                          const SizedBox(width: Spacings.sm),
                          AppButton(
                            key: const ValueKey<String>(
                              'checkin-custom-confirm',
                            ),
                            label: l10n.actionOk,
                            small: true,
                            expand: false,
                            onPressed: () {
                              controller.setCustomPlaceName(_customName.text);
                              setState(() => _showCustomInput = false);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacings.sm),
                    ] else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const ValueKey<String>('checkin-custom-toggle'),
                          onPressed: () {
                            _customName.text = selected?.isCustom == true
                                ? selected!.name
                                : _search.text.trim();
                            setState(() => _showCustomInput = true);
                          },
                          icon: const AppIcon(
                            AppIcons.edit,
                            size: IconSizes.sm,
                            color: TextColors.brand,
                          ),
                          label: Text(
                            l10n.checkInCustomPlaceAction,
                            style: TextStyles.caption.copyWith(
                              color: TextColors.brand,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    if (controller.isSearching)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: Spacings.md),
                        child: Center(child: LoadingIndicator(size: Sizes.loaderSmall)),
                      )
                    else if (suggestions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: Spacings.md,
                        ),
                        child: Text(
                          l10n.checkInNoPlacesFound,
                          style: TextStyles.caption.copyWith(
                            color: TextColors.secondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.only(
                          top: Spacings.xs,
                          bottom: Spacings.xs,
                        ),
                        child: Text(
                          l10n.checkInNearbyPlaces,
                          style: TextStyles.caption.copyWith(
                            color: TextColors.secondary,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 190),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: suggestions.length,
                          itemBuilder: (BuildContext context, int index) {
                            final NearbyPlace place = suggestions[index];
                            final bool isSelected =
                                selected?.id == place.id &&
                                selected?.name == place.name;
                            final String? subtitle = _placeSubtitle(place, fmt);
                            return AppListTile(
                              key: ValueKey<String>(
                                'checkin-suggestion-${place.id}',
                              ),
                              dense: true,
                              leadingIcon: AppIcons.place,
                              leadingIconColor: isSelected
                                  ? BackgroundColors.brand
                                  : TextColors.secondary,
                              title: place.name,
                              subtitle: subtitle,
                              trailing: isSelected
                                  ? const AppIcon(
                                      AppIcons.check,
                                      size: IconSizes.sm,
                                      color: BackgroundColors.brand,
                                    )
                                  : null,
                              onTap: () => controller.selectPlace(place),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: Spacings.md),
                    AppTextField(
                      key: const ValueKey<String>('checkin-comment-field'),
                      controller: _comment,
                      hint: l10n.checkInCommentHint,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: controller.setComment,
                    ),
                    const SizedBox(height: Spacings.md),
                    _MediaAttachmentBar(
                      photoBytes: controller.photoBytes,
                      hasRastro: controller.rastroVideo != null,
                      enabled: !controller.isSaving,
                      onPickPhoto: _pickPhoto,
                      onRecordRastro: _recordRastro,
                      onClear: controller.clearMedia,
                    ),
                    if (controller.availableCircles.isNotEmpty) ...<Widget>[
                      const SizedBox(height: Spacings.md),
                      AppListTile(
                        key: const ValueKey<String>('checkin-share-groups'),
                        dense: true,
                        leadingIcon: AppIcons.tabGroups,
                        title: l10n.checkInShareWith,
                        subtitle: _selectedGroupsLabel(controller),
                        showChevron: true,
                        showDivider: false,
                        onTap: () => _openGroupSelector(controller),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Spacings.lg,
                  Spacings.sm,
                  Spacings.lg,
                  Spacings.lg,
                ),
                child: AppButton(
                  key: const ValueKey<String>('checkin-publish-button'),
                  label: controller.isSaving
                      ? l10n.checkInPublishing
                      : l10n.checkInPublish,
                  icon: AppIcons.checkIn,
                  loading: controller.isSaving,
                  onPressed: controller.canPublish
                      ? () => _publish(controller)
                      : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String? _placeSubtitle(NearbyPlace place, Formatters fmt) {
    final List<String> parts = <String>[];
    if (place.address != null &&
        place.address!.trim().isNotEmpty &&
        place.address!.trim() != place.name.trim()) {
      parts.add(place.address!.trim());
    } else if (place.category != null && place.category!.isNotEmpty) {
      parts.add(place.category!);
    }
    if (place.distanceMeters != null && place.distanceMeters! > 0) {
      parts.add(fmt.distance(place.distanceMeters!));
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _SelectedPlaceCard extends StatelessWidget {
  const _SelectedPlaceCard({required this.place, this.addressFallback});

  final NearbyPlace place;
  final String? addressFallback;

  @override
  Widget build(BuildContext context) {
    final String subtitle =
        (place.address != null &&
            place.address!.trim().isNotEmpty &&
            place.address!.trim() != place.name.trim())
        ? place.address!.trim()
        : (addressFallback != null &&
              addressFallback!.trim().isNotEmpty &&
              addressFallback!.trim() != place.name.trim())
        ? addressFallback!.trim()
        : '${place.coordinate.latitude.toStringAsFixed(4)}, '
              '${place.coordinate.longitude.toStringAsFixed(4)}';
    return Container(
      key: const ValueKey<String>('checkin-selected-place'),
      padding: const EdgeInsets.all(Spacings.md),
      decoration: const BoxDecoration(
        color: Glass.secondary,
        borderRadius: Radii.dialog,
      ),
      child: Row(
        children: <Widget>[
          const AppIcon(
            AppIcons.tabFeed,
            size: IconSizes.md,
            color: BackgroundColors.brand,
          ),
          const SizedBox(width: Spacings.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  place.name,
                  style: TextStyles.bodyStrong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Spacings.xxxs),
                Text(
                  subtitle,
                  style: TextStyles.footnote.copyWith(
                    color: TextColors.secondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaAttachmentBar extends StatelessWidget {
  const _MediaAttachmentBar({
    required this.photoBytes,
    required this.hasRastro,
    required this.enabled,
    required this.onPickPhoto,
    required this.onRecordRastro,
    required this.onClear,
  });

  final Uint8List? photoBytes;
  final bool hasRastro;
  final bool enabled;
  final VoidCallback onPickPhoto;
  final VoidCallback onRecordRastro;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (photoBytes != null) {
      return Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: Radii.card,
            child: Image.memory(
              photoBytes!,
              width: 64,
              height: 48,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: Spacings.md),
          Expanded(
            child: Text(l10n.checkInAddPhoto, style: TextStyles.bodyStrong),
          ),
          IconButton(
            key: const ValueKey<String>('checkin-clear-media'),
            onPressed: enabled ? onClear : null,
            icon: const AppIcon(AppIcons.close, size: IconSizes.sm),
          ),
        ],
      );
    }
    if (hasRastro) {
      return Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: BackgroundColors.brandSoft,
              borderRadius: Radii.chip,
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.rastro,
                size: IconSizes.sm,
                color: BackgroundColors.brand,
              ),
            ),
          ),
          const SizedBox(width: Spacings.md),
          Expanded(
            child: Text(
              l10n.checkInRastroAttached,
              style: TextStyles.bodyStrong,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('checkin-clear-media'),
            onPressed: enabled ? onClear : null,
            icon: const AppIcon(AppIcons.close, size: IconSizes.sm),
          ),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: AppButton(
            key: const ValueKey<String>('checkin-add-photo'),
            label: l10n.checkInAddPhoto,
            icon: AppIcons.camera,
            variant: AppButtonVariant.secondary,
            small: true,
            onPressed: enabled ? onPickPhoto : null,
          ),
        ),
        const SizedBox(width: Spacings.sm),
        Expanded(
          child: AppButton(
            key: const ValueKey<String>('checkin-add-rastro'),
            label: l10n.checkInAddRastro,
            icon: AppIcons.rastro,
            variant: AppButtonVariant.secondary,
            small: true,
            onPressed: enabled ? onRecordRastro : null,
          ),
        ),
      ],
    );
  }
}
