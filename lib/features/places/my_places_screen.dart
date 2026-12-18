import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/place.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/section_header.dart';
import '../groups/group_controller.dart';

/// "Lugares": os locais da pessoa (privados por padrão) e os que outras pessoas
/// compartilharam com o grupo ativo (somente leitura).
class MyPlacesScreen extends StatelessWidget {
  const MyPlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.myPlaces),
      body: ListenableBuilder(
        listenable: groups,
        builder: (BuildContext context, _) {
          final List<Place> mine = groups.myPlaces;
          final List<Place> others = groups.sharedWithMe;
          String visibility(Place p) {
            if (p.isPrivate) return l10n.placeVisibilityOnlyMe;
            final List<String> names = <String>[
              for (final String id in p.sharedGroupIds)
                groups.groupById(id)?.name ?? '',
            ].where((String n) => n.isNotEmpty).toList();
            return l10n.placeSharedWith(names.join(', '));
          }

          return ListView(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Spacings.xl),
            children: <Widget>[
              SectionHeader(l10n.myPlacesHeader),
              if (mine.isEmpty)
                Padding(
                  padding: Paddings.screenAll,
                  child: Text(l10n.myPlacesEmpty, style: TextStyles.footnote),
                ),
              for (final Place p in mine)
                AppListTile(
                  key: ValueKey<String>('my-place-${p.id}'),
                  leading: p.photoUrl != null
                      ? AppAvatar(seed: p.id, initials: p.name.isEmpty ? '?' : p.name[0].toUpperCase(), photoUrl: p.photoUrl)
                      : null,
                  leadingIcon: p.photoUrl != null ? null : AppIcons.place,
                  title: p.name,
                  subtitle: visibility(p),
                  showChevron: true,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.placeEditor,
                    arguments: PlaceEditorArgs(placeId: p.id),
                  ),
                ),
              Padding(
                padding: Paddings.screenAll,
                child: AppButton(
                  key: const ValueKey<String>('my-places-add'),
                  label: l10n.addPlace,
                  icon: AppIcons.add,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.placeEditor,
                    arguments: const PlaceEditorArgs(),
                  ),
                ),
              ),
              if (others.isNotEmpty) ...<Widget>[
                SectionHeader(
                  l10n.placesSharedWithMeHeader(groups.activeGroup?.name ?? ''),
                ),
                for (final Place p in others)
                  AppListTile(
                    key: ValueKey<String>('shared-place-${p.id}'),
                    leading: p.photoUrl != null
                        ? AppAvatar(seed: p.id, initials: p.name.isEmpty ? '?' : p.name[0].toUpperCase(), photoUrl: p.photoUrl)
                        : null,
                    leadingIcon: p.photoUrl != null ? null : AppIcons.place,
                    title: p.name,
                    subtitle: groups.members
                        .where((m) => m.uid == p.createdBy)
                        .map((m) => m.fullName)
                        .firstOrNull,
                    showChevron: true,
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.placeEditor,
                      arguments: PlaceEditorArgs(placeId: p.id),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
