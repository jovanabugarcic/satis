import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:pdfx/pdfx.dart';

import '../models/thesis_submission.dart';

const thesisPdfUnavailableMessage =
    'Predaja i pregled PDF-a dostupni su u instaliranoj aplikaciji na '
    'Androidu, iOS-u, macOS-u i Windows-u.';

bool get supportsThesisPdf =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      TargetPlatform.fuchsia || TargetPlatform.linux => false,
    };

typedef ThesisDocumentPicker = Future<PickedThesisDocument?> Function();

class PickedThesisDocument {
  const PickedThesisDocument({required this.fileName, required this.pdfBytes});

  final String fileName;
  final Uint8List pdfBytes;
}

Future<PickedThesisDocument?> pickThesisDocument() async {
  if (!supportsThesisPdf) {
    throw const FormatException(thesisPdfUnavailableMessage);
  }

  const pdfFiles = XTypeGroup(
    label: 'PDF',
    extensions: ['pdf'],
    mimeTypes: ['application/pdf'],
    uniformTypeIdentifiers: ['com.adobe.pdf'],
  );
  final file = await openFile(acceptedTypeGroups: [pdfFiles]);
  if (file == null) return null;

  const maxSize = ThesisSubmission.maxPdfBytes;
  const tooLarge = FormatException('PDF ne sme biti veći od 25 MB.');
  if (await file.length() > maxSize) throw tooLarge;

  final data = BytesBuilder(copy: false);
  await for (final chunk in file.openRead()) {
    data.add(chunk);
    if (data.length > maxSize) throw tooLarge;
  }
  final bytes = data.takeBytes();
  if (!ThesisSubmission.hasPdfHeader(bytes)) {
    throw const FormatException('Izaberi ispravan PDF dokument.');
  }

  final PdfDocument document;
  try {
    document = await PdfDocument.openData(bytes);
  } on Exception {
    throw const FormatException('PDF je oštećen ili je zaštićen lozinkom.');
  }
  try {
    if (document.pagesCount < 1) {
      throw const FormatException('PDF mora sadržati barem jednu stranu.');
    }
  } finally {
    await document.close();
  }

  return PickedThesisDocument(fileName: file.name, pdfBytes: bytes);
}
