import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';

// A wheel for an opening or closing time that only stops on quarter hours:
// 06:00, 06:15, 06:30, 06:45, 07:00 and so on. Bookings run on the same 15
// minute marks, so the first and last booking of the day line up exactly with
// the hours the owner sets.
//
// For a closing time, 00:00 means midnight at the end of the day and comes
// back as 1440, which the API reads as "24:00".
//
// Used by: AddChargerPage, for "Opens" and "Closes".
class QuarterHourPicker extends StatefulWidget {
  const QuarterHourPicker({
    super.key,
    required this.title,
    required this.initialMinutes,
    required this.isClosingTime,
  });

  /// "Opens at" or "Closes at".
  final String title;

  /// Where the wheel starts, in minutes past midnight.
  final int initialMinutes;

  /// True for a closing time, where 00:00 means the end of the day.
  final bool isClosingTime;

  /// Opens the wheel in a sheet. Returns minutes past midnight, or null when
  /// the sheet is closed without pressing the button.
  static Future<int?> show(
    BuildContext context, {
    required String title,
    required int initialMinutes,
    bool isClosingTime = false,
  }) =>
      showModalBottomSheet<int>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => QuarterHourPicker(
          title: title,
          initialMinutes: initialMinutes,
          isClosingTime: isClosingTime,
        ),
      );

  @override
  State<QuarterHourPicker> createState() => _QuarterHourPickerState();
}

class _QuarterHourPickerState extends State<QuarterHourPicker> {
  /// What the wheel shows, 0 to 1425. The wheel has no 24:00, so the end of
  /// the day sits on 00:00 here.
  late int _minutes = _toQuarterHour(widget.initialMinutes) % (24 * 60);

  /// The wheel refuses to start between two quarter hours.
  static int _toQuarterHour(int minutes) => (minutes / 15).round() * 15;

  /// What goes back to the form: 00:00 as a closing time is midnight, 1440.
  int get _picked => widget.isClosingTime && _minutes == 0 ? 24 * 60 : _minutes;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 16 + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.outlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            widget.isClosingTime
                ? 'Quarter hours only. 00:00 means midnight, the end of the day.'
                : 'Quarter hours only: on the hour, :15, :30 or :45.',
            style: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
          ),
          SizedBox(
            height: 190,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: Theme.of(context).brightness,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: TextStyle(fontSize: 22, color: c.ink),
                ),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                minuteInterval: 15,
                initialDateTime: DateTime(2000, 1, 1, _minutes ~/ 60, _minutes % 60),
                onDateTimeChanged: (time) => setState(() => _minutes = time.hour * 60 + time.minute),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_picked),
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
              ),
              child: Text('Set ${minutesToClock24(_picked)}'),
            ),
          ),
        ],
      ),
    );
  }
}
