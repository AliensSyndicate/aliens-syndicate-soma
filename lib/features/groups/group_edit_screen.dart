import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../onboarding/photo_source_sheet.dart';

/// Edit a group's picture, name and description. Any member can do it.
class GroupEditScreen extends StatefulWidget {
  const GroupEditScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupEditScreen> createState() => _GroupEditScreenState();
}

class _GroupEditScreenState extends State<GroupEditScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  bool _loaded = false;
  bool _busy = false;
  bool _photoBusy = false;
  bool _submitted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final Circle? group = context.services.circles.circleById(widget.groupId);
    if (group == null) return;
    _loaded = true;
    _name.text = group.name;
    _description.text = group.description;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final bytes = await pickProfilePhoto(context);
    if (bytes == null || !mounted) return;
    setState(() => _photoBusy = true);
    try {
      await context.services.circles.uploadGroupPhoto(widget.groupId, bytes);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_name.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await context.services.circles.updateGroup(
        widget.groupId,
        name: _name.text,
        description: _description.text,
      );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(title: l10n.groupEditTitle),
      body: ListenableBuilder(
        listenable: context.services.circles,
        builder: (BuildContext context, _) {
          final Circle? group = context.services.circles.circleById(
            widget.groupId,
          );
          if (group == null) return const SizedBox.shrink();
          return ListView(
            padding: Paddings.screenAll,
            children: <Widget>[
              Center(
                child: GestureDetector(
                  key: const ValueKey<String>('group-photo'),
                  onTap: _photoBusy ? null : _changePhoto,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AppAvatar(
                        seed: group.id,
                        initials: group.initials,
                        photoUrl: group.photoUrl,
                        size: Sizes.avatarXl,
                        dimmed: _photoBusy,
                      ),
                      if (_photoBusy) const CircularProgressIndicator(),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: _photoBusy ? null : _changePhoto,
                child: Text(
                  l10n.changePhoto,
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
              const SizedBox(height: Spacings.xl),
              AppButton(
                key: const ValueKey<String>('group-save'),
                label: l10n.actionSave,
                loading: _busy,
                onPressed: _save,
              ),
            ],
          );
        },
      ),
    );
  }
}
