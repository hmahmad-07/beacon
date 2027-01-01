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

  /// The module whose pages these are, how its files start, and what one of
  /// its places is called in a request.
  String get module => 'HR';
  String get files => 'hr_';
  String get filter => 'site';
  String get everywhere => 'All sites';

  /// Null for all sites together.
  String? get site => _site;

  String get siteName => _site == null ? everywhere : nameOf(_site!);

  /// [name] is what the site is called when it is none of the known ones.
  String nameOf(String id, [String? name]) =>
      AppProject.all.where((p) => p.id == id).firstOrNull?.shortName ??
      titleCase(sites.where((s) => s.$1 == id).firstOrNull?.$2 ?? name ?? id);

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

/// The month and the store the Inventory pages show.
class StoreScope extends HrScope {
  StoreScope({super.month, super.site});

  @override
  String get module => 'Inventory';
  @override
  String get files => 'inventory_';
  @override
  String get filter => 'store';
  @override
  String get everywhere => 'All stores';

  @override
  String nameOf(String id, [String? name]) => plainName(sites.where((s) => s.$1 == id).firstOrNull?.$2 ?? 'Store $id');

  @override
  StoreScope at(DateTime month) => StoreScope(month: month, site: site)..sites = sites;
}

/// Vouchers on which the ERP has no business.
const noBusiness = '-';

/// The month and the business the Finance pages show.
class FinanceScope extends HrScope {
  FinanceScope({super.month, super.site});

  @override
  String get module => 'Finance';
  @override
  String get files => 'finance_';
  @override
  String get filter => 'business';
  @override
  String get everywhere => 'All businesses';

  @override
  String nameOf(String id, [String? name]) => id == noBusiness || id.isEmpty ? 'Other' : super.nameOf(id, name);

  @override
  FinanceScope at(DateTime month) => FinanceScope(month: month, site: site)..sites = sites;
}

/// The month and the site the Vehicles pages show.
class VehicleScope extends HrScope {
  VehicleScope({super.month, super.site});

  @override
  String get module => 'Vehicles';
  @override
  String get files => 'vehicles_';

  @override
  String nameOf(String id, [String? name]) {
    final known = sites.where((s) => s.$1 == id).firstOrNull?.$2 ?? name;
    final short = super.nameOf(id, name);
    // "Paani 24-D", not "Paani 24-d".
    return known != null && short.toUpperCase() == known.toUpperCase() ? plainName(known) : short;
  }

  @override
  VehicleScope at(DateTime month) => VehicleScope(month: month, site: site)..sites = sites;
}

/// The month and the business the Purchasing pages show.
class PurchaseScope extends HrScope {
  PurchaseScope({super.month, super.site});

  @override
  String get module => 'Purchasing';
  @override
  String get files => 'purchasing_';
  @override
  String get filter => 'business';
  @override
  String get everywhere => 'All businesses';

  @override
  PurchaseScope at(DateTime month) => PurchaseScope(month: month, site: site)..sites = sites;
}

/// "CC TUCK SHOP STORE" and "RICE BASMATI 25KG" as people write them. Short
/// forms and sizes stay as they are.
String plainName(String? text) {
  final t = (text ?? '').trim();
  if (t != t.toUpperCase()) return t;
  return t.replaceAllMapped(
    RegExp('[A-Z]+'),
    (m) => _shortForms.contains(m[0]) || !m[0]!.contains(RegExp('[AEIOUY]'))
        ? m[0]!
        : m[0]![0] + m[0]!.substring(1).toLowerCase(),
  );
}

const _shortForms = {
  ...{'OPD', 'AA', 'UHT', 'AC', 'UPS', 'LED', 'IT', 'UPVC', 'PVC', 'PET', 'CEO', 'EOBI', 'WIP', 'COGS', 'FOC'},
  ...{'WASA', 'WAPDA', 'PESSI', 'AMTEX'},
};
