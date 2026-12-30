import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../core/extensions/sizer.dart';
import '../../core/network/parc_api.dart';
import '../../core/utils/utils.dart';
import '../components/custom_appbar.dart';
import 'loading.dart';
import 'motion.dart';
import 'theme.dart';
import 'widgets.dart';

/// Every PDF of the app opens here first; Share and Print are under it.
class PdfPage extends StatefulWidget {
  const PdfPage({
    super.key,
    required this.title,
    required this.name,
    required this.load,
    this.eyebrow,
    this.viewer = _show,
  });

  final String title;

  /// Name of the file that is shared.
  final String name;
  final String? eyebrow;
  final Future<Uint8List> Function() load;

  /// How the file is drawn; tests use their own.
  final Widget Function(Uint8List data) viewer;

  static Widget _show(Uint8List data) => SfPdfViewer.memory(data);

  @override
  State<PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<PdfPage> {
  late Future<Uint8List> _file = widget.load();

  Future<void> _share(Uint8List data) async {
    try {
      await Printing.sharePdf(bytes: data, filename: widget.name);
    } catch (_) {
      if (mounted) Utils.showSnackBar(context, 'The PDF could not be shared.');
    }
  }

  Future<void> _print(Uint8List data) async {
    try {
      await Printing.layoutPdf(onLayout: (_) async => data, name: widget.name);
    } catch (_) {
      if (mounted) Utils.showSnackBar(context, 'The PDF could not be printed.');
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _file,
    builder: (context, snap) {
      final done = snap.connectionState == ConnectionState.done;
      final data = done ? snap.data : null;
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(
          title: widget.title,
          eyebrow: widget.eyebrow,
          actions: [if (data != null) RoundIcon(CupertinoIcons.share, tooltip: 'Share', onTap: () => _share(data))],
        ),
        body: !done
            ? const AppLoadingView(label: 'Opening the PDF…')
            : data == null
            ? Center(
                child: SingleChildScrollView(
                  child: Message(
                    snap.error is ParcError ? '${snap.error}' : 'The PDF could not be opened.',
                    icon: CupertinoIcons.exclamationmark_circle,
                    action: 'Try again',
                    onAction: () => setState(() => _file = widget.load()),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(child: widget.viewer(data)),
                  Enter(
                    from: const Offset(0, 60),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(top: BorderSide(color: P.line)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.77.w, vertical: 1.48.h),
                        child: Row(
                          children: [
                            Expanded(
                              child: PillButton(
                                'Print',
                                icon: CupertinoIcons.printer_fill,
                                look: ButtonLook.light,
                                wide: true,
                                onTap: () => _print(data),
                              ),
                            ),
                            SizedBox(width: 3.85.w),
                            Expanded(
                              child: PillButton(
                                'Share',
                                icon: CupertinoIcons.share,
                                wide: true,
                                onTap: () => _share(data),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}
