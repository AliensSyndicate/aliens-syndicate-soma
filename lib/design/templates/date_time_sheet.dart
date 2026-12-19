import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';
import 'sheet.dart';

Future<TimeOfDay?> timeSheet(
  BuildContext context,
  String title,
  TimeOfDay initial, {
  Color barrierColor = InkTone.scrim,
}) {
  FocusScope.of(context).unfocus();
  var value = initial;
  return sheet<TimeOfDay>(
    context,
    title: title,
    barrierColor: barrierColor,
    // A rolagem vertical do relógio precisa ficar livre do gesto de fechar.
    size: SheetSize.full,
    child: Builder(
      builder: (c) => stack([
        SizedBox(
          height: Dim.timePicker,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            use24hFormat: true,
            initialDateTime: DateTime(2000, 1, 1, initial.hour, initial.minute),
            onDateTimeChanged: (date) => value = TimeOfDay.fromDateTime(date),
          ),
        ),
        primary(S.confirm, () => Navigator.pop(c, value)),
      ]),
    ),
  );
}
