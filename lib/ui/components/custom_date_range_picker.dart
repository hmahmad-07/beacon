import 'package:flutter/material.dart';
import 'package:iconsx_plus/iconsx_plus.dart';
import 'package:intl/intl.dart';
import '../../core/extensions/sizer.dart';
import '../../core/resources/app_colors.dart';
import '../parc/cupertino.dart';

class CustomDateRangePicker extends StatelessWidget {
  final String hint;
  final String? fieldTitle;
  final DateTimeRange? selectedRange;
  final ValueChanged<DateTimeRange> onRangeSelected;
  final VoidCallback? onClear;

  /// When true, tapping CANCEL in the calendar clears the current range
  /// (calls [onClear]) instead of just closing. Tapping outside the
  /// dialog still leaves the range untouched.
  final bool resetOnCancel;

  const CustomDateRangePicker({
    super.key,
    required this.hint,
    this.fieldTitle,
    required this.selectedRange,
    required this.onRangeSelected,
    this.onClear,
    this.resetOnCancel = false,
  });

  /// Opens the calendar on its own (for filter sheets that don't embed
  /// the field). `cancelled` is true only for the CANCEL button, not for a
  /// tap outside the dialog.
  ///
  /// The same day may be chosen twice, which is a one-day range.
  /// [showReset]: when [initialRange] is set, a RESET button clears it
  /// (`cleared` is true).
  static Future<({DateTimeRange? range, bool cancelled, bool cleared})> show(
    BuildContext context, {
    DateTimeRange? initialRange,
    bool showReset = false,
  }) async {
    final picked = await pickDays(
      context,
      from: initialRange?.start,
      to: initialRange?.end,
      canClear: showReset && initialRange != null,
    );
    return (
      range: picked.from == null
          ? null
          : DateTimeRange(start: picked.from!, end: picked.to!),
      cancelled: picked.cancelled,
      cleared: picked.cleared,
    );
  }

  Future<void> _pickRange(BuildContext context) async {
    FocusScope.of(context).requestFocus(FocusNode());

    final result = await show(context, initialRange: selectedRange);

    if (result.range != null) {
      onRangeSelected(result.range!);
    } else if (result.cancelled && resetOnCancel) {
      onClear?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRange = selectedRange != null;
    final displayText = hasRange
        ? "${DateFormat('dd MMM').format(selectedRange!.start)} - ${DateFormat('dd MMM').format(selectedRange!.end)}"
        : hint;

    final textStyle = TextStyle(
      color: hasRange ? AppColor.appDarkColor : AppColor.grey,
      fontSize: 4.sp,
      fontWeight: hasRange ? FontWeight.bold : FontWeight.w500,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fieldTitle != null)
          Padding(
            padding: EdgeInsets.only(bottom: 0.5.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  fieldTitle!,
                  style: TextStyle(color: AppColor.grey, fontSize: 3.8.sp),
                ),
                if (hasRange && onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: Text(
                      "Clear",
                      style: TextStyle(
                        color: AppColor.appColor1,
                        fontSize: 3.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        GestureDetector(
          onTap: () => _pickRange(context),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColor.white,
              borderRadius: BorderRadius.circular(2.w),
              border: Border.all(color: AppColor.appLightColor, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(displayText, style: textStyle),
                Icon(
                  Iconsax.calendar_2_outline,
                  color: AppColor.appColor1,
                  size: 5.w,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
