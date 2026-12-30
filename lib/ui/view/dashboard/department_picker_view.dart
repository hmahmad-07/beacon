import 'package:flutter/cupertino.dart';
import 'package:beacon/ui/view/notices/day_activity.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/core/extensions/sizer.dart';
import 'package:beacon/core/models/Employees/employes_model.dart';
import 'package:beacon/core/models/module_model.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:beacon/core/utils/department_icons.dart';
import 'package:beacon/ui/components/site_design.dart';
import 'package:beacon/ui/view/dashboard/HR/hr_view.dart';
import 'package:beacon/ui/view/dashboard/employees/employee_list_view.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:beacon/ui/parc/theme.dart';
import 'package:beacon/ui/parc/widgets.dart';

class DepartmentGrid extends StatelessWidget {
  const DepartmentGrid({
    super.key,
    required this.module,
    required this.shop,
    required this.accentColor,
    this.siteImage,
    this.siteName,
    this.description,
    this.heroTag,
  });

  final AppModule module;
  final Shop shop;
  final Color accentColor;
  final String? siteImage;
  final String? siteName;
  final String? description;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final depts = shop.departments ?? [];
    final name = siteName ?? shop.shopName ?? "this project";

    return AnimationLimiter(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SiteScope.wrap(
              accent: accentColor,
              child: SiteHeaderCard(
                title: module.title,
                subtitle: name,
                description: description,
                logoAsset: siteImage,
                heroTag: heroTag,
                badge:
                    "${depts.length} ${depts.length == 1 ? 'dept' : 'depts'}",
              ),
            ),
          ),
          if (module.id == AppModule.hr.id)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 5.77.w),
              sliver: SliverToBoxAdapter(
                child: DayActivity.office('hr', shop: shop.shopId),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 5.77.w),
            sliver: const SliverToBoxAdapter(child: Heading('Departments')),
          ),
          if (depts.isEmpty)
            SliverToBoxAdapter(child: _emptyState(name))
          else
            _grid(context, depts),
        ],
      ),
    );
  }

  Widget _emptyState(String name) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.folder,
              size: 15.w,
              color: AppColor.grey.withValues(alpha: 0.4),
            ),
            2.height,
            Text(
              "No departments in $name",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 3.5.sp, color: AppColor.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, List<Department> depts) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(5.77.w, 0, 5.77.w, 4.15.h),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 3.21.r,
          crossAxisSpacing: 3.21.r,
          childAspectRatio: 0.88,
        ),
        itemCount: depts.length,
        itemBuilder: (context, index) {
          final dept = depts[index];
          return AnimationConfiguration.staggeredGrid(
            position: index,
            columnCount: 3,
            duration: const Duration(milliseconds: 400),
            child: ScaleAnimation(
              scale: 0.92,
              child: FadeInAnimation(
                child: _DepartmentCard(
                  title: dept.departmentName ?? "Department",
                  icon: departmentIcon(dept.departmentName ?? ""),
                  accentColor: accentColor,
                  onTap: () => _openDepartment(context, dept),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openDepartment(BuildContext context, Department dept) {
    final deptName = dept.departmentName ?? "Department";

    if (module.id == AppModule.hr.id) {
      AppRoutes.push(
        HumanResourceView(
          siteName: shop.shopName ?? "N/A",
          siteID: shop.shopId ?? "N/A",
          deptName: deptName,
          deptID: dept.departmentId ?? 0,
          clr: accentColor,
          siteImage: siteImage,
        ),
      );
      return;
    }

    AppRoutes.push(
      EmployeeListView(
        department: deptName,
        departmentId: dept.departmentId,
        shopId: shop.shopId,
        shopName: shop.shopName,
        siteImage: siteImage,
      ),
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  const _DepartmentCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ParcCard(
    margin: EdgeInsets.zero,
    padding: EdgeInsets.symmetric(horizontal: 1.92.w, vertical: 1.33.h),
    onTap: onTap,
    child: SizedBox.expand(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GradientIcon(
            icon,
            section: Section.parc,
            accent: accentColor,
            size: 16.03.r,
          ),
          SizedBox(height: 1.18.h),
          Flexible(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: P.title.copyWith(fontSize: 3.6.sp, height: 1.2),
            ),
          ),
        ],
      ),
    ),
  );
}
