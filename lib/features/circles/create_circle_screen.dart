import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/step_scaffold.dart';

/// Name a new group. Right after signing up the person has no
/// group and no connections yet, so this is the only way in ([onboarding]).
class CreateCircleScreen extends StatefulWidget {
  const CreateCircleScreen({super.key, this.onboarding = false});

  final bool onboarding;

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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.services.circles.createCircle(_name.text);
      // During onboarding the new group takes the person to the home screen.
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
    return StepScaffold(
      progress: widget.onboarding ? 0.75 : null,
      title: l10n.createCircleTitle,
      subtitle: l10n.createCircleSubtitle,
      onBack: widget.onboarding ? null : () => Navigator.of(context).pop(),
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
