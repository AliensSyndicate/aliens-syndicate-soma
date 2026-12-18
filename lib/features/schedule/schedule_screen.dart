import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../domain/schedule/sharing_schedule.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// Agenda recorrente de compartilhamento de um grupo Plus.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late bool _enabled;
  late Set<int> _days;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late bool _existing;
  bool _busy = false;

  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final SharingSchedule? s = context.services.schedule.of(widget.groupId);
    _existing = s != null;
    _enabled = s?.enabled ?? true;
    _days = <int>{...?s?.days};
    if (s == null) _days = <int>{1, 2, 3, 4, 5};
    _start = TimeOfDay(hour: (s?.startMinutes ?? 8 * 60) ~/ 60, minute: (s?.startMinutes ?? 0) % 60);
    _end = TimeOfDay(hour: (s?.endMinutes ?? 18 * 60) ~/ 60, minute: (s?.endMinutes ?? 0) % 60);
  }

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pick({required bool start}) async {
    final TimeOfDay? t = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (t == null || !mounted) return;
    setState(() => start ? _start = t : _end = t);
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        showAppSnack(context, done);
        Navigator.of(context).maybePop();
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final Group? group = context.services.groups.groupById(widget.groupId);
    final bool plus = context.services.groups.isPlusActive(widget.groupId);
    final List<String> weekdays = MaterialLocalizations.of(context).narrowWeekdays;
    final bool overnight = _minutes(_end) <= _minutes(_start);
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: group?.name ?? l10n.scheduleOpen),
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Spacings.xl),
        children: <Widget>[
          Padding(
            padding: Paddings.screenAll,
            child: Text(l10n.scheduleIntro, style: TextStyles.footnote),
          ),
          if (!plus)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
              child: Text(
                l10n.scheduleNeedsPlus,
                key: const ValueKey<String>('schedule-needs-plus'),
                style: TextStyles.body,
              ),
            ),
          AppListTile(
            title: l10n.scheduleToggle,
            trailing: AppSwitch(
              key: const ValueKey<String>('schedule-toggle'),
              value: _enabled,
              onChanged: (bool v) => setState(() => _enabled = v),
            ),
          ),
          Padding(
            padding: Paddings.screenAll,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                for (final int day in <int>[1, 2, 3, 4, 5, 6, 7])
                  GestureDetector(
                    key: ValueKey<String>('schedule-day-$day'),
                    onTap: () => setState(() {
                      _days.contains(day) ? _days.remove(day) : _days.add(day);
                    }),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _days.contains(day) ? BackgroundColors.brand : BackgroundColors.chip,
                      ),
                      child: Center(
                        child: Text(
                          // narrowWeekdays começa no domingo.
                          weekdays[day % 7],
                          style: TextStyles.caption.copyWith(
                            color: _days.contains(day) ? TextColors.onBrand : TextColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('schedule-start'),
                    label: l10n.scheduleStart(_start.format(context)),
                    variant: AppButtonVariant.secondary,
                    small: true,
                    onPressed: () => _pick(start: true),
                  ),
                ),
                const SizedBox(width: Spacings.sm),
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('schedule-end'),
                    label: l10n.scheduleEnd(_end.format(context)),
                    variant: AppButtonVariant.secondary,
                    small: true,
                    onPressed: () => _pick(start: false),
                  ),
                ),
              ],
            ),
          ),
          if (overnight)
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacings.lg, Spacings.xs, Spacings.lg, 0),
              child: Text(l10n.scheduleOvernight, style: TextStyles.footnote),
            ),
          Padding(
            padding: Paddings.screenAll,
            child: AppButton(
              key: const ValueKey<String>('schedule-save'),
              label: l10n.scheduleSave,
              loading: _busy,
              onPressed: _busy || !plus || _days.isEmpty
                  ? null
                  : () => _run(
                      () => context.services.schedule.save(
                        SharingSchedule(
                          groupId: widget.groupId,
                          days: _days,
                          startMinutes: _minutes(_start),
                          endMinutes: _minutes(_end),
                          enabled: _enabled,
                        ),
                      ),
                      l10n.scheduleSaved,
                    ),
            ),
          ),
          if (_existing)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
              child: AppButton(
                key: const ValueKey<String>('schedule-remove'),
                label: l10n.scheduleRemove,
                variant: AppButtonVariant.text,
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => context.services.schedule.remove(widget.groupId),
                        l10n.scheduleRemoved,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
