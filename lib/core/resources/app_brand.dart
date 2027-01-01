import 'package:flutter/cupertino.dart';

import 'app_colors.dart';
import 'app_decor.dart';
import 'app_images.dart';

/// Text and background colour of a status word sent by the server.
(Color, Color) toneColors(String? tone) => switch (tone) {
  'ok' => (AppColor.ok, AppColor.okSoft),
  'bad' => (AppColor.bad, AppColor.badSoft),
  'warn' => (AppColor.warn, AppColor.warnSoft),
  'info' => (AppColor.info, AppColor.infoSoft),
  'gold' => (AppColor.goldText, AppColor.goldSoft),
  _ => (AppColor.ink2, AppColor.plainSoft),
};

/// One section of the app, coloured like its block in the dashboard's menu.
enum Section {
  fieldflo('FieldFlo', CupertinoIcons.location_solid, AppColor.fieldfloLight, AppColor.info),
  alazeem('Al Azeem', CupertinoIcons.checkmark_rectangle_fill, AppColor.alazeemLight, AppColor.alazeemDark),
  whatsapp('WhatsApp', CupertinoIcons.chat_bubble_2_fill, AppColor.whatsappLight, AppColor.whatsapp),
  costing('Costing', CupertinoIcons.plus_slash_minus, AppColor.costingLight, AppColor.costingDark),
  admin('Admin', CupertinoIcons.person_crop_circle_badge_checkmark, AppColor.goldLight, AppColor.adminDark),
  parc('PARC', CupertinoIcons.square_grid_2x2_fill, AppColor.parcLight, AppColor.parcDark);

  const Section(this.label, this.icon, this.light, this.dark);

  final String label;
  final IconData icon;
  final Color light, dark;

  LinearGradient get fill => AppGradient.slant(light, dark);
}

/// Colours and logo of a unit (CC, Paani, RTH, AA), as on the dashboard.
({Color main, Color dark, String? logo}) unitBrand(String? key) => switch (key) {
  'cc' => (main: AppColor.cc, dark: AppColor.ccDark, logo: AppImage.cc),
  'paani' => (main: AppColor.paani, dark: AppColor.paaniDark, logo: AppImage.paani),
  'rth' => (main: AppColor.rth, dark: AppColor.rthDark, logo: AppImage.rth),
  'aa' => (main: AppColor.aa, dark: AppColor.aaDark, logo: AppImage.aa),
  _ => (main: AppColor.gold, dark: AppColor.night, logo: null),
};
