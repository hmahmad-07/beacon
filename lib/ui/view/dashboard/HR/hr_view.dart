import 'package:beacon/ui/components/site_design.dart';
import 'package:beacon/ui/components/custom_appbar.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:iconsx_plus/iconsx_plus.dart';
import 'package:beacon/core/extensions/sizer.dart';
import 'package:beacon/ui/view/dashboard/HR/emp_salary_type_view.dart';
import 'package:beacon/ui/view/dashboard/HR/salary_cost_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/attendance_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/headcount_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/monthly_hr_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/budget_headcount_report_view.dart';
import 'package:flutter/cupertino.dart';
import '../../../parc/motion.dart';
import '../../../parc/widgets.dart';

class HumanResourceView extends StatefulWidget {
  final String siteName;
  final String siteID;
  final String deptName;
  final int deptID;
  final Color clr;
  final String? siteImage;
  const HumanResourceView({
    super.key,
    required this.siteName,
    required this.siteID,
    required this.deptName,
    required this.deptID,
    required this.clr,
    this.siteImage,
  });

  @override
  State<HumanResourceView> createState() => _HumanResourceViewState();
}

class _HumanResourceViewState extends State<HumanResourceView> {
  static const _reports = [
    (
      'Employment types',
      'Employees and salary by job type',
      CupertinoIcons.person_crop_rectangle_fill,
    ),
    (
      'Salary cost',
      'Salary and paid salary per employee',
      CupertinoIcons.creditcard_fill,
    ),
    (
      'Headcount',
      'Active people in the departments',
      CupertinoIcons.person_3_fill,
    ),
    ('Attendance', 'Every employee, month by month', CupertinoIcons.calendar),
    (
      'Monthly HR report',
      'Headcount, salary, joiners, leavers',
      CupertinoIcons.doc_text_fill,
    ),
    (
      'Headcount budget',
      'Approved budget against actual',
      CupertinoIcons.chart_bar_fill,
    ),
  ];

  Widget _page(String report) {
    final page = switch (report) {
      'Employment types' => EmpSalaryTypeView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
      'Salary cost' => SalaryCostReportView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
      'Attendance' => AttendanceReportView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
      'Headcount budget' => BudgetHeadcountReportView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
      'Headcount' => HeadcountReportView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
      _ => MonthlyHRReportView(
        siteName: widget.siteName,
        siteID: widget.siteID,
        deptName: widget.deptName,
        deptID: widget.deptID,
        siteImage: widget.siteImage,
      ),
    };
    return SiteScope.wrap(accent: widget.clr, child: page);
  }

  @override
  Widget build(BuildContext context) {
    return SiteScope.wrap(
      accent: widget.clr,
      child: Scaffold(
        backgroundColor: AppColor.transparent,
        appBar: CustomAppBar(
          title: widget.deptName,
          eyebrow: 'HR · ${widget.siteName}',
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
          children: entering([
            _buildSiteHeader(),
            const SizedBox.shrink(),
            const Heading('Menu'),
            MenuGrid([
              for (final (title, note, icon) in _reports)
                MenuTile(icon, title, note, () => _page(title)),
            ], accent: widget.clr),
          ]),
        ),
      ),
    );
  }

  Widget _buildSiteHeader() {
    final image = widget.siteImage;
    return SiteHeaderCard(
      title: widget.deptName,
      subtitle: widget.siteName,
      description: "Human resource reports for this department",
      logoAsset: image != null && image.isNotEmpty ? image : null,
      icon: BoxIcons.bx_buildings,
      badge: "${_reports.length} reports",
      margin: EdgeInsets.zero,
    );
  }
}
