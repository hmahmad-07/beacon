import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/parc_session.dart';
import '../../../core/controllers/profile_controller.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../components/custom_appbar.dart';
import '../../parc/cupertino.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../shell/home_tab.dart';

/// The person's own phone, email, address and photo.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  late final _form = ProfileController(context.read<ParcSession>());
  bool _done = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('Profile photo'),
        actions: [
          CupertinoActionSheetAction(onPressed: () => AppRoutes.pop('camera'), child: const Text('Take a photo')),
          CupertinoActionSheetAction(onPressed: () => AppRoutes.pop('photos'), child: const Text('Choose from photos')),
          if (_form.hasPhoto)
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
    if (choice == 'remove') return _form.removePhoto();
    final problem = await _form.choosePhoto(camera: choice == 'camera');
    if (problem != null && mounted) Utils.showSnackBar(context, problem);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final (saved, problem) = await _form.save();
    if (!mounted) return;
    if (saved) {
      Utils.showSnackBar(context, 'Your profile is saved.');
      _done = true;
      AppRoutes.pop();
    } else if (problem != null) {
      Utils.showSnackBar(context, problem);
    }
  }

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
  Widget build(BuildContext context) => ListenableBuilder(listenable: _form, builder: (context, _) => _page());

  Widget _page() {
    final name = signedInName(context.read<ParcSession>());
    return PopScope(
      canPop: _done || (!_form.changed && !_form.busy),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_form.busy) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColor.transparent,
        appBar: CustomAppBar(title: 'Edit profile', onTap: () => AppRoutes.back()),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
          children: entering([
            _Photo(
              user: _form.shown,
              picture: _form.photo,
              error: _form.errors['photo'],
              onTap: _form.busy ? null : _choosePhoto,
            ),
            SizedBox(height: 2.37.h),
            ParcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Field(
                    label: 'Phone',
                    icon: CupertinoIcons.phone_fill,
                    controller: _form.text['phone']!,
                    keyboard: TextInputType.phone,
                    hints: const [AutofillHints.telephoneNumber],
                    max: 30,
                    error: _form.errors['phone'],
                  ),
                  _Field(
                    label: 'Email',
                    icon: CupertinoIcons.mail_solid,
                    controller: _form.text['email']!,
                    keyboard: TextInputType.emailAddress,
                    hints: const [AutofillHints.email],
                    max: 254,
                    note: 'You can also sign in with this email.',
                    error: _form.errors['email'],
                  ),
                  _Field(
                    label: 'Address',
                    icon: CupertinoIcons.house_fill,
                    controller: _form.text['address']!,
                    keyboard: TextInputType.multiline,
                    hints: const [AutofillHints.fullStreetAddress],
                    max: 500,
                    lines: 3,
                    error: _form.errors['address'],
                    last: true,
                  ),
                ],
              ),
            ),
            PillButton(
              _form.busy ? 'Saving…' : 'Save changes',
              icon: _form.busy ? null : CupertinoIcons.checkmark_alt,
              wide: true,
              busy: _form.busy,
              onTap: _form.changed && !_form.busy ? _save : null,
            ),
            SizedBox(height: 2.07.h),
            Text(
              '${name.isEmpty ? 'Your name' : 'Your name ($name)'}, employee code, site, department and password are '
              'changed by the admin.',
              textAlign: TextAlign.center,
              style: AppText.small,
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
                        border: Border.all(color: AppColor.gold, width: AppSize.border),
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
                        gradient: AppGradient.gold,
                        border: Border.all(color: AppColor.white, width: AppSize.border),
                      ),
                      child: Icon(CupertinoIcons.camera_fill, size: 4.81.r, color: AppColor.night),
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
            style: AppText.title.copyWith(fontSize: 4.05.sp, color: AppColor.goldText),
          ),
        ),
        if (error != null)
          Text(
            error!,
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: AppColor.bad),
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
          style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink2),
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
            cursorColor: AppColor.goldDeep,
            crossAxisAlignment: lines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            style: AppText.body.copyWith(color: AppColor.ink, fontWeight: FontWeight.w600),
            placeholderStyle: AppText.body.copyWith(color: AppColor.muted),
            padding: EdgeInsets.symmetric(horizontal: 2.56.w, vertical: 1.48.h),
            decoration: BoxDecoration(
              color: AppColor.field,
              borderRadius: BorderRadius.circular(4.17.r),
              border: Border.all(color: error == null ? AppColor.line : AppColor.bad),
            ),
            prefix: Padding(
              padding: EdgeInsets.only(left: 3.53.w, top: lines > 1 ? 1.63.h : 0),
              child: Icon(icon, color: AppColor.goldDeep, size: 5.13.r),
            ),
          ),
        ),
        if (error != null || note != null)
          Padding(
            padding: EdgeInsets.only(top: .59.h),
            child: Text(
              error ?? note!,
              style: AppText.small.copyWith(color: error == null ? AppColor.muted : AppColor.bad),
            ),
          ),
      ],
    ),
  );
}
