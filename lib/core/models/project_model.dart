import 'package:flutter/material.dart';

import '../resources/resources.dart';

class AppProject {
  final String id;
  final String name;
  final String shortName;
  final String asset;
  final Color accent;

  const AppProject({
    required this.id,
    required this.name,
    required this.shortName,
    required this.asset,
    required this.accent,
  });

  static final AppProject snackShack = AppProject(
    id: "POS-0001",
    name: "Snack Shack",
    shortName: "Snack Shack",
    asset: AppImage.snackShack,
    accent: AppColor.ss,
  );

  static final AppProject corporateCanteen = AppProject(
    id: "POS-0002",
    name: "Corporate Canteen",
    shortName: "Corporate Canteen",
    asset: AppImage.corporateCanteen,
    accent: AppColor.cc,
  );

  static final AppProject paani = AppProject(
    id: "POS-0003",
    name: "Paani.",
    shortName: "Paani.",
    asset: AppImage.paaniPlace,
    accent: AppColor.paani,
  );

  static final AppProject rabiaTrust = AppProject(
    id: "POS-0010",
    name: "Rabia Trust Hospital",
    shortName: "Rabia Trust Hospital",
    asset: AppImage.rabiaTrust,
    accent: AppColor.rth,
  );

  static final AppProject alAzeem = AppProject(
    id: "POS-0011",
    name: "Al Azeem Foundation",
    shortName: "Al Azeem Foundation",
    asset: AppImage.alAzeem,
    accent: AppColor.aa,
  );

  static final AppProject opd = AppProject(
    id: "POS-0012",
    name: "OPD",
    shortName: "OPD",
    asset: AppImage.opd,
    accent: AppColor.opd,
  );

  static final AppProject amtax = AppProject(
    id: "POS-0009",
    name: "AMTEX",
    shortName: "AMTEX",
    asset: AppImage.amtex,
    accent: AppColor.amtex,
  );

  static final List<AppProject> all = [
    snackShack,
    corporateCanteen,
    paani,
    rabiaTrust,
    alAzeem,
    opd,
    amtax,
  ];

  /// The four sites the PARC central system shows, in display order.
  static final List<AppProject> central = [
    paani,
    alAzeem,
    rabiaTrust,
    corporateCanteen,
  ];
}
