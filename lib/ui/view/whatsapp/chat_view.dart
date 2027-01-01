import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show InkWell, LinearProgressIndicator, Material, MaterialType, Scaffold;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/network/parc_api.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../components/custom_appbar.dart';
import '../../parc/loading.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import 'whatsapp_parts.dart';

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
  /// The newest first, as the list stands on its head.
  List<J> _rows = const [];
  J? _chat;
  J _number = const J({});
  ParcError? _error;
  int _page = 0, _pages = 1;
  bool _busy = false;
  Timer? _again;
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: _refresh);

  @override
  void initState() {
    super.initState();
    _life;
    _more();
    _again = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) _refresh();
    });
  }

  @override
  void dispose() {
    _again?.cancel();
    _life.dispose();
    super.dispose();
  }

  Future<void> _more() async {
    if (_busy || _page >= _pages) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await ParcApi.get('/whatsapp/chats/${widget.id}', {'page': '${_page + 1}'});
      _take(d, older: true);
    } on ParcError catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _busy = false);
  }

  /// New messages while the chat is open.
  Future<void> _refresh() async {
    if (_busy || _page == 0) return;
    try {
      final d = await ParcApi.get('/whatsapp/chats/${widget.id}', {'page': '1'});
      if (mounted) setState(() => _take(d, older: false));
    } on ParcError {
      // The chat stays as it is until the next time.
    }
  }

  void _take(J d, {required bool older}) {
    final fresh = d.l('rows').reversed.toList(), known = {for (final m in fresh) m.i('id')};
    final others = [
      for (final m in _rows)
        if (!known.contains(m.i('id'))) m,
    ];
    _rows = older ? [...others, ...fresh] : [...fresh, ...others];
    _chat = d.j('chat');
    _number = d.j('number');
    _pages = d.i('pages');
    if (older) _page++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0x00000000),
    appBar: CustomAppBar(title: _chat?.s('name') ?? widget.name ?? 'Chat'),
    body: SafeArea(
      child: _rows.isEmpty
          ? (_error != null
                ? Message(_error!.message, action: 'Try again', onAction: _more)
                : _busy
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
    final logo = unitBrand(_number.j('site').s('key')).logo;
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
                    {?_number.s('title'), ?_number.j('holder').s('name')}.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.title.copyWith(fontSize: 3.9.sp),
                  ),
                  if (_chat?.s('phone') != null) Text('Customer ${_chat!.s('phone')}', style: P.small),
                ],
              ),
            ),
            if (_chat?.b('waiting') ?? false) ToneTag('Waiting ${_chat!.s('waited')}', tone: 'warn'),
          ],
        ),
      ),
    );
  }

  Widget _list() => NotificationListener<ScrollNotification>(
    onNotification: (n) {
      if (n.metrics.extentAfter < 400) unawaited(_more());
      return false;
    },
    child: ListView.builder(
      reverse: true,
      padding: EdgeInsets.fromLTRB(5.77.w, 1.h, 5.77.w, 2.4.h),
      itemCount: _rows.length + (_page < _pages ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _rows.length) {
          return Padding(
            padding: EdgeInsets.all(4.r),
            child: const Center(child: CupertinoActivityIndicator()),
          );
        }
        final m = _rows[i], day = when(m.s('at'), 'yyyy-MM-dd');
        final first = i + 1 == _rows.length || when(_rows[i + 1].s('at'), 'yyyy-MM-dd') != day;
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
      color: P.card,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: P.line),
    ),
    child: Text(
      when(at, 'yyyy-MM-dd') == isoDay(pkToday()) ? 'Today' : when(at, 'EEEE, d MMMM yyyy'),
      style: P.small.copyWith(fontSize: 3.03.sp, fontWeight: FontWeight.w600),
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
    final grey = P.small.copyWith(fontSize: 2.9.sp, color: P.muted);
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
          color: mine ? const Color(0xFFDFF2E4) : P.card,
          borderRadius: BorderRadius.only(
            topLeft: mine ? round : sharp,
            topRight: mine ? sharp : round,
            bottomLeft: round,
            bottomRight: round,
          ),
          border: Border.all(color: mine ? const Color(0xFFC6E5CF) : P.line),
        ),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (m.b('deleted'))
                Text('This message was deleted', style: P.small.copyWith(fontStyle: FontStyle.italic)),
              if (attached != null)
                Padding(
                  padding: EdgeInsets.only(bottom: .5.h),
                  child: attached,
                ),
              if (m.s('text') != null)
                Text(
                  m.s('text')!,
                  style: P.body.copyWith(color: P.ink, fontSize: 4.04.sp),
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
      ? Icon(CupertinoIcons.exclamationmark_circle_fill, size: 3.6.r, color: P.bad, semanticLabel: 'Not delivered')
      : Icon(
          status == 'sent' ? CupertinoIcons.checkmark_alt : CupertinoIcons.checkmark_alt_circle_fill,
          size: 3.6.r,
          color: status == 'read' ? const Color(0xFF1C91B5) : P.muted,
          semanticLabel: const {'sent': 'Sent', 'delivered': 'Delivered', 'read': 'Read'}[status],
        );
}

String _url(J file, {bool play = false}) => '${ParcApi.baseUrl}/whatsapp/media/${file.i('id')}${play ? '?play=1' : ''}';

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
            busy ? const CupertinoActivityIndicator() : Icon(icon, size: 8.r, color: onTap == null ? P.muted : waGreen),
            SizedBox(width: 2.4.w),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: P.title.copyWith(fontSize: 3.75.sp),
                  ),
                  if (note != null) Text(note!, style: P.small.copyWith(fontSize: 3.03.sp)),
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
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    final file = widget.file, name = file.s('name') ?? 'Document';
    try {
      final data = await ParcApi.file('/whatsapp/media/${file.i('id')}');
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(data, name: name, mimeType: file.s('mime'))],
          fileNameOverrides: [name],
        ),
      );
    } on ParcError catch (e) {
      if (mounted) Utils.showSnackBar(context, e.message);
    } catch (_) {
      if (mounted) Utils.showSnackBar(context, 'The file could not be opened.');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) =>
      _FileLine(widget.file.s('name') ?? 'Document', bytes(widget.file.n('size')), onTap: _open, busy: _busy);
}

/// A voice note: play, pause and how far it is. Only one plays at a time.
class _Voice extends StatefulWidget {
  const _Voice(this.file);

  final J file;

  @override
  State<_Voice> createState() => _VoiceState();
}

class _VoiceState extends State<_Voice> {
  static _VoiceState? _playing;

  VideoPlayerController? _sound;
  bool _busy = false, _failed = false;

  @override
  void dispose() {
    if (_playing == this) _playing = null;
    _sound?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _tap() async {
    if (_busy) return;
    final sound = _sound;
    if (sound != null && sound.value.isPlaying) return sound.pause();
    if (_playing != this) await _playing?._sound?.pause();
    _playing = this;
    if (sound != null) {
      if (sound.value.isCompleted) await sound.seekTo(Duration.zero);
      return sound.play();
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final made = VideoPlayerController.networkUrl(
      Uri.parse(_url(widget.file, play: true)),
      httpHeaders: ParcApi.authHeaders,
    );
    try {
      await made.initialize();
      if (!mounted) return made.dispose();
      _sound = made..addListener(_changed);
      await made.play();
    } catch (_) {
      await made.dispose();
      _failed = true;
    }
    if (mounted) setState(() => _busy = false);
  }

  static String _time(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final v = _sound?.value;
    final all = v?.duration.inMilliseconds ?? 0;
    return Semantics(
      button: true,
      label: (v?.isPlaying ?? false) ? 'Pause voice note' : 'Play voice note',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: SizedBox(
          width: 52.r,
          child: Row(
            children: [
              SizedBox(
                width: 9.6.r,
                height: 9.6.r,
                child: _busy
                    ? const CupertinoActivityIndicator()
                    : Icon(
                        (v?.isPlaying ?? false) ? CupertinoIcons.pause_circle_fill : CupertinoIcons.play_circle_fill,
                        size: 9.6.r,
                        color: waGreen,
                      ),
              ),
              SizedBox(width: 2.4.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: all == 0 ? 0 : (v!.position.inMilliseconds / all).clamp(0, 1),
                        minHeight: 1.1.r,
                        color: waGreen,
                        backgroundColor: waGreen.withValues(alpha: .18),
                      ),
                    ),
                    SizedBox(height: .4.h),
                    Text(
                      _failed
                          ? 'Could not be played'
                          : v == null
                          ? 'Voice note'
                          : '${_time(v.position)} of ${_time(v.duration)}',
                      style: P.small.copyWith(fontSize: 3.03.sp),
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
  late final _film = VideoPlayerController.networkUrl(Uri.parse(_url(widget.file)), httpHeaders: ParcApi.authHeaders);
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _film
      ..addListener(_changed)
      ..initialize().then((_) => _film.play()).catchError((Object _) {
        if (mounted) setState(() => _failed = true);
      });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _film.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _film.value;
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: const CustomAppBar(title: 'Video'),
      body: SafeArea(
        child: Center(
          child: _failed
              ? const Message('The video could not be played.')
              : !v.isInitialized
              ? const CupertinoActivityIndicator(color: CupertinoColors.white)
              : GestureDetector(
                  onTap: () => v.isPlaying ? _film.pause() : _film.play(),
                  child: AspectRatio(
                    aspectRatio: v.aspectRatio,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(_film),
                        if (!v.isPlaying)
                          Icon(CupertinoIcons.play_circle_fill, size: 18.r, color: CupertinoColors.white),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: VideoProgressIndicator(_film, allowScrubbing: true),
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
