import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/circle.dart';
import '../../data/models/member_role.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/step_scaffold.dart';
import 'role_labels.dart';

/// Name a new circle, pick a role, then show its invite code.
class CreateCircleScreen extends StatefulWidget {
  const CreateCircleScreen({super.key});

  static const int maxNameLength = 40;

  @override
  State<CreateCircleScreen> createState() => _CreateCircleScreenState();
}

class _CreateCircleScreenState extends State<CreateCircleScreen> {
  final TextEditingController _name = TextEditingController();
  bool _busy = false;
  bool _submitted = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _submitted = true);
    if (_name.text.trim().isEmpty) return;
    final MemberRole? role = await pickRole(context);
    if (role == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final Circle circle = await context.services.circles.createCircle(
        _name.text,
        role,
      );
      if (mounted) {
        await Navigator.of(context)
            .pushReplacementNamed(AppRoutes.inviteCode, arguments: circle.id);
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return StepScaffold(
      title: l10n.createCircleTitle,
      subtitle: l10n.createCircleSubtitle,
      onBack: () => Navigator.of(context).pop(),
      primaryLabel: l10n.actionCreate,
      primaryLoading: _busy,
      onPrimary: _create,
      child: Column(
        children: <Widget>[
          AppTextField(
            key: const ValueKey<String>('circle-name'),
            controller: _name,
            hint: l10n.circleNameHint,
            autofocus: true,
            maxLength: CreateCircleScreen.maxNameLength,
            textCapitalization: TextCapitalization.words,
            errorText: _submitted && _name.text.trim().isEmpty
                ? l10n.validationCircleNameRequired
                : null,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _create(),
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
