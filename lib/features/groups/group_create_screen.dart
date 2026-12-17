import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../domain/plus/plus_plans.dart';
import '../../services/billing/billing_service.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_switch.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../onboarding/photo_source_sheet.dart';
import 'group_create_members_screen.dart';

class GroupCreateScreen extends StatefulWidget {
  const GroupCreateScreen({super.key});

  @override
  State<GroupCreateScreen> createState() => _GroupCreateScreenState();
}

class _GroupCreateScreenState extends State<GroupCreateScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  Uint8List? _photo;
  bool _submitted = false;
  bool _plus = false;
  PlusTier _tier = PlusPlans.tiers.first;
  Future<List<PlusOffer>>? _offers;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final Uint8List? bytes = await pickProfilePhoto(context);
    if (bytes != null && mounted) setState(() => _photo = bytes);
  }

  Future<void> _continue() async {
    setState(() => _submitted = true);
    if (_name.text.trim().isEmpty) return;
    final bool? created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => GroupCreateMembersScreen(
          draft: GroupDraft(
            name: _name.text,
            description: _description.text,
            photo: _photo,
            plusTier: _plus ? _tier : null,
          ),
        ),
      ),
    );
    if (created == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(title: l10n.groupCreateTitle),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: Spacings.md),
              children: <Widget>[_form(l10n)],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Spacings.lg,
              Spacings.sm,
              Spacings.lg,
              MediaQuery.paddingOf(context).bottom + Spacings.md,
            ),
            child: AppButton(
              key: const ValueKey<String>('group-continue'),
              label: l10n.actionContinue,
              onPressed: _continue,
            ),
          ),
        ],
      ),
    );
  }

  void _togglePlus(bool on) {
    setState(() {
      _plus = on;
      _offers ??= context.services.plus.offers();
      if (on && _name.text.trim().isEmpty) {
        _name.text = context.l10n.plusDefaultName;
      }
    });
  }

  /// "Grupo Plus": opção paga, com a faixa escolhida já na criação. A compra só
  /// acontece depois que o grupo existe (ver GroupCreateMembersScreen).
  Widget _plusChoice(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      AppListTile(
        key: const ValueKey<String>('group-plus-switch'),
        title: l10n.groupCreatePlus,
        subtitle: l10n.groupCreatePlusBody,
        trailing: AppSwitch(value: _plus, onChanged: _togglePlus),
        showDivider: false,
      ),
      if (_plus)
        FutureBuilder<List<PlusOffer>>(
          future: _offers,
          builder: (BuildContext context, AsyncSnapshot<List<PlusOffer>> snap) {
            final Map<int, PlusOffer> byTier = <int, PlusOffer>{
              for (final PlusOffer o in snap.data ?? const <PlusOffer>[])
                o.tier.maxMembers: o,
            };
            return Column(
              children: <Widget>[
                for (final PlusTier t in PlusPlans.tiers)
                  if (byTier[t.maxMembers] != null)
                    AppListTile(
                      key: ValueKey<String>('group-plus-tier-${t.maxMembers}'),
                      title: l10n.plusTierPeople(t.maxMembers),
                      subtitle: byTier[t.maxMembers]!.priceLabel == null
                          ? null
                          : l10n.plusPricePerMonth(byTier[t.maxMembers]!.priceLabel!),
                      trailing: AppIcon(
                        AppIcons.checkCircle,
                        color: t.maxMembers == _tier.maxMembers
                            ? TextColors.brand
                            : BorderColors.strong,
                      ),
                      onTap: () => setState(() => _tier = t),
                    ),
              ],
            );
          },
        ),
      const SizedBox(height: Spacings.lg),
    ],
  );

  Widget _form(AppLocalizations l10n) {
    final String name = _name.text.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
      child: Column(
        children: <Widget>[
          GestureDetector(
            key: const ValueKey<String>('group-photo'),
            onTap: _pickPhoto,
            child: _photo != null
                ? ClipPath(
                    clipper: ShapeBorderClipper(
                      shape: AppAvatar.shapeFor(Sizes.avatarXl),
                    ),
                    child: Image.memory(
                      _photo!,
                      width: Sizes.avatarXl,
                      height: Sizes.avatarXl,
                      fit: BoxFit.cover,
                    ),
                  )
                : AppAvatar(
                    seed: name.isEmpty ? 'new-group' : name,
                    initials: name.isEmpty
                        ? '+'
                        : name.characters.first.toUpperCase(),
                    size: Sizes.avatarXl,
                  ),
          ),
          TextButton(
            onPressed: _pickPhoto,
            child: Text(
              _photo == null ? l10n.addPhoto : l10n.changePhoto,
              style: TextStyles.footnote.copyWith(color: TextColors.brand),
            ),
          ),
          const SizedBox(height: Spacings.md),
          AppTextField(
            key: const ValueKey<String>('group-name'),
            controller: _name,
            label: l10n.groupName,
            hint: l10n.groupNameHint,
            maxLength: Group.maxNameLength,
            textCapitalization: TextCapitalization.words,
            errorText: _submitted && _name.text.trim().isEmpty
                ? l10n.validationGroupNameRequired
                : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Spacings.lg),
          if (context.services.plus.available) _plusChoice(l10n),
          AppTextField(
            key: const ValueKey<String>('group-description'),
            controller: _description,
            label: l10n.groupDescription,
            hint: l10n.groupDescriptionHint,
            maxLength: Group.maxDescriptionLength,
            maxLines: 4,
          ),
        ],
      ),
    );
  }
}
