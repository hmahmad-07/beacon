import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../network/parc_api.dart';
import '../resources/app_sizes.dart';
import '../utils/json_x.dart';
import 'parc_session.dart';

/// The form in which a person changes their own phone, email, address and photo.
class ProfileController extends ChangeNotifier {
  ProfileController(this._session) : user = _session.user {
    for (final c in text.values) {
      c.addListener(notifyListeners);
    }
  }

  static const _names = ['phone', 'email', 'address'];

  final ParcSession _session;

  /// As it was when the form was opened.
  final J user;
  late final Map<String, TextEditingController> text = {
    for (final n in _names) n: TextEditingController(text: user.s(n) ?? ''),
  };

  Uint8List? photo;
  bool removed = false, busy = false;

  /// What the server did not accept, by field.
  Map<String, String> errors = const {};

  /// Gets a picture; replaced in tests.
  static Future<Uint8List?> Function(ImageSource source) pick = _pick;

  static Future<Uint8List?> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: AppSize.photo,
      maxHeight: AppSize.photo,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  bool get hasPhoto => photo != null || (user.has('photo') && !removed);

  /// The person as the form shows them.
  J get shown => removed ? J({...user.raw, 'photo': null}) : user;

  Map<String, String> get _changes => {
    for (final n in _names)
      if (text[n]!.text.trim() != (user.s(n) ?? '')) n: text[n]!.text.trim(),
  };

  bool get changed => _changes.isNotEmpty || photo != null || removed;

  void removePhoto() {
    photo = null;
    removed = user.has('photo');
    notifyListeners();
  }

  /// Null when it worked or nothing was chosen, otherwise a sentence for the person.
  Future<String?> choosePhoto({required bool camera}) async {
    try {
      final picture = await pick(camera ? ImageSource.camera : ImageSource.gallery);
      if (picture == null || _gone) return null;
      photo = picture;
      removed = false;
      errors = {...errors}..remove('photo');
      notifyListeners();
      return null;
    } on PlatformException {
      return camera
          ? 'The camera could not be opened. Allow it for PARC in the phone’s settings.'
          : 'Your photos could not be opened. Allow them for PARC in the phone’s settings.';
    }
  }

  /// Whether it was saved, and a sentence when something else than a field is wrong.
  Future<(bool, String?)> save() async {
    busy = true;
    errors = const {};
    notifyListeners();
    String? problem;
    var saved = false;
    try {
      await _session.updateProfile(_changes, photo: photo, removePhoto: removed);
      saved = true;
      photo = null;
      removed = false;
    } on ParcError catch (e) {
      errors = e.fields;
      if (e.fields.isEmpty && !e.loginEnded) problem = e.message;
    }
    busy = false;
    if (!_gone) notifyListeners();
    return (saved, problem);
  }

  bool _gone = false;

  @override
  void dispose() {
    _gone = true;
    for (final c in text.values) {
      c.dispose();
    }
    super.dispose();
  }
}
