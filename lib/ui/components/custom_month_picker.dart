import 'package:flutter/material.dart';
import 'package:iconsx_plus/iconsx_plus.dart';
import 'package:intl/intl.dart';
import '../../core/extensions/sizer.dart';
import '../../core/resources/app_colors.dart';
import '../parc/cupertino.dart' as pickers;

class CustomMonthPicker extends StatelessWidget {
  final String hint;
  final String? fieldTitle;
  final DateTime? selectedMonth;
  final ValueChanged<DateTime> onMonthSelected;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const CustomMonthPicker({
    super.key,
    required this.hint,
    this.fieldTitle,
    required this.selectedMonth,
    required this.onMonthSelected,
    this.firstDate,
    this.lastDate,
  });

  static Future<void> showMonthPickerDialog({
    required BuildContext context,
    required DateTime selectedMonth,
    required ValueChanged<DateTime> onMonthSelected,
  }) async {
    final DateTime? pickedMonth = await pickers.pickMonth(
      context,
      month: selectedMonth,
    );

    if (pickedMonth != null) {
      onMonthSelected(pickedMonth);
    }
  }

  Future<void> pickMonth(BuildContext context) async {
    await showMonthPickerDialog(
      context: context,
      selectedMonth: selectedMonth ?? DateTime.now(),
      onMonthSelected: onMonthSelected,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMonth = selectedMonth != null;
    final displayText = hasMonth
        ? DateFormat('MMMM yyyy').format(selectedMonth!)
        : hint;

    final textStyle = TextStyle(
      color: hasMonth ? AppColor.appDarkColor : AppColor.grey,
      fontSize: 4.sp,
      fontWeight: hasMonth ? FontWeight.bold : FontWeight.w500,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fieldTitle != null)
          Padding(
            padding: EdgeInsets.only(bottom: 0.5.h),
            child: Text(
              fieldTitle!,
              style: TextStyle(color: AppColor.grey, fontSize: 3.8.sp),
            ),
          ),
        GestureDetector(
          onTap: () => pickMonth(context),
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
