import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';

/// Photo, name, and a second line: the start of every person row.
class PersonHead extends StatelessWidget {
  const PersonHead(this.person, {super.key, this.line, this.end, double? size}) : _size = size;

  final J person;
  final String? line;
  final Widget? end;
  final double? _size;
  double get size => _size ?? 14.1.r;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Avatar(person, size: size),
      SizedBox(width: 3.85.w),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleCase(person.s('name') ?? 'Unknown'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title,
            ),
            SizedBox(height: 0.15.h),
            Text(
              line ?? [person.s('code'), person.s('designation')].whereType<String>().join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small,
            ),
          ],
        ),
      ),
      if (end != null) ...[SizedBox(width: 2.56.w), end!],
    ],
  );
}

/// Small numbers side by side with thin lines between them.
class MiniStats extends StatelessWidget {
  const MiniStats(this.items, {super.key, this.dark = false});

  final List<(String value, String label)> items;
  final bool dark;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, item) in items.indexed) ...[
        if (i > 0)
          Container(width: 1, height: 8.33.r, color: dark ? AppColor.white.withValues(alpha: .14) : AppColor.line),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 1.28.w),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CountUp(
                    item.$1,
                    builder: (context, value) => Text(
                      value,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: dark ? 5.45.sp : 4.2.sp,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: dark ? AppColor.white : AppColor.ink,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 4.9.r,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.$2,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 2.45.sp,
                        fontWeight: FontWeight.w600,
                        color: dark ? AppColor.white.withValues(alpha: .66) : AppColor.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}

/// Large person header in the unit's colours, for a person's day and month.
class PersonHero extends StatelessWidget implements Flush {
  const PersonHero({super.key, required this.person, required this.pill, this.child});

  final J person;
  final String pill;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final brand = unitBrand(person.j('site').s('key'));
    final details = [person.s('code'), person.s('designation'), person.s('department')].whereType<String>().join(' · ');
    return NightHero(
      colors: (brand.main, brand.dark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(person, size: 21.15.r, ring: true),
              SizedBox(width: 4.49.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HeroPill(pill),
                    SizedBox(height: 1.04.h),
                    Text(
                      titleCase(person.s('name') ?? ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.h2.copyWith(color: AppColor.white, fontSize: 6.09.sp),
                    ),
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .7)),
                    ),
                  ],
                ),
              ),
              if (brand.logo != null) ...[
                SizedBox(width: 3.21.w),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3.85.r),
                  child: Image.asset(brand.logo!, width: 13.46.r, height: 13.46.r),
                ),
              ],
            ],
          ),
          if (child != null) ...[SizedBox(height: 2.37.h), child!],
        ],
      ),
    );
  }
}
