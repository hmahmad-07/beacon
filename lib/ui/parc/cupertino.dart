import 'package:flutter/cupertino.dart';

import '../../core/extensions/sizer.dart';
import '../../core/extensions/routes.dart';
import '../../core/utils/json_x.dart';
import '../../core/resources/resources.dart';

/// A question with two answers, as iPhones ask it.
Future<bool> askYes(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  String no = 'Cancel',
  bool danger = false,
}) async =>
    await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(onPressed: () => AppRoutes.pop(false), child: Text(no)),
          CupertinoDialogAction(
            isDestructiveAction: danger,
            isDefaultAction: !danger,
            onPressed: () => AppRoutes.pop(true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// The same over whatever page is open, for a question that no page asks.
Future<bool> askOverApp({
  required String title,
  required String message,
  required String yes,
  required String no,
}) async {
  final context = AppRoutes.navigatorKey.currentContext;
  if (context == null || !context.mounted) return false;
  return askYes(context, title: title, message: message, yes: yes, no: no);
}

/// The iPhone's rounded search box, white on the cream page.
class ParcSearchField extends StatelessWidget {
  const ParcSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  static double get height => 14.1.r;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSize.pill), boxShadow: AppShadow.card),
    child: SizedBox(
      height: height,
      child: CupertinoSearchTextField(
        controller: controller,
        placeholder: hint,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onSuffixTap: onClear == null
            ? null
            : () {
                controller?.clear();
                onClear!();
              },
        decoration: BoxDecoration(
          color: AppColor.white,
          borderRadius: BorderRadius.circular(AppSize.pill),
          border: Border.all(color: AppColor.line),
        ),
        itemColor: AppColor.muted,
        itemSize: 5.77.r,
        prefixInsets: EdgeInsetsDirectional.only(start: 4.49.w),
        suffixInsets: EdgeInsetsDirectional.only(end: 3.85.w),
        padding: EdgeInsets.symmetric(horizontal: 2.56.w),
        placeholderStyle: AppText.small.copyWith(fontSize: 3.9.sp),
        style: AppText.body.copyWith(color: AppColor.ink, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// The wheel sheet of iPhones: Cancel and Done above, the wheel under them.
class _WheelSheet extends StatelessWidget {
  const _WheelSheet({required this.title, required this.onDone, required this.child, this.cancel, this.reset});

  final String title;
  final VoidCallback onDone;
  final VoidCallback? cancel, reset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget button(String text, VoidCallback onTap, {bool strong = false, Color? color}) => CupertinoButton(
      padding: EdgeInsets.symmetric(horizontal: 5.77.w, vertical: 1.18.h),
      onPressed: onTap,
      child: Text(
        text,
        style: AppText.title.copyWith(
          fontSize: 4.36.sp,
          color: color ?? (strong ? AppColor.goldText : AppColor.ink2),
          fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: CupertinoPopupSurface(
        child: Container(
          color: AppColor.cream,
          constraints: const BoxConstraints(maxWidth: AppSize.sheetMax),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 0.59.h),
                Row(
                  children: [
                    button('Cancel', cancel ?? () => AppRoutes.pop()),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title,
                      ),
                    ),
                    button('Done', onDone, strong: true),
                  ],
                ),
                Container(height: 1, color: AppColor.line),
                child,
                if (reset != null) button('Clear the dates', reset!, color: AppColor.bad),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _between(DateTime d, DateTime first, DateTime last) =>
    d.isBefore(first) ? first : (d.isAfter(last) ? last : d);

Widget _wheel({
  Key? key,
  required CupertinoDatePickerMode mode,
  required DateTime value,
  required DateTime first,
  required DateTime last,
  required ValueChanged<DateTime> onChanged,
}) => SizedBox(
  key: key,
  height: AppSize.wheel,
  child: CupertinoDatePicker(
    mode: mode,
    initialDateTime: _between(value, first, last),
    minimumDate: first,
    maximumDate: last,
    onDateTimeChanged: onChanged,
  ),
);

/// One day, on the wheel.
Future<DateTime?> pickDay(BuildContext context, {required DateTime day, DateTime? first, DateTime? last}) {
  final from = _day(first ?? DateTime(2020)), to = _day(last ?? pkToday());
  var chosen = _between(_day(day), from, to);
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (_) => _WheelSheet(
      title: 'Choose a day',
      onDone: () => AppRoutes.pop(chosen),
      child: _wheel(
        mode: CupertinoDatePickerMode.date,
        value: chosen,
        first: from,
        last: to,
        onChanged: (d) => chosen = _day(d),
      ),
    ),
  );
}

/// One month, on the wheel.
Future<DateTime?> pickMonth(BuildContext context, {required DateTime month, DateTime? first}) {
  final now = pkToday();
  final from = first ?? DateTime(2020), to = DateTime(now.year, now.month);
  var chosen = _between(DateTime(month.year, month.month), from, to);
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (_) => _WheelSheet(
      title: 'Choose a month',
      onDone: () => AppRoutes.pop(chosen),
      child: _wheel(
        mode: CupertinoDatePickerMode.monthYear,
        value: chosen,
        first: from,
        last: to,
        onChanged: (d) => chosen = DateTime(d.year, d.month),
      ),
    ),
  );
}

/// What a [pickDays] sheet was closed with.
typedef PickedDays = ({DateTime? from, DateTime? to, bool cancelled, bool cleared});

/// A first and a last day: two halves, one wheel.
Future<PickedDays> pickDays(BuildContext context, {DateTime? from, DateTime? to, bool canClear = false}) async =>
    await showCupertinoModalPopup<PickedDays>(
      context: context,
      builder: (_) => _DaysSheet(from: from, to: to, canClear: canClear),
    ) ??
    (from: null, to: null, cancelled: false, cleared: false);

class _DaysSheet extends StatefulWidget {
  const _DaysSheet({this.from, this.to, required this.canClear});

  final DateTime? from, to;
  final bool canClear;

  @override
  State<_DaysSheet> createState() => _DaysSheetState();
}

class _DaysSheetState extends State<_DaysSheet> {
  static final DateTime _first = DateTime(2020);
  final DateTime _last = pkToday();
  late DateTime _from = _between(_day(widget.from ?? _last), _first, _last);
  late DateTime _to = _between(_day(widget.to ?? widget.from ?? _last), _from, _last);
  int _half = 0;

  Widget _label(String text, DateTime day, bool on) => Padding(
    padding: EdgeInsets.symmetric(vertical: 0.89.h),
    child: Column(
      children: [
        Text(text, style: AppText.small.copyWith(fontSize: 3.03.sp)),
        Text(
          dayText(isoDay(day), 'd MMM yyyy'),
          style: AppText.title.copyWith(fontSize: 3.9.sp, color: on ? AppColor.goldText : AppColor.ink2),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => _WheelSheet(
    title: 'Choose dates',
    cancel: () => AppRoutes.pop<PickedDays>((from: null, to: null, cancelled: true, cleared: false)),
    onDone: () => AppRoutes.pop<PickedDays>((from: _from, to: _to, cancelled: false, cleared: false)),
    reset: widget.canClear
        ? () => AppRoutes.pop<PickedDays>((from: null, to: null, cancelled: false, cleared: true))
        : null,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 0),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<int>(
              groupValue: _half,
              onValueChanged: (v) => setState(() => _half = v ?? 0),
              children: {0: _label('From', _from, _half == 0), 1: _label('To', _to, _half == 1)},
            ),
          ),
        ),
        _wheel(
          // The other half gets a wheel of its own.
          key: ValueKey(_half),
          mode: CupertinoDatePickerMode.date,
          value: _half == 0 ? _from : _to,
          first: _half == 0 ? _first : _from,
          last: _last,
          onChanged: (d) => setState(() {
            if (_half == 0) {
              _from = _day(d);
              if (_to.isBefore(_from)) _to = _from;
            } else {
              _to = _day(d);
            }
          }),
        ),
      ],
    ),
  );
}
