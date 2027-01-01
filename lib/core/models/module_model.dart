import 'package:flutter/material.dart';
import 'package:iconsx_plus/iconsx_plus.dart';

class AppModule {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const AppModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  static const hr = AppModule(
    id: "hr",
    title: "HR",
    subtitle: "Reports, salary & headcount",
    icon: BoxIcons.bxs_group,
  );

  static const inventory = AppModule(
    id: "inventory",
    title: "Inventory",
    subtitle: "Store stock & WMS reports",
    icon: BoxIcons.bx_package,
  );

  static const sales = AppModule(
    id: "sales",
    title: "Sales",
    subtitle: "Paani & CC sales reports",
    icon: BoxIcons.bxs_bar_chart_alt_2,
  );

  static const finance = AppModule(
    id: "finance",
    title: "Finance",
    subtitle: "Cash, banks, dues & profit",
    icon: BoxIcons.bx_wallet,
  );

  static const purchasing = AppModule(
    id: "purchasing",
    title: "Purchasing",
    subtitle: "Suppliers, prices & orders",
    icon: BoxIcons.bxs_cart,
  );

  /// Not on Home (Ahmad, 1 Jan 2027: nothing for the CEO). The pages and
  /// their API stay for a transport manager.
  static const vehicles = AppModule(
    id: "vehicles",
    title: "Vehicles",
    subtitle: "Trips, fuel & bottles",
    icon: BoxIcons.bxs_truck,
  );

  /// The tick on the dashboard that opens it. Purchasing has Inventory's.
  String get access => id == vehicles.id
      ? "operations"
      : id == purchasing.id
      ? "inventory"
      : id;

  static const List<AppModule> all = [hr, inventory, sales];
}
