import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/emergency_contact.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import 'safety_controller.dart';

/// People outside the circle who receive the SOS message.
class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  static final RegExp _phonePattern = RegExp(r'^\+?[0-9 ()-]{6,20}$');

  Future<void> _edit(BuildContext context, [EmergencyContact? contact]) async {
    final AppLocalizations l10n = context.l10n;
    final TextEditingController name = TextEditingController(text: contact?.name);
    final TextEditingController phone = TextEditingController(text: contact?.phone);
    bool submitted = false;
    final EmergencyContact? result = await showAppBottomSheet<EmergencyContact>(
      context,
      title: contact == null ? l10n.addContact : l10n.editContact,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setLocal) {
          final bool nameOk = name.text.trim().isNotEmpty;
          final bool phoneOk = _phonePattern.hasMatch(phone.text.trim());
          return Padding(
            padding: Paddings.screenAll,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppTextField(
                  controller: name,
                  label: l10n.contactName,
                  textCapitalization: TextCapitalization.words,
                  errorText: submitted && !nameOk ? l10n.validationNameRequired : null,
                  onChanged: (_) => setLocal(() {}),
                ),
                const SizedBox(height: Spacings.md),
                AppTextField(
                  controller: phone,
                  label: l10n.contactPhone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ()-]'))],
                  errorText: submitted && !phoneOk ? l10n.validationPhoneInvalid : null,
                  onChanged: (_) => setLocal(() {}),
                ),
                const SizedBox(height: Spacings.xl),
                AppButton(
                  label: l10n.actionSave,
                  onPressed: () {
                    setLocal(() => submitted = true);
                    if (!nameOk || !phoneOk) return;
                    Navigator.of(ctx).pop(EmergencyContact(
                      id: contact?.id ?? '',
                      name: name.text.trim(),
                      phone: phone.text.trim(),
                    ));
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
    name.dispose();
    phone.dispose();
    if (result == null || !context.mounted) return;
    try {
      await context.services.safety.saveContact(result);
    } on Object catch (e) {
      if (context.mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  Future<void> _delete(BuildContext context, EmergencyContact contact) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.deleteContactTitle,
      message: contact.name,
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (ok && context.mounted) await context.services.safety.deleteContact(contact.id);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SafetyController safety = context.services.safety;
    return Scaffold(
      appBar: AppTopBar(title: l10n.emergencyContacts),
      body: ListenableBuilder(
        listenable: safety,
        builder: (BuildContext context, _) => ListView(
          children: <Widget>[
            Padding(padding: Paddings.screenAll, child: Text(l10n.emergencyContactsBody, style: TextStyles.bodySecondary)),
            if (safety.contacts.isEmpty)
              EmptyState(icon: AppIcons.contacts, title: l10n.contactsEmptyTitle, message: l10n.contactsEmptyBody),
            for (final EmergencyContact c in safety.contacts)
              AppListTile(
                leadingIcon: AppIcons.user,
                title: c.name,
                subtitle: c.phone,
                onTap: () => _edit(context, c),
                trailing: IconButton(
                  onPressed: () => _delete(context, c),
                  icon: const AppIcon(AppIcons.delete, size: IconSizes.sm, color: TextColors.tertiary),
                ),
              ),
            Padding(
              padding: Paddings.screenAll,
              child: AppButton(label: l10n.addContact, icon: AppIcons.add, onPressed: () => _edit(context)),
            ),
          ],
        ),
      ),
    );
  }
}
