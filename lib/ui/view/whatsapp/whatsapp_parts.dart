import 'package:flutter/cupertino.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import 'chat_view.dart';

const waGreen = Color(0xFF0F6B3A);

/// "Today 09:21 AM", "Yesterday", "12 Dec".
String waTime(String? iso) {
  if (iso == null) return '';
  final day = when(iso, 'yyyy-MM-dd'), today = pkToday();
  if (day == isoDay(today)) return when(iso, 'hh:mm a');
  if (day == isoDay(today.subtract(const Duration(days: 1)))) return 'Yesterday';
  return when(iso, 'd MMM');
}

/// The first letter of a customer on their own colour.
class WaFace extends StatelessWidget {
  const WaFace(this.name, {super.key, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letters = name.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF34C46B), waGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: letters.isEmpty
          ? Icon(CupertinoIcons.person_fill, size: size * .5, color: CupertinoColors.white)
          : Text(
              letters[0].toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: size * .4, fontWeight: FontWeight.w800, color: CupertinoColors.white),
            ),
    );
  }
}

/// One chat in a list: who, the last message, on which company number, and
/// how long they wait for an answer.
class WaChatTile extends StatelessWidget {
  const WaChatTile(this.chat, {super.key});

  final J chat;

  @override
  Widget build(BuildContext context) {
    final waiting = chat.b('waiting');
    final logo = unitBrand(chat.j('site').s('key')).logo;
    return ParcCard(
      padding: EdgeInsets.symmetric(horizontal: 4.17.w, vertical: 1.6.h),
      onTap: () => AppRoutes.push(ChatView(id: chat.i('id'), name: chat.s('name'))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WaFace(chat.s('name') ?? '', size: 12.18.r),
          SizedBox(width: 3.4.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.s('name') ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: P.title.copyWith(fontSize: 4.36.sp),
                      ),
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      waTime(chat.s('at')),
                      style: P.small.copyWith(
                        fontSize: 3.03.sp,
                        color: waiting ? waGreen : P.muted,
                        fontWeight: waiting ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: .2.h),
                Text(
                  '${chat.b('mine') ? 'We: ' : ''}${chat.s('text') ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: P.small.copyWith(color: P.ink2),
                ),
                SizedBox(height: .8.h),
                Row(
                  children: [
                    if (logo != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(1.2.r),
                        child: Image.asset(logo, width: 4.8.r, height: 4.8.r, fit: BoxFit.cover),
                      ),
                      SizedBox(width: 1.4.w),
                    ],
                    Expanded(
                      child: Text(
                        chat.s('number') ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: P.small.copyWith(fontSize: 3.03.sp),
                      ),
                    ),
                    if (waiting) ToneTag('Waiting ${chat.s('waited') ?? ''}', tone: 'warn'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
