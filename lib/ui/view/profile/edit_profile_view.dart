import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/network/parc_api.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../components/custom_appbar.dart';
import '../../parc/cupertino.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../shell/home_tab.dart';

/// The person's own phone, email, address and photo.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  /// Gets a picture; replaced in tests.
  static Future<Uint8List?> Function(ImageSource source) pick = _pick;

  static Future<Uint8List?> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  static const _names = ['phone', 'email', 'address'];

  late final J _user = context.read<ParcSession>().user;
  late final Map<String, TextEditingController> _text = {
    for (final n in _names) n: TextEditingController(text: _user.s(n) ?? ''),
  };
  Uint8List? _photo;
  bool _removed = false, _busy = false;
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _changes => {
    for (final n in _names)
      if (_text[n]!.text.trim() != (_user.s(n) ?? '')) n: _text[n]!.text.trim(),
  };

  bool get _changed => _changes.isNotEmpty || _photo != null || _removed;

  Future<void> _choosePhoto() async {
    final has = _photo != null || (_user.has('photo') && !_removed);
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('Profile photo'),
        actions: [
          CupertinoActionSheetAction(onPressed: () => AppRoutes.pop('camera'), child: const Text('Take a photo')),
          CupertinoActionSheetAction(onPressed: () => AppRoutes.pop('photos'), child: const Text('Choose from photos')),
          if (has)
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => AppRoutes.pop('remove'),
              child: const Text('Remove photo'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => AppRoutes.pop(), child: const Text('Cancel')),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'remove') {
      setState(() {
        _photo = null;
        _removed = _user.has('photo');
      });
      return;
    }
    try {
      final picture = await EditProfileView.pick(choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
      if (picture == null || !mounted) return;
      setState(() {
        _photo = picture;
        _removed = false;
        _errors = {..._errors}..remove('photo');
      });
    } on PlatformException {
      if (mounted) {
        Utils.showSnackBar(
          context,
          choice == 'camera'
              ? 'The camera could not be opened. Allow it for PARC in the phone’s settings.'
              : 'Your photos could not be opened. Allow them for PARC in the phone’s settings.',
        );
      }
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      await context.read<ParcSession>().updateProfile(_changes, photo: _photo, removePhoto: _removed);
      if (!mounted) return;
      Utils.showSnackBar(context, 'Your profile is saved.');
      setState(() {
        _busy = false;
        _photo = null;
        _removed = false;
      });
      _done = true;
      AppRoutes.pop();
    } on ParcError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = e.fields;
      });
      if (e.fields.isEmpty && !e.loginEnded) Utils.showSnackBar(context, e.message);
    }
  }

  bool _done = false;

  Future<void> _leave() async {
    final leave = await askYes(
      context,
      title: 'Leave without saving?',
      message: 'What you changed here will be lost.',
      yes: 'Leave',
      no: 'Stay',
      danger: true,
    );
    if (!leave || !mounted) return;
    setState(() => _done = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => AppRoutes.pop());
  }

  @override
  Widget build(BuildContext context) {
    final name = signedInName(context.read<ParcSession>());
    return PopScope(
      canPop: _done || (!_changed && !_busy),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy) _leave();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(title: 'Edit profile', onTap: () => Navigator.maybePop(context)),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
          children: entering([
            _Photo(
              user: _removed ? J({..._user.raw, 'photo': null}) : _user,
              picture: _photo,
              error: _errors['photo'],
              onTap: _busy ? null : _choosePhoto,
            ),
            SizedBox(height: 2.37.h),
            ParcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Field(
                    label: 'Phone',
                    icon: CupertinoIcons.phone_fill,
                    controller: _text['phone']!,
                    keyboard: TextInputType.phone,
                    hints: const [AutofillHints.telephoneNumber],
                    max: 30,
                    error: _errors['phone'],
                    onChanged: () => setState(() {}),
                  ),
                  _Field(
                    label: 'Email',
                    icon: CupertinoIcons.mail_solid,
                    controller: _text['email']!,
                    keyboard: TextInputType.emailAddress,
                    hints: const [AutofillHints.email],
                    max: 254,
                    note: 'You can also sign in with this email.',
                    error: _errors['email'],
                    onChanged: () => setState(() {}),
                  ),
                  _Field(
                    label: 'Address',
                    icon: CupertinoIcons.house_fill,
                    controller: _text['address']!,
                    keyboard: TextInputType.multiline,
                    hints: const [AutofillHints.fullStreetAddress],
                    max: 500,
                    lines: 3,
                    error: _errors['address'],
                    onChanged: () => setState(() {}),
                    last: true,
                  ),
                ],
              ),
            ),
            PillButton(
              _busy ? 'Saving…' : 'Save changes',
              icon: _busy ? null : CupertinoIcons.checkmark_alt,
              wide: true,
              busy: _busy,
              onTap: _changed && !_busy ? _save : null,
            ),
            SizedBox(height: 2.07.h),
            Text(
              '${name.isEmpty ? 'Your name' : 'Your name ($name)'}, employee code, site, department and password are '
              'changed by the admin.',
              textAlign: TextAlign.center,
              style: P.small,
            ),
          ]),
        ),
      ),
    );
  }
}

/// The photo with a small camera on it.
class _Photo extends StatelessWidget {
  const _Photo({required this.user, required this.picture, required this.onTap, this.error});

  final J user;
  final Uint8List? picture;
  final VoidCallback? onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final size = 28.21.r;
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Change photo',
          excludeSemantics: true,
          child: PressScale(
            scale: .95,
            child: GestureDetector(
              onTap: onTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (picture == null)
                    Avatar(user, size: size, ring: true)
                  else
                    Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: P.gold, width: 2),
                        image: DecorationImage(image: MemoryImage(picture!), fit: BoxFit.cover),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 9.62.r,
                      height: 9.62.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: P.goldFill,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(CupertinoIcons.camera_fill, size: 4.81.r, color: P.night),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        CupertinoButton(
          onPressed: onTap,
          child: Text(
            'Change photo',
            style: P.title.copyWith(fontSize: 4.05.sp, color: P.goldText),
          ),
        ),
        if (error != null)
          Text(
            error!,
            textAlign: TextAlign.center,
            style: P.small.copyWith(color: P.bad),
          ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.icon,
    required this.controller,
    required this.keyboard,
    required this.hints,
    required this.max,
    required this.onChanged,
    this.lines = 1,
    this.note,
    this.error,
    this.last = false,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType keyboard;
  final List<String> hints;
  final int max, lines;
  final VoidCallback onChanged;
  final String? note, error;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 1.93.h),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: P.small.copyWith(fontWeight: FontWeight.w700, color: P.ink2),
        ),
        SizedBox(height: .74.h),
        Semantics(
          label: label,
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Add your ${label.toLowerCase()}',
            keyboardType: keyboard,
            autofillHints: hints,
            autocorrect: false,
            minLines: lines,
            maxLines: lines,
            inputFormatters: [LengthLimitingTextInputFormatter(max)],
            textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
            onChanged: (_) => onChanged(),
            cursorColor: P.goldDeep,
            crossAxisAlignment: lines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            style: P.body.copyWith(color: P.ink, fontWeight: FontWeight.w600),
            placeholderStyle: P.body.copyWith(color: P.muted),
            padding: EdgeInsets.symmetric(horizontal: 2.56.w, vertical: 1.48.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFBFAF7),
              borderRadius: BorderRadius.circular(4.17.r),
              border: Border.all(color: error == null ? P.line : P.bad),
            ),
            prefix: Padding(
              padding: EdgeInsets.only(left: 3.53.w, top: lines > 1 ? 1.63.h : 0),
              child: Icon(icon, color: P.goldDeep, size: 5.13.r),
            ),
          ),
        ),
        if (error != null || note != null)
          Padding(
            padding: EdgeInsets.only(top: .59.h),
            child: Text(error ?? note!, style: P.small.copyWith(color: error == null ? P.muted : P.bad)),
          ),
      ],
    ),
  );
}
