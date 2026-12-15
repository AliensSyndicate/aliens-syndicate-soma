import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../session/session_controller.dart';
import 'legal_document_screen.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _uppercasePattern = RegExp(r'[A-Z]');
  static final RegExp _lowercasePattern = RegExp(r'[a-z]');
  static final RegExp _digitPattern = RegExp(r'[0-9]');
  static const int _minSignUpPasswordLength = 8;
  static const int _minSignInPasswordLength = 6;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;

  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _termsError;
  String? _infoMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _hasMinLength =>
      _passwordController.text.length >= _minSignUpPasswordLength;
  bool get _hasUppercase =>
      _uppercasePattern.hasMatch(_passwordController.text);
  bool get _hasLowercase =>
      _lowercasePattern.hasMatch(_passwordController.text);
  bool get _hasDigit => _digitPattern.hasMatch(_passwordController.text);

  bool get _isStrongPassword =>
      _hasMinLength && _hasUppercase && _hasLowercase && _hasDigit;

  void _switchMode(int index, SessionController session) {
    final bool nextSignUp = index == 1;
    if (nextSignUp == _isSignUp) return;
    session.clearError();
    setState(() {
      _isSignUp = nextSignUp;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
      _termsError = null;
      _infoMessage = null;
    });
  }

  void _openLegal({required String title, required String url}) {
    Navigator.of(context).pushNamed(
      AppRoutes.legalDocument,
      arguments: LegalDocumentArgs(title: title, url: url),
    );
  }

  Future<void> _sendPasswordReset(SessionController session) async {
    final AppLocalizations l10n = context.l10n;
    final String email = _emailController.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() {
        _emailError = l10n.validationInvalidEmail;
        _infoMessage = null;
      });
      return;
    }
    setState(() {
      _emailError = null;
      _infoMessage = null;
    });
    FocusScope.of(context).unfocus();
    final bool ok = await session.sendPasswordResetEmail(email);
    if (!mounted) return;
    if (ok) {
      setState(() => _infoMessage = l10n.passwordResetSent);
    }
  }

  Future<void> _submit(SessionController session) async {
    final AppLocalizations l10n = context.l10n;
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final String confirm = _confirmController.text;

    final String? emailError = _emailPattern.hasMatch(email)
        ? null
        : l10n.validationInvalidEmail;
    final String? passwordError = _isSignUp
        ? (_isStrongPassword ? null : l10n.validationPasswordRequirements)
        : (password.length >= _minSignInPasswordLength
              ? null
              : l10n.validationPasswordTooShort);
    final String? confirmError = _isSignUp && confirm != password
        ? l10n.validationPasswordMismatch
        : null;
    final String? termsError = _isSignUp && !_acceptedTerms
        ? l10n.validationAcceptTerms
        : null;

    if (emailError != null ||
        passwordError != null ||
        confirmError != null ||
        termsError != null) {
      setState(() {
        _emailError = emailError;
        _passwordError = passwordError;
        _confirmError = confirmError;
        _termsError = termsError;
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
      _termsError = null;
      _infoMessage = null;
    });

    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext();

    final bool ok = _isSignUp
        ? await session.signUpWithEmail(email: email, password: password)
        : await session.signInWithEmail(email: email, password: password);
    if (!mounted || !ok) return;
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop) session.clearError();
      },
      child: Scaffold(
        backgroundColor: BackgroundColors.screen,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              AppScreenHeader(
                title: l10n.emailAuthTitle,
                onBack: () {
                  session.clearError();
                  Navigator.of(context).maybePop();
                },
              ),
            Expanded(
              child: ListenableBuilder(
                listenable: session,
                builder: (BuildContext context, _) => SingleChildScrollView(
                  padding: Paddings.screenAll,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SegmentedTabs(
                          labels: <String>[
                            l10n.emailAuthSignInTab,
                            l10n.emailAuthSignUpTab,
                          ],
                          keys: const <Key>[
                            ValueKey<String>('email-tab-sign-in'),
                            ValueKey<String>('email-tab-sign-up'),
                          ],
                          selected: _isSignUp ? 1 : 0,
                          onChanged: (int i) => _switchMode(i, session),
                        ),
                        const SizedBox(height: Spacings.xl),
                        if (session.error != null) ...<Widget>[
                          ErrorMessage(
                            message: l10n.errorMessage(session.error),
                            onDismiss: session.clearError,
                          ),
                          const SizedBox(height: Spacings.md),
                        ],
                        if (_infoMessage != null) ...<Widget>[
                          _InfoBanner(message: _infoMessage!),
                          const SizedBox(height: Spacings.md),
                        ],
                        AppTextField(
                          key: const ValueKey<String>('email-field'),
                          controller: _emailController,
                          label: l10n.emailHint,
                          hint: l10n.emailPlaceholder,
                          errorText: _emailError,
                          prefixIcon: AppIcons.email,
                          keyboardType: TextInputType.emailAddress,
                          textCapitalization: TextCapitalization.none,
                          textInputAction: TextInputAction.next,
                          autofillHints: const <String>[AutofillHints.email],
                          onChanged: (_) {
                            if (_emailError != null || _infoMessage != null) {
                              setState(() {
                                _emailError = null;
                                _infoMessage = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: Spacings.md),
                        AppTextField(
                          key: const ValueKey<String>('password-field'),
                          controller: _passwordController,
                          label: l10n.passwordHint,
                          hint: l10n.passwordHint,
                          errorText: _passwordError,
                          prefixIcon: AppIcons.lock,
                          obscureText: _obscurePassword,
                          textCapitalization: TextCapitalization.none,
                          textInputAction: _isSignUp
                              ? TextInputAction.next
                              : TextInputAction.done,
                          autofillHints: <String>[
                            _isSignUp
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: AppIcon(
                              _obscurePassword
                                  ? AppIcons.visibility
                                  : AppIcons.visibilityOff,
                              size: IconSizes.sm,
                              color: TextColors.tertiary,
                            ),
                          ),
                          onChanged: (_) => setState(() {
                            _passwordError = null;
                          }),
                          onSubmitted: (_) {
                            if (!_isSignUp && !session.busy) _submit(session);
                          },
                        ),
                        if (!_isSignUp) ...<Widget>[
                          const SizedBox(height: Spacings.xs),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              key: const ValueKey<String>('forgot-password'),
                              onPressed: session.busy
                                  ? null
                                  : () => _sendPasswordReset(session),
                              child: Text(
                                l10n.forgotPassword,
                                style: TextStyles.footnote.copyWith(
                                  color: TextColors.brand,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (_isSignUp) ...<Widget>[
                          const SizedBox(height: Spacings.md),
                          _PasswordChecklist(
                            hasMinLength: _hasMinLength,
                            hasUppercase: _hasUppercase,
                            hasLowercase: _hasLowercase,
                            hasDigit: _hasDigit,
                            minLengthLabel: l10n.passwordRuleMinLength,
                            uppercaseLabel: l10n.passwordRuleUppercase,
                            lowercaseLabel: l10n.passwordRuleLowercase,
                            digitLabel: l10n.passwordRuleNumber,
                          ),
                          const SizedBox(height: Spacings.md),
                          AppTextField(
                            key: const ValueKey<String>(
                              'confirm-password-field',
                            ),
                            controller: _confirmController,
                            label: l10n.confirmPasswordHint,
                            hint: l10n.confirmPasswordHint,
                            errorText: _confirmError,
                            prefixIcon: AppIcons.lock,
                            obscureText: _obscureConfirm,
                            textCapitalization: TextCapitalization.none,
                            textInputAction: TextInputAction.done,
                            autofillHints: const <String>[
                              AutofillHints.newPassword,
                            ],
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                              icon: AppIcon(
                                _obscureConfirm
                                    ? AppIcons.visibility
                                    : AppIcons.visibilityOff,
                                size: IconSizes.sm,
                                color: TextColors.tertiary,
                              ),
                            ),
                            onChanged: (_) {
                              if (_confirmError != null) {
                                setState(() => _confirmError = null);
                              }
                            },
                            onSubmitted: (_) {
                              if (!session.busy) _submit(session);
                            },
                          ),
                          const SizedBox(height: Spacings.lg),
                          _TermsAcceptanceRow(
                            accepted: _acceptedTerms,
                            errorText: _termsError,
                            prefix: l10n.welcomeTermsPrefix.trim(),
                            termsLabel: l10n.termsOfUse,
                            connector: l10n.welcomeTermsAnd.trim(),
                            privacyLabel: l10n.privacyPolicy,
                            onChanged: (bool value) => setState(() {
                              _acceptedTerms = value;
                              _termsError = null;
                            }),
                            onTermsTap: () => _openLegal(
                              title: l10n.termsOfUse,
                              url: LegalUrls.terms,
                            ),
                            onPrivacyTap: () => _openLegal(
                              title: l10n.privacyPolicy,
                              url: LegalUrls.privacy,
                            ),
                          ),
                        ],
                        const SizedBox(height: Spacings.xl),
                        AppButton(
                          key: const ValueKey<String>('email-auth-submit'),
                          label: _isSignUp
                              ? l10n.emailAuthCreateAccount
                              : l10n.emailAuthSignInAction,
                          variant: AppButtonVariant.primary,
                          loading: session.busy,
                          onPressed: () => _submit(session),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordChecklist extends StatelessWidget {
  const _PasswordChecklist({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.minLengthLabel,
    required this.uppercaseLabel,
    required this.lowercaseLabel,
    required this.digitLabel,
  });

  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final String minLengthLabel;
  final String uppercaseLabel;
  final String lowercaseLabel;
  final String digitLabel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _RuleRow(met: hasMinLength, label: minLengthLabel),
      const SizedBox(height: Spacings.xxs),
      _RuleRow(met: hasUppercase, label: uppercaseLabel),
      const SizedBox(height: Spacings.xxs),
      _RuleRow(met: hasLowercase, label: lowercaseLabel),
      const SizedBox(height: Spacings.xxs),
      _RuleRow(met: hasDigit, label: digitLabel),
    ],
  );
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.met, required this.label});

  final bool met;
  final String label;

  @override
  Widget build(BuildContext context) {
    final Color color = met ? AppColors.success : TextColors.tertiary;
    return Row(
      children: <Widget>[
        AppIcon(
          met ? AppIcons.checkCircle : AppIcons.info,
          size: IconSizes.xs,
          color: color,
        ),
        const SizedBox(width: Spacings.xs),
        Expanded(
          child: Text(label, style: TextStyles.caption.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _TermsAcceptanceRow extends StatelessWidget {
  const _TermsAcceptanceRow({
    required this.accepted,
    required this.errorText,
    required this.prefix,
    required this.termsLabel,
    required this.connector,
    required this.privacyLabel,
    required this.onChanged,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  final bool accepted;
  final String? errorText;
  final String prefix;
  final String termsLabel;
  final String connector;
  final String privacyLabel;
  final ValueChanged<bool> onChanged;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle baseStyle = TextStyles.caption.copyWith(
      color: TextColors.secondary,
    );
    final TextStyle linkStyle = TextStyles.caption.copyWith(
      color: TextColors.primary,
      fontWeight: FontWeights.semibold,
      decoration: TextDecoration.underline,
      decorationColor: TextColors.primary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: Spacings.xxs),
              child: AppCheckbox(
                key: const ValueKey<String>('accept-terms-checkbox'),
                value: accepted,
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: Spacings.sm),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text('$prefix ', style: baseStyle),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTermsTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: Spacings.xxs,
                      ),
                      child: Text(termsLabel, style: linkStyle),
                    ),
                  ),
                  Text(' $connector ', style: baseStyle),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPrivacyTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: Spacings.xxs,
                      ),
                      child: Text(privacyLabel, style: linkStyle),
                    ),
                  ),
                  Text('.', style: baseStyle),
                ],
              ),
            ),
          ],
        ),
        if (errorText != null) ...<Widget>[
          const SizedBox(height: Spacings.xs),
          Text(
            errorText!,
            style: TextStyles.caption.copyWith(color: TextColors.danger),
          ),
        ],
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: Paddings.card,
    decoration: BoxDecoration(
      color: AppColors.successSoft.withValues(alpha: 0.16),
      borderRadius: Radii.card,
      border: Border.all(
        color: AppColors.success.withValues(alpha: 0.4),
        width: BorderWidths.thin,
      ),
    ),
    child: Row(
      children: <Widget>[
        const AppIcon(
          AppIcons.checkCircle,
          size: IconSizes.sm,
          color: AppColors.success,
        ),
        const SizedBox(width: Spacings.sm),
        Expanded(
          child: Text(
            message,
            style: TextStyles.footnote.copyWith(color: TextColors.primary),
          ),
        ),
      ],
    ),
  );
}
