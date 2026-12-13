import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/member_role.dart';
import '../../domain/circles/invite_code.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/step_scaffold.dart';
import 'role_labels.dart';

/// Enter a six-character invite code to join a circle. During onboarding it
/// also offers creating a new circle.
class JoinCircleScreen extends StatefulWidget {
  const JoinCircleScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  State<JoinCircleScreen> createState() => _JoinCircleScreenState();
}

class _JoinCircleScreenState extends State<JoinCircleScreen> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!InviteCode.isWellFormed(_code.text)) {
      setState(() => _error = null);
      return;
    }
    final MemberRole? role = await pickRole(context);
    if (role == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.services.circles.joinCircle(_code.text, role);
      if (mounted && !widget.onboarding) Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool valid = InviteCode.isWellFormed(_code.text);
    return StepScaffold(
      progress: widget.onboarding ? 0.75 : null,
      title: l10n.joinCircleTitle,
      subtitle: l10n.joinCircleSubtitle,
      onBack: widget.onboarding ? null : () => Navigator.of(context).pop(),
      primaryLabel: l10n.actionSubmit,
      primaryLoading: _busy,
      onPrimary: valid ? _submit : null,
      secondaryLabel: widget.onboarding ? l10n.createCircleInstead : null,
      onSecondary: widget.onboarding
          ? () => Navigator.of(context).pushNamed(AppRoutes.createCircle)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppTextField(
            key: const ValueKey<String>('invite-code'),
            controller: _code,
            hint: l10n.inviteCodeHint,
            autofocus: true,
            textAlign: TextAlign.center,
            style: TextStyles.inviteCode,
            textCapitalization: TextCapitalization.characters,
            maxLength: InviteCode.length + 1,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
            ],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: Spacings.sm),
          Text(
            l10n.inviteCodeHelp,
            style: TextStyles.caption,
            textAlign: TextAlign.center,
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: Spacings.lg),
            ErrorMessage(message: l10n.errorMessage(_error)),
          ],
        ],
      ),
    );
  }
}
