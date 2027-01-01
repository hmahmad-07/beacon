import 'package:flutter/cupertino.dart';
import '../../core/extensions/sizer.dart';

/// The dashboard's colours (dashboard/static/app.css), for the app's own screens.
abstract final class P {
  static const ink = Color(0xFF0F172A);
  static const ink2 = Color(0xFF475569);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE7E4DC);
  static const cream = Color(0xFFF5F3EE);
  static const card = Color(0xFFFFFFFF);

  static const goldLight = Color(0xFFF0CC6C);
  static const gold = Color(0xFFD4A843);
  static const goldDeep = Color(0xFFC8942A);
  static const goldText = Color(0xFF8A5F0E);
  static const goldSoft = Color(0xFFFBF3DF);
  static const night = Color(0xFF141A28);
  static const night2 = Color(0xFF07090F);

  static const ok = Color(0xFF047857);
  static const okSoft = Color(0xFFECFDF5);
  static const warn = Color(0xFF92400E);
  static const warnSoft = Color(0xFFFFFBEB);
  static const bad = Color(0xFFBE123C);
  static const badSoft = Color(0xFFFFF1F2);
  static const info = Color(0xFF0F6D8C);
  static const infoSoft = Color(0xFFE8F6FA);

  /// Named in every style, because iOS widgets bring a font of their own.
  static const font = 'PlusJakartaSans';

  static const goldFill = LinearGradient(
    colors: [goldLight, gold, goldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const shadow = [
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 18, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x080F172A), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static TextStyle get h1 => TextStyle(
    fontFamily: font,
    fontSize: 7.69.sp,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
    color: ink,
  );
  static TextStyle get h2 => TextStyle(
    fontFamily: font,
    fontSize: 5.45.sp,
    height: 1.25,
    fontWeight: FontWeight.w800,
    letterSpacing: -.2,
    color: ink,
  );
  static TextStyle get title =>
      TextStyle(fontFamily: font, fontSize: 4.65.sp, height: 1.3, fontWeight: FontWeight.w700, color: ink);
  static TextStyle get body => TextStyle(fontFamily: font, fontSize: 4.2.sp, height: 1.45, color: ink2);
  static TextStyle get small =>
      TextStyle(fontFamily: font, fontSize: 3.32.sp, height: 1.4, fontWeight: FontWeight.w400, color: muted);
}

/// Text and background colour of a status word sent by the server.
(Color, Color) toneColors(String? tone) => switch (tone) {
  'ok' => (P.ok, P.okSoft),
  'bad' => (P.bad, P.badSoft),
  'warn' => (P.warn, P.warnSoft),
  'info' => (P.info, P.infoSoft),
  'gold' => (P.goldText, P.goldSoft),
  _ => (P.ink2, const Color(0xFFF1F0EC)),
};

/// One section of the app, coloured like its block in the dashboard's menu.
enum Section {
  fieldflo('FieldFlo', CupertinoIcons.location_solid, Color(0xFF38B6DB), Color(0xFF0F6D8C)),
  alazeem('Al Azeem', CupertinoIcons.checkmark_rectangle_fill, Color(0xFFD9A35F), Color(0xFF8F5520)),
  whatsapp('WhatsApp', CupertinoIcons.chat_bubble_2_fill, Color(0xFF34C46B), Color(0xFF0F6B3A)),
  costing('Costing', CupertinoIcons.plus_slash_minus, Color(0xFFF08A4B), Color(0xFFB23A0E)),
  admin('Admin', CupertinoIcons.person_crop_circle_badge_checkmark, Color(0xFFF0CC6C), Color(0xFFB07D1F)),
  parc('PARC', CupertinoIcons.square_grid_2x2_fill, Color(0xFF273043), Color(0xFF0B0E14));

  const Section(this.label, this.icon, this.light, this.dark);

  final String label;
  final IconData icon;
  final Color light, dark;

  LinearGradient get fill =>
      LinearGradient(colors: [light, dark], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

/// Colours and logo of a unit (CC, Paani, RTH, AA), as on the dashboard.
({Color main, Color dark, String? logo}) unitBrand(String? key) => switch (key) {
  'cc' => (main: const Color(0xFFD9541E), dark: const Color(0xFF0F3D3A), logo: 'assets/units/cc.png'),
  'paani' => (main: const Color(0xFF1C91B5), dark: const Color(0xFF073553), logo: 'assets/units/paani.png'),
  'rth' => (main: const Color(0xFFE0115F), dark: const Color(0xFF1F4AA0), logo: 'assets/units/rth.png'),
  'aa' => (main: const Color(0xFFB9732F), dark: const Color(0xFF4F6B5A), logo: 'assets/units/aa.png'),
  _ => (main: P.gold, dark: P.night, logo: null),
};
