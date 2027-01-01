import 'package:flutter/foundation.dart';

import '../models/Sales/sales_common.dart';
import '../models/project_model.dart';
import 'sales_controller.dart';
import 'sales_period_controller.dart';

/// Sales of both businesses together, or of the one that was chosen. Both are
/// loaded at once, so a change of business shows at once.
class SalesHomeController extends ChangeNotifier {
  SalesHomeController(SalesPeriodController period) {
    for (final p in projects) {
      final b = businessOf(p);
      all[b] = SalesController(business: b, initialFilters: period.filters)
        ..bindPeriod(period, overview)
        ..addListener(notifyListeners);
    }
  }

  static final projects = [AppProject.corporateCanteen, AppProject.paani];

  static SalesBusiness businessOf(AppProject project) =>
      project.id == AppProject.corporateCanteen.id ? SalesBusiness.cc : SalesBusiness.paani;

  /// What the first page of a business needs.
  static Future<void> overview(SalesController c) => Future.wait([c.loadDashboard(), c.loadActivity()]);

  final Map<SalesBusiness, SalesController> all = {};
  AppProject? _one;

  /// Null for both together.
  AppProject? get one => _one;

  set one(AppProject? project) {
    _one = project;
    notifyListeners();
  }

  Iterable<SalesController> get each => all.values;
  bool get loading => each.any((c) => c.dashboardLoading || c.activityLoading);
  bool get ready => each.every((c) => c.dashboard != null && c.activity != null);
  String? get error => [for (final c in each) c.dashboardError ?? c.activityError].nonNulls.firstOrNull;

  Future<void> load() => Future.wait(each.map(overview));

  double sum(double Function(SalesController c) of) => each.fold(0, (s, c) => s + of(c));

  @override
  void dispose() {
    for (final c in each) {
      c.dispose();
    }
    super.dispose();
  }
}
