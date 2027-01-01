import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show InkWell, LinearProgressIndicator, Material, MaterialType, Scaffold;
import 'package:video_player/video_player.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/chat_controller.dart';
import '../../../core/controllers/download_controller.dart';
import '../../../core/controllers/player_controller.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/services/file_service.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../components/custom_appbar.dart';
import '../../parc/loading.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';

/// One chat, as it was written: the customer at the left, the company at the
/// right, the newest message at the bottom. It can only be read here.
class ChatView extends StatefulWidget {
  const ChatView({super.key, required this.id, this.name});

  final int id;
  final String? name;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  late final _chat = ChatController(widget.id);
  Timer? _again;
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: _chat.refresh);

  @override
  void initState() {
    super.initState();
    _life;
    _chat.more();
    _again = Timer.periodic(Motion.poll, (_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) _chat.refresh();
    });
  }

  @override
  void dispose() {
    _again?.cancel();
    _life.dispose();
    _chat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _chat, builder: (context, _) => _page());

  Widget _page() => Scaffold(
    backgroundColor: AppColor.transparent,
    appBar: CustomAppBar(title: _chat.chat?.s('name') ?? widget.name ?? 'Chat'),
    body: SafeArea(
      child: _chat.rows.isEmpty
          ? (_chat.error != null
                ? Message(_chat.error!.message, action: 'Try again', onAction: _chat.more)
                : _chat.busy
                ? const AppLoadingView(label: 'Loading messages…')
                : const Message('No messages.'))
          : Column(
              children: [
                _top(),
                Expanded(child: _list()),
              ],
            ),
    ),
  );

  /// Whose chat it is and on which of the company's numbers.
  Widget _top() {
    final logo = unitBrand(_chat.number.j('site').s('key')).logo;
    return Padding(
      padding: EdgeInsets.fromLTRB(5.77.w, 1.2.h, 5.77.w, .6.h),
      child: ParcCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.symmetric(horizontal: 3.85.w, vertical: 1.3.h),
        child: Row(
          children: [
            if (logo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(2.6.r),
                child: Image.asset(logo, width: 9.6.r, height: 9.6.r, fit: BoxFit.cover),
              ),
              SizedBox(width: 3.w),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    {?_chat.number.s('title'), ?_chat.number.j('holder').s('name')}.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 3.9.sp),
                  ),
                  if (_chat.chat?.s('phone') != null) Text('Customer ${_chat.chat!.s('phone')}', style: AppText.small),
                ],
              ),
            ),
            if (_chat.chat?.b('waiting') ?? false) ToneTag('Waiting ${_chat.chat!.s('waited')}', tone: 'warn'),
          ],
        ),
      ),
    );
  }

  Widget _list() => NotificationListener<ScrollNotification>(
    onNotification: (n) {
      if (n.metrics.extentAfter < 400) unawaited(_chat.more());
      return false;
    },
    child: ListView.builder(
      reverse: true,
      padding: EdgeInsets.fromLTRB(5.77.w, 1.h, 5.77.w, 2.4.h),
      itemCount: _chat.rows.length + (_chat.hasMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _chat.rows.length) {
          return Padding(
            padding: EdgeInsets.all(4.r),
            child: const Center(child: CupertinoActivityIndicator()),
          );
        }
        final m = _chat.rows[i], day = when(m.s('at'), 'yyyy-MM-dd');
        final first = i + 1 == _chat.rows.length || when(_chat.rows[i + 1].s('at'), 'yyyy-MM-dd') != day;
        return Column(key: ValueKey(m.i('id')), children: [if (first) _Day(m.s('at')), _Bubble(m)]);
      },
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day(this.at);

  final String? at;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.symmetric(vertical: 1.4.h),
    padding: EdgeInsets.symmetric(horizontal: 3.4.w, vertical: .5.h),
    decoration: BoxDecoration(
      color: AppColor.white,
      borderRadius: BorderRadius.circular(AppSize.pill),
      border: Border.all(color: AppColor.line),
    ),
    child: Text(
      when(at, 'yyyy-MM-dd') == isoDay(pkToday()) ? 'Today' : when(at, 'EEEE, d MMMM yyyy'),
      style: AppText.small.copyWith(fontSize: 3.03.sp, fontWeight: FontWeight.w600),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);

  final J m;

  @override
  Widget build(BuildContext context) {
    final mine = m.b('mine'), file = m.j('file'), mime = file.s('mime') ?? '';
    final round = Radius.circular(4.2.r), sharp = Radius.circular(1.2.r);
    final grey = AppText.small.copyWith(fontSize: 2.9.sp, color: AppColor.muted);
    final Widget? attached =
        m.b('deleted') || (file.isEmpty && const ['text', 'button', 'interactive'].contains(m.s('type')))
        ? null
        : file.isEmpty || !file.b('ready')
        ? _FileLine(m.s('label') ?? 'This message cannot be shown here', file.isEmpty ? null : 'Not received yet')
        : mime.startsWith('image/')
        ? _Picture(file)
        : mime.startsWith('audio/')
        ? _Voice(file)
        : mime.startsWith('video/')
        ? _FileLine(
            'Video',
            bytes(file.n('size')),
            icon: CupertinoIcons.play_circle_fill,
            onTap: () => AppRoutes.push(_Film(file)),
          )
        : _Document(file);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * .78).clamp(0, 520)),
        margin: EdgeInsets.only(bottom: .9.h),
        padding: EdgeInsets.fromLTRB(3.2.r, 2.2.r, 3.2.r, 1.8.r),
        decoration: BoxDecoration(
          color: mine ? AppColor.bubble : AppColor.white,
          borderRadius: BorderRadius.only(
            topLeft: mine ? round : sharp,
            topRight: mine ? sharp : round,
            bottomLeft: round,
            bottomRight: round,
          ),
          border: Border.all(color: mine ? AppColor.bubbleLine : AppColor.line),
        ),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (m.b('deleted'))
                Text('This message was deleted', style: AppText.small.copyWith(fontStyle: FontStyle.italic)),
              if (attached != null)
                Padding(
                  padding: EdgeInsets.only(bottom: .5.h),
                  child: attached,
                ),
              if (m.s('text') != null)
                Text(
                  m.s('text')!,
                  style: AppText.body.copyWith(color: AppColor.ink, fontSize: 4.04.sp),
                ),
              SizedBox(height: .3.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text('${m.b('edited') ? 'Edited · ' : ''}${when(m.s('at'), 'hh:mm a')}', style: grey),
                  ),
                  if (mine && m.s('status') != null) ...[SizedBox(width: 1.w), _ticks(m.s('status')!)],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sent, delivered, read.
  Widget _ticks(String status) => status == 'failed'
      ? Icon(
          CupertinoIcons.exclamationmark_circle_fill,
          size: 3.6.r,
          color: AppColor.bad,
          semanticLabel: 'Not delivered',
        )
      : Icon(
          status == 'sent' ? CupertinoIcons.checkmark_alt : CupertinoIcons.checkmark_alt_circle_fill,
          size: 3.6.r,
          color: status == 'read' ? AppColor.paani : AppColor.muted,
          semanticLabel: const {'sent': 'Sent', 'delivered': 'Delivered', 'read': 'Read'}[status],
        );
}

String _url(J file) => FileService.chatFile(file.i('id'));

class _Picture extends StatelessWidget {
  const _Picture(this.file);

  final J file;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Photo',
    child: GestureDetector(
      onTap: () => AppRoutes.push(PhotoView(photos: [_url(file)], needsLogin: true)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3.r),
        child: SizedBox(width: 56.r, height: 44.r, child: NetPhoto(_url(file), needsLogin: true)),
      ),
    ),
  );
}

class _FileLine extends StatelessWidget {
  const _FileLine(this.title, this.note, {this.icon = CupertinoIcons.doc_fill, this.onTap, this.busy = false});

  final String title;
  final String? note;
  final IconData icon;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(2.6.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: .6.h),
        child: Row(
          children: [
            busy
                ? const CupertinoActivityIndicator()
                : Icon(icon, size: 8.r, color: onTap == null ? AppColor.muted : AppColor.whatsapp),
            SizedBox(width: 2.4.w),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 3.75.sp),
                  ),
                  if (note != null) Text(note!, style: AppText.small.copyWith(fontSize: 3.03.sp)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A document opens in the phone's own sheet, where it can be read or saved.
class _Document extends StatefulWidget {
  const _Document(this.file);

  final J file;

  @override
  State<_Document> createState() => _DocumentState();
}

class _DocumentState extends State<_Document> {
  final _download = DownloadController();

  @override
  void dispose() {
    _download.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final file = widget.file;
    final problem = await _download.share(
      ApiPath.chatFile(file.i('id')),
      name: file.s('name') ?? 'Document',
      type: file.s('mime'),
    );
    if (problem != null && mounted) Utils.showSnackBar(context, problem);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _download,
    builder: (context, _) => _FileLine(
      widget.file.s('name') ?? 'Document',
      bytes(widget.file.n('size')),
      onTap: _open,
      busy: _download.busy,
    ),
  );
}

/// A voice note: play, pause and how far it is. Only one plays at a time.
class _Voice extends StatefulWidget {
  const _Voice(this.file);

  final J file;

  @override
  State<_Voice> createState() => _VoiceState();
}

class _VoiceState extends State<_Voice> {
  late final _sound = PlayerController(widget.file.i('id'));

  @override
  void dispose() {
    _sound.dispose();
    super.dispose();
  }

  static String _time(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _sound, builder: (context, _) => _line());

  Widget _line() {
    final v = _sound.value;
    return Semantics(
      button: true,
      label: _sound.isPlaying ? 'Pause voice note' : 'Play voice note',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _sound.toggle,
        child: SizedBox(
          width: 52.r,
          child: Row(
            children: [
              SizedBox(
                width: 9.6.r,
                height: 9.6.r,
                child: _sound.busy
                    ? const CupertinoActivityIndicator()
                    : Icon(
                        _sound.isPlaying ? CupertinoIcons.pause_circle_fill : CupertinoIcons.play_circle_fill,
                        size: 9.6.r,
                        color: AppColor.whatsapp,
                      ),
              ),
              SizedBox(width: 2.4.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSize.pill),
                      child: LinearProgressIndicator(
                        value: _sound.part,
                        minHeight: 1.1.r,
                        color: AppColor.whatsapp,
                        backgroundColor: AppColor.whatsapp.withValues(alpha: .18),
                      ),
                    ),
                    SizedBox(height: .4.h),
                    Text(
                      _sound.failed
                          ? 'Could not be played'
                          : v == null
                          ? 'Voice note'
                          : '${_time(v.position)} of ${_time(v.duration)}',
                      style: AppText.small.copyWith(fontSize: 3.03.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A video over the whole screen.
class _Film extends StatefulWidget implements EdgeToEdge {
  const _Film(this.file);

  final J file;

  @override
  State<_Film> createState() => _FilmState();
}

class _FilmState extends State<_Film> {
  late final _film = PlayerController(widget.file.i('id'), voice: false);

  @override
  void initState() {
    super.initState();
    _film.toggle();
  }

  @override
  void dispose() {
    _film.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _film, builder: (context, _) => _page());

  Widget _page() {
    final player = _film.player;
    return Scaffold(
      backgroundColor: AppColor.pureBlack,
      appBar: const CustomAppBar(title: 'Video'),
      body: SafeArea(
        child: Center(
          child: _film.failed
              ? const Message('The video could not be played.')
              : player == null
              ? const CupertinoActivityIndicator(color: AppColor.white)
              : GestureDetector(
                  onTap: _film.toggle,
                  child: AspectRatio(
                    aspectRatio: player.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(player),
                        if (!_film.isPlaying) Icon(CupertinoIcons.play_circle_fill, size: 18.r, color: AppColor.white),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: VideoProgressIndicator(player, allowScrubbing: true),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
