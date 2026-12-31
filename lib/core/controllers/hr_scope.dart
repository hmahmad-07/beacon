import 'package:flutter/foundation.dart';

import '../models/project_model.dart';
import '../utils/json_x.dart';

/// The month and the site the HR pages show. One is shared by the pages that
/// open from each other, so a month chosen on one is chosen on all.
class HrScope extends ChangeNotifier {
  HrScope({DateTime? month, String? site}) : _month = month ?? pkToday(), _site = site;

  DateTime _month;
  String? _site;

  /// Sites with people, by the first page: (id, name).
  List<(String, String)> sites = const [];

  DateTime get month => DateTime(_month.year, _month.month);

  /// `2026-12`
  String get monthKey => isoMonth(_month);

  /// Null for all sites together.
  String? get site => _site;

  String get siteName => _site == null ? 'All sites' : nameOf(_site!);

  String nameOf(String id) =>
      AppProject.all.where((p) => p.id == id).firstOrNull?.shortName ??
      titleCase(sites.where((s) => s.$1 == id).firstOrNull?.$2 ?? id);

  set month(DateTime value) {
    if (isoMonth(value) == monthKey) return;
    _month = value;
    notifyListeners();
  }

  set site(String? value) {
    if (value == _site) return;
    _site = value;
    notifyListeners();
  }

  /// The same with another month, for pages that start in it.
  HrScope at(DateTime month) => HrScope(month: month, site: _site)..sites = sites;
}
