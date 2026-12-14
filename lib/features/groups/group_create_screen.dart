import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../onboarding/photo_source_sheet.dart';
import 'group_create_members_screen.dart';

/// First step of creating a group: picture, name and description, like when
/// editing one. "Continue" goes to [GroupCreateMembersScreen], where the
/// members are picked (or skipped) and the group is actually created.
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
                ? ClipOval(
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
            label: l10n.circleName,
            hint: l10n.circleNameHint,
            maxLength: Circle.maxNameLength,
            textCapitalization: TextCapitalization.words,
            errorText: _submitted && _name.text.trim().isEmpty
                ? l10n.validationCircleNameRequired
                : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Spacings.lg),
          AppTextField(
            key: const ValueKey<String>('group-description'),
            controller: _description,
            label: l10n.groupDescription,
            hint: l10n.groupDescriptionHint,
            maxLength: Circle.maxDescriptionLength,
            maxLines: 4,
          ),
        ],
      ),
    );
  }
}
