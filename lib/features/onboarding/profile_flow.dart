import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/step_scaffold.dart';
import '../session/session_controller.dart';
import 'photo_source_sheet.dart';

class ProfileFlow extends StatefulWidget {
  const ProfileFlow({super.key});

  @override
  State<ProfileFlow> createState() => _ProfileFlowState();
}

class _ProfileFlowState extends State<ProfileFlow> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  int _step = 0;
  bool _saving = false;
  bool _submitted = false;
  Uint8List? _photo;

  bool _initialized = false;

  // Lê widgets herdados aqui porque AppScope ainda não está disponível no initState.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final (String, String) name = context.services.session.suggestedName;
    _first = TextEditingController(text: name.$1);
    _last = TextEditingController(text: name.$2);
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    setState(() => _submitted = true);
    if (_first.text.trim().isEmpty) return;
    setState(() => _step = 1);
  }

  Future<void> _finish({required bool withPhoto}) async {
    final SessionController session = context.services.session;
    setState(() => _saving = true);
    final bool saved = await session.saveProfile(firstName: _first.text, lastName: _last.text);
    if (saved && withPhoto && _photo != null) await session.savePhoto(_photo!);
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _pickPhoto() async {
    final Uint8List? bytes = await pickProfilePhoto(context);
    if (bytes != null && mounted) setState(() => _photo = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;
    if (_step == 0) {
      return StepScaffold(
        progress: 0.5,
        title: l10n.onboardingNameTitle,
        subtitle: l10n.onboardingNameSubtitle,
        primaryLabel: l10n.actionContinue,
        onPrimary: _saveName,
        secondaryLabel: l10n.signOut,
        onSecondary: session.signOut,
        child: Column(
          children: <Widget>[
            AppTextField(
              key: const ValueKey<String>('first-name'),
              controller: _first,
              label: l10n.firstName,
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              textInputAction: TextInputAction.next,
              errorText: _submitted && _first.text.trim().isEmpty ? l10n.validationFirstNameRequired : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Spacings.lg),
            AppTextField(
              controller: _last,
              label: l10n.lastName,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _saveName(),
            ),
          ],
        ),
      );
    }
    return ListenableBuilder(
      listenable: session,
      builder: (BuildContext context, _) => StepScaffold(
        progress: 1.0,
        title: l10n.onboardingPhotoTitle,
        subtitle: l10n.onboardingPhotoSubtitle,
        onBack: () => setState(() => _step = 0),
        primaryLabel: _photo == null ? l10n.addPhoto : l10n.actionContinue,
        primaryLoading: _saving,
        onPrimary: _photo == null ? _pickPhoto : () => _finish(withPhoto: true),
        secondaryLabel: l10n.actionSkip,
        onSecondary: _saving ? null : () => _finish(withPhoto: false),
        child: Column(
          children: <Widget>[
            Center(
              child: GestureDetector(
                onTap: _pickPhoto,
                child: _photo == null
                    ? AppAvatar(
                        seed: session.session?.uid ?? '',
                        initials: _initials(),
                        size: Sizes.avatarXl,
                        ringColor: BorderColors.avatarSelectedRing,
                      )
                    : ClipPath(
                        clipper: ShapeBorderClipper(
                          shape: AppAvatar.shapeFor(Sizes.avatarXl),
                        ),
                        child: Image.memory(_photo!, width: Sizes.avatarXl, height: Sizes.avatarXl, fit: BoxFit.cover),
                      ),
              ),
            ),
            if (session.error != null) ...<Widget>[
              const SizedBox(height: Spacings.lg),
              ErrorMessage(message: l10n.errorMessage(session.error), onDismiss: session.clearError),
            ],
          ],
        ),
      ),
    );
  }

  String _initials() {
    final String a = _first.text.trim().isEmpty ? '' : _first.text.trim()[0];
    final String b = _last.text.trim().isEmpty ? '' : _last.text.trim()[0];
    return (a + b).toUpperCase();
  }
}
