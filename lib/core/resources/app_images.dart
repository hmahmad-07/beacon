/// The pictures of the app.
abstract final class AppImage {
  static const appIcon = 'assets/appIcon.png';
  static const logo = 'assets/parc-logo.png';

  /// PARC's sign alone, for dark ground, and in its square.
  static const mark = 'assets/units/parc-mark.png', parc = 'assets/units/parc.png';

  /// The four units: Corporate Canteen, Paani, Al Azeem Foundation, Rabia Trust Hospital.
  static const cc = 'assets/units/cc.png',
      paani = 'assets/units/paani.png',
      aa = 'assets/units/aa.png',
      rth = 'assets/units/rth.png';
  static const units = [cc, paani, aa, rth];

  /// The same businesses as the ERP's places.
  static const snackShack = 'assets/Snack-Shak.png',
      corporateCanteen = 'assets/corporate-canteen.jpg',
      paaniPlace = 'assets/paani.png',
      rabiaTrust = 'assets/Rabia-Trust.png',
      alAzeem = 'assets/Al-Azeem.jpeg',
      opd = 'assets/Rth-OPD.png',
      amtex = 'assets/amtex.png';

  static String fontFile(String weight) => 'assets/fonts/PlusJakartaSans-$weight.ttf';
}
