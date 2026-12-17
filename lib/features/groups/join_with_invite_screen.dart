import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group_invite.dart';
import '../../domain/invites/invite_link.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// Entrar em um grupo com um link ou QR de convite. Nunca entra sozinho: envia
/// um pedido que um membro precisa aprovar.
class JoinWithInviteScreen extends StatefulWidget {
  const JoinWithInviteScreen({super.key, this.initialLink});

  final String? initialLink;

  @override
  State<JoinWithInviteScreen> createState() => _JoinWithInviteScreenState();
}

class _JoinWithInviteScreenState extends State<JoinWithInviteScreen> {
  final TextEditingController _input = TextEditingController();
  String? _token;
  InvitePreview? _preview;
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final String? initial = widget.initialLink;
    if (initial != null) {
      _input.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final AppLocalizations l10n = context.l10n;
    final String? token = InviteLink.parse(_input.text);
    setState(() {
      _error = null;
      _preview = null;
      _sent = false;
    });
    if (token == null) {
      setState(() => _error = l10n.errorInviteInvalid);
      return;
    }
    setState(() => _busy = true);
    try {
      final InvitePreview p = await context.services.groups.previewInvite(token);
      if (mounted) {
        setState(() {
          _token = token;
          _preview = p;
          _sent = p.pending;
        });
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ask() async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final JoinRequestStatus status = await context.services.groups
          .requestJoin(_token!);
      if (!mounted) return;
      if (status == JoinRequestStatus.approved) {
        // Grupo Plus: o link já autorizou; a pessoa entrou.
        final String group = _preview?.groupName ?? '';
        final NavigatorState nav = Navigator.of(context);
        showAppSnack(context, l10n.joinJoined(group));
        nav.pop();
      } else {
        setState(() => _sent = true);
        showAppSnack(context, l10n.joinSent);
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      await context.services.groups.cancelJoinRequest(_token!);
      if (mounted) setState(() => _sent = false);
    } on Object catch (e) {
      if (mounted) setState(() => _error = context.l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    final String? token = await showAppBottomSheet<String>(
      context,
      title: context.l10n.joinScanQr,
      builder: (_) => const _InviteScanSheet(),
    );
    if (token == null || !mounted) return;
    _input.text = InviteLink.build(token);
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final InvitePreview? p = _preview;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.joinWithInvite),
      body: ListView(
        padding: Paddings.screenAll,
        children: <Widget>[
          TextField(
            key: const ValueKey<String>('join-input'),
            controller: _input,
            decoration: InputDecoration(hintText: l10n.joinPasteHint),
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _check(),
          ),
          const SizedBox(height: Spacings.md),
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('join-check'),
                  label: l10n.joinCheck,
                  loading: _busy && p == null,
                  onPressed: _check,
                ),
              ),
              const SizedBox(width: Spacings.sm),
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('join-scan'),
                  label: l10n.joinScanQr,
                  icon: AppIcons.scan,
                  variant: AppButtonVariant.secondary,
                  onPressed: _scan,
                ),
              ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: Spacings.md),
            Text(
              _error!,
              key: const ValueKey<String>('join-error'),
              style: TextStyles.footnote.copyWith(color: TextColors.danger),
            ),
          ],
          if (p != null) ...<Widget>[
            const SizedBox(height: Spacings.xl),
            Text(
              p.groupName,
              key: const ValueKey<String>('join-group-name'),
              style: TextStyles.title,
            ),
            const SizedBox(height: Spacings.xs),
            Text(
              l10n.joinPreviewMembers(p.memberCount, p.inviterName),
              style: TextStyles.bodySecondary,
            ),
            const SizedBox(height: Spacings.xs),
            Text(l10n.joinNoSharingNote, style: TextStyles.footnote),
            if (p.autoJoin)
              Text(
                l10n.joinAutoNote,
                key: const ValueKey<String>('join-auto-note'),
                style: TextStyles.footnote,
              ),
            const SizedBox(height: Spacings.lg),
            if (p.alreadyMember)
              Text(l10n.joinAlreadyMember, style: TextStyles.footnote)
            else if (_sent) ...<Widget>[
              Text(
                l10n.joinPending,
                key: const ValueKey<String>('join-pending'),
                style: TextStyles.footnote,
              ),
              AppButton(
                key: const ValueKey<String>('join-cancel'),
                label: l10n.joinCancelRequest,
                variant: AppButtonVariant.text,
                expand: false,
                small: true,
                loading: _busy,
                onPressed: _cancel,
              ),
            ]
            else if (p.full)
              Text(l10n.joinGroupFull, style: TextStyles.footnote)
            else
              AppButton(
                key: const ValueKey<String>('join-ask'),
                label: l10n.joinAsk,
                loading: _busy,
                onPressed: _ask,
              ),
          ],
        ],
      ),
    );
  }
}

class _InviteScanSheet extends StatefulWidget {
  const _InviteScanSheet();

  @override
  State<_InviteScanSheet> createState() => _InviteScanSheetState();
}

class _InviteScanSheetState extends State<_InviteScanSheet> {
  final MobileScannerController _scanner = MobileScannerController(
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
  );
  bool _done = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    if (_done) return;
    for (final Barcode b in capture.barcodes) {
      final String? token = InviteLink.parse(b.rawValue);
      if (token != null) {
        _done = true;
        Navigator.of(context).pop(token);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Spacings.xl,
      Spacings.sm,
      Spacings.xl,
      Spacings.xl,
    ),
    child: AspectRatio(
      aspectRatio: 1,
      child: MobileScanner(controller: _scanner, onDetect: _detect),
    ),
  );
}
