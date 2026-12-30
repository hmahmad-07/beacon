import 'dart:typed_data';

import 'package:beacon/ui/parc/pdf_page.dart';
import 'package:flutter/material.dart';

/// A report that was made on the phone, in the app's PDF page.
class PdfPreviewView extends StatelessWidget {
  final Uint8List pdfBytes;
  final String fileName;

  const PdfPreviewView({
    super.key,
    required this.pdfBytes,
    required this.fileName,
  });

  @override
  Widget build(BuildContext context) =>
      PdfPage(title: 'Report', name: fileName, load: () async => pdfBytes);
}
