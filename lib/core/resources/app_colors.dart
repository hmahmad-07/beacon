import 'dart:ui';

/// Every colour of the app. A screen never writes a colour itself: it takes
/// one from here, so a change here changes the whole app. The values are those
/// of the dashboard (dashboard/static/app.css).
abstract final class AppColor {
  // -------- The base: text, lines and paper

  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF111111);
  static const transparent = Color(0x00000000);

  /// Behind a photo or a film.
  static const pureBlack = Color(0xFF000000);

  /// Over a photo.
  static const scrim = Color(0xDD000000);
  static const white20 = Color(0x33FFFFFF);

  /// Headings and figures.
  static const ink = Color(0xFF0F172A);

  /// Running text.
  static const ink2 = Color(0xFF475569);

  /// Notes and icons at rest.
  static const muted = Color(0xFF64748B);

  /// Borders and dividers.
  static const line = Color(0xFFE7E4DC);

  /// Behind every page.
  static const cream = Color(0xFFF5F3EE);

  /// Inside a form's field.
  static const field = Color(0xFFFBFAF7);
  static const chip = Color(0xFFF6F4EE);
  static const plainSoft = Color(0xFFF1F0EC);

  /// The empty part of a bar or ring, and a photo that is still loading.
  static const track = Color(0xFFEDEAE2);

  /// On a tile under the finger; also the soft half of a card's shadow.
  static const pressed = Color(0x0F0F172A);
  static const shadowNear = Color(0x080F172A);
  static const notDone = Color(0xFFC9C4B8);
  static const locked = Color(0xFFB6BCC7);
  static const lockedText = Color(0xFF9AA2B1);
  static const slate = Color(0xFF94A3B8);

  /// Around the app in a wide browser.
  static const webFrame = Color(0xFF111827);

  // -------- Gold, the company's colour

  static const goldPale = Color(0xFFF6DB90);
  static const goldLight = Color(0xFFF0CC6C);
  static const goldGlow = Color(0xFFE5B952);
  static const gold = Color(0xFFD4A843);
  static const goldDeep = Color(0xFFC8942A);
  static const goldShade = Color(0xFFBC8624);
  static const goldDark = Color(0xFFA5741D);

  /// Gold that can be read on white.
  static const goldText = Color(0xFF8A5F0E);
  static const goldSoft = Color(0xFFFBF3DF);
  static const goldBar = Color(0xFFF0E2BD);

  /// Text on a gold button.
  static const onGold = Color(0xFF1A1205);
  static const onGoldSoft = Color(0xFF3B2A08);

  /// See-through steps of the same gold, for lights and sheens.
  static const goldLight0 = Color(0x00F0CC6C);
  static const goldLight5 = Color(0x0DF0CC6C);
  static const goldLight20 = Color(0x33F0CC6C);
  static const goldLight35 = Color(0x59F0CC6C);
  static const gold40 = Color(0x66D4A843);
  static const goldGlow0 = Color(0x00E5B952);
  static const goldGlow4 = Color(0x0AE5B952);
  static const goldGlow18 = Color(0x2EE5B952);
  static const goldGlow20 = Color(0x33E5B952);
  static const goldGlow22 = Color(0x38E5B952);
  static const goldGlow25 = Color(0x40E5B952);
  static const goldGlow30 = Color(0x4DE5B952);
  static const goldGlow40 = Color(0x66E5B952);

  // -------- Night: the dark cards, the drawer and the first screens

  static const night = Color(0xFF141A28);
  static const night2 = Color(0xFF07090F);

  /// The phone's own launch screen (launch_colors.xml, LaunchScreen) has this colour too.
  static const launch = Color(0xFF0B0E17);
  static const drawerTop = Color(0xFF0D111B);
  static const drawerBottom = Color(0xFF05060A);
  static const onNight = Color(0xFFCBD5E1);
  static const onNightFaint = Color(0xFF8391A7);
  static const signOut = Color(0xFFFDA4AF);
  static const nightShadow = Color(0x33070A12);
  static const shadow35 = Color(0x59000000);
  static const shadow40 = Color(0x66000000);

  // -------- What a status says

  static const ok = Color(0xFF047857);
  static const okSoft = Color(0xFFECFDF5);
  static const warn = Color(0xFF92400E);
  static const warnSoft = Color(0xFFFFFBEB);
  static const bad = Color(0xFFBE123C);
  static const badSoft = Color(0xFFFFF1F2);
  static const info = Color(0xFF0F6D8C);
  static const infoSoft = Color(0xFFE8F6FA);

  // -------- The units

  /// Corporate Canteen
  static const cc = Color(0xFFD9541E);
  static const ccDark = Color(0xFF0F3D3A);
  static const paani = Color(0xFF1C91B5);
  static const paaniDark = Color(0xFF073553);

  /// Rabia Trust Hospital
  static const rth = Color(0xFFE0115F);
  static const rthDark = Color(0xFF1F4AA0);

  /// Al Azeem Foundation
  static const aa = Color(0xFFB9732F);
  static const aaDark = Color(0xFF4F6B5A);

  /// Snack Shack
  static const ss = Color(0xFFF88416);
  static const opd = Color(0xFF276FDB);
  static const amtex = Color(0xFF1E2A3A);

  /// See-through steps of Paani's blue, for lights.
  static const paani0 = Color(0x001C91B5);
  static const paani4 = Color(0x0A1C91B5);
  static const paani14 = Color(0x241C91B5);
  static const paani20 = Color(0x331C91B5);
  static const paani28 = Color(0x471C91B5);
  static const peach5 = Color(0x0DE8A98A);
  static const peach30 = Color(0x4DE8A98A);

  // -------- The modules, light and dark end of their tiles

  static const sales = Color(0xFF1D4ED8);
  static const salesLight = Color(0xFF38BDF8);

  /// HR's dark end is [ok].
  static const hrLight = Color(0xFF34D399);
  static const finance = Color(0xFF5B21B6);
  static const inventory = Color(0xFF164FA3);
  static const financeLight = Color(0xFFA78BFA);
  static const purchasing = Color(0xFF9D174D);
  static const purchasingLight = Color(0xFFF472B6);
  static const vehicles = Color(0xFF0E7490);

  /// FieldFlo's dark end is [info].
  static const fieldfloLight = Color(0xFF38B6DB);
  static const alazeemLight = Color(0xFFD9A35F);
  static const alazeemDark = Color(0xFF8F5520);
  static const whatsappLight = Color(0xFF34C46B);
  static const whatsapp = Color(0xFF0F6B3A);
  static const whatsappNight = Color(0xFF0B3D22);

  /// The company's own messages in a chat.
  static const bubble = Color(0xFFDFF2E4);
  static const bubbleLine = Color(0xFFC6E5CF);
  static const costingLight = Color(0xFFF08A4B);
  static const costingDark = Color(0xFFB23A0E);
  static const adminDark = Color(0xFFB07D1F);
  static const parcLight = Color(0xFF273043);
  static const parcDark = Color(0xFF0B0E14);

  // -------- Graphs

  static const teal = Color(0xFF0F766E);
  static const violet = Color(0xFF6D5BD0);
  static const plum = Color(0xFFB83280);

  /// Everything else together.
  static const rest = Color(0xFFB9BEC9);
  static const rose = Color(0xFFFB7185);
  static const quoted = Color(0xFFF1D9B5);
  static const won = Color(0xFFC2541D);

  // -------- Paper of the PDF reports

  static const pdfInk = Color(0xFF14213D);
  static const pdfMuted = Color(0xFF6B7280);
  static const pdfLine = Color(0xFFE4DFD2);
  static const pdfZebra = Color(0xFFFBF8F1);
}
