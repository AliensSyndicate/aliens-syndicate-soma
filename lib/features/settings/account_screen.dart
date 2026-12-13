import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/app_user.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';
import '../onboarding/photo_source_sheet.dart';
import '../session/session_controller.dart';

/// Name, photo, email and account deletion.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  bool _saving = false;
  bool _submitted = false;

  bool _initialized = false;

  // Reads inherited widgets here, not in initState: AppScope is not yet
  // available to initState.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AppUser? u = context.services.session.user;
    _first = TextEditingController(text: u?.firstName);
    _last = TextEditingController(text: u?.lastName);
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_first.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final bool ok = await context.services.session.saveProfile(firstName: _first.text, lastName: _last.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) showAppSnack(context, context.l10n.savedConfirmation);
  }

  Future<void> _photo() async {
    final Uint8List? bytes = await pickProfilePhoto(context);
    if (bytes == null || !mounted) return;
    await context.services.session.savePhoto(bytes);
  }

  Future<void> _delete() async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.deleteAccountTitle,
      message: l10n.deleteAccountBody,
      confirmLabel: l10n.deleteAccount,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final NavigatorState nav = Navigator.of(context);
    final bool deleted = await context.services.session.deleteAccount();
    if (deleted) nav.popUntil((Route<dynamic> r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;
    return Scaffold(
      appBar: AppTopBar(title: l10n.account),
      body: ListenableBuilder(
        listenable: session,
        builder: (BuildContext context, _) {
          final AppUser? u = session.user;
          return ListView(
            padding: Paddings.none,
            children: <Widget>[
              const SizedBox(height: Spacings.xl),
              Center(
                child: GestureDetector(
                  onTap: _photo,
                  child: AppAvatar(
                    seed: u?.uid ?? '',
                    initials: (u?.firstName.isNotEmpty ?? false) ? u!.firstName[0].toUpperCase() : '?',
                    photoUrl: u?.photoUrl,
                    size: Sizes.avatarXl,
                  ),
                ),
              ),
              Center(child: TextButton(onPressed: _photo, child: Text(l10n.changePhoto, style: TextStyles.bodyStrong.copyWith(color: TextColors.brand)))),
              Padding(
                padding: Paddings.screenAll,
                child: Column(
                  children: <Widget>[
                    AppTextField(
                      controller: _first,
                      label: l10n.firstName,
                      textCapitalization: TextCapitalization.words,
                      errorText: _submitted && _first.text.trim().isEmpty ? l10n.validationFirstNameRequired : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: Spacings.md),
                    AppTextField(controller: _last, label: l10n.lastName, textCapitalization: TextCapitalization.words),
                    const SizedBox(height: Spacings.lg),
                    if (session.error != null) ...<Widget>[
                      ErrorMessage(message: l10n.errorMessage(session.error), onDismiss: session.clearError),
                      const SizedBox(height: Spacings.md),
                    ],
                    AppButton(label: l10n.actionSave, loading: _saving, onPressed: _save),
                  ],
                ),
              ),
              SectionHeader(l10n.accountDetails),
              AppListTile(leadingIcon: AppIcons.email, title: l10n.email, subtitle: u?.email ?? ''),
              AppListTile(
                leadingIcon: AppIcons.key,
                title: l10n.signInMethod,
                subtitle: switch (session.session?.provider.name) {
                  'apple' => l10n.providerApple,
                  'google' => l10n.providerGoogle,
                  _ => l10n.providerUnknown,
                },
              ),
              const SizedBox(height: Spacings.xl),
              AppListTile(
                leadingIcon: AppIcons.delete,
                leadingIconColor: TextColors.danger,
                title: l10n.deleteAccount,
                titleColor: TextColors.danger,
                showDivider: false,
                onTap: _delete,
              ),
            ],
          );
        },
      ),
    );
  }
}
