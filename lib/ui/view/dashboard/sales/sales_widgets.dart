import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../components/site_design.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/resources/app_colors.dart';

final NumberFormat salesAmountFormat = NumberFormat('#,##0', 'en_US');

/// A price per piece, with paisa only where there are any.
final NumberFormat salesRateFormat = NumberFormat('#,##0.##', 'en_US');
final NumberFormat salesQuantityFormat = NumberFormat('#,##0.##', 'en_US');

/// Rounded to a whole rupee; -0.4 is "0", not "-0".
String salesMoney(double value) => salesAmountFormat.format(value.round());
String salesPkr(double value) => 'PKR ${salesMoney(value)}';
String salesQty(double value) => salesQuantityFormat.format(value);

/// Which of the two businesses a Sales page is about.
String salesTitle(SalesBusiness business) =>
    business == SalesBusiness.cc ? 'CC sales' : 'Paani sales';

/// Brand accent for a Sales business (CC or Paani).
Color salesAccentFor(SalesBusiness business) =>
    business == SalesBusiness.cc ? AppColor.cc : AppColor.paani;

/// Loader shown while a Sales report loads. Uses the same animated loader as
/// the Inventory and HR screens.
class SalesLoadingState extends StatelessWidget {
  const SalesLoadingState({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppLoadingView(label: label);
  }
}

/// Shown above figures that are still on screen when the latest refresh
/// failed, so the user knows the numbers may be out of date.
class SalesErrorBanner extends StatelessWidget {
  const SalesErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.8.h),
      decoration: BoxDecoration(
        color: AppColor.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(3.r),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.exclamationmark_circle,
            size: 4.w,
            color: AppColor.red,
          ),
          2.width,
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 2.9.sp, color: AppColor.appDarkColor),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text("Retry")),
        ],
      ),
    );
  }
}

class SalesErrorState extends StatelessWidget {
  const SalesErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.wifi_slash, size: 12.w, color: AppColor.grey),
            2.height,
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 3.4.sp, color: AppColor.appDarkColor),
            ),
            2.height,
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(CupertinoIcons.arrow_clockwise),
              label: const Text("Try again"),
            ),
          ],
        ),
      ),
    );
  }
}

class SalesEmptyState extends StatelessWidget {
  const SalesEmptyState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 3.4.sp, color: AppColor.grey),
        ),
      ),
    );
  }
}

/// Previous / next controls for paginated lists. Icon buttons keep their
/// minimum tap size and the page label takes the remaining width.
class SalesPaginationBar extends StatelessWidget {
  const SalesPaginationBar({
    super.key,
    required this.meta,
    required this.onPage,
  });

  final SalesPageMeta meta;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    if (meta.lastPage <= 1) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 1.h),
      child: Row(
        children: [
          IconButton(
            tooltip: "Previous page",
            icon: const Icon(CupertinoIcons.chevron_left),
            onPressed: meta.hasPrevious
                ? () => onPage(meta.currentPage - 1)
                : null,
          ),
          Expanded(
            child: Text(
              "Page ${meta.currentPage} of ${meta.lastPage}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 2.9.sp, color: AppColor.grey),
            ),
          ),
          IconButton(
            tooltip: "Next page",
            icon: const Icon(CupertinoIcons.chevron_right),
            onPressed: meta.hasNext ? () => onPage(meta.currentPage + 1) : null,
          ),
        ],
      ),
    );
  }
}
