import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../models/thesis_submission.dart';
import '../services/thesis_document_picker.dart';

class ThesisDocumentScreen extends StatefulWidget {
  const ThesisDocumentScreen({required this.submission, super.key});

  final ThesisSubmission submission;

  @override
  State<ThesisDocumentScreen> createState() => _ThesisDocumentScreenState();
}

class _ThesisDocumentScreenState extends State<ThesisDocumentScreen> {
  late final _canPreview = supportsThesisPdf;
  late final _document = PdfDocument.openData(widget.submission.pdfBytes);
  late final _controller = PdfControllerPinch(document: _document);
  int? _pageCount;
  int _pageNumber = 1;

  @override
  void dispose() {
    if (_canPreview) {
      _controller.dispose();
      unawaited(_closeDocument());
    }
    super.dispose();
  }

  Future<void> _closeDocument() async {
    try {
      final document = await _document;
      if (!document.isClosed) await document.close();
    } on Exception {
      // Loading errors are shown by the viewer.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canPreview) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.submission.fileName)),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              thesisPdfUnavailableMessage,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final pageCount = _pageCount;

    return Scaffold(
      appBar: AppBar(title: Text(widget.submission.fileName)),
      body: Column(
        children: [
          Expanded(
            child: PdfViewPinch(
              controller: _controller,
              onDocumentLoaded: (document) {
                if (mounted) setState(() => _pageCount = document.pagesCount);
              },
              onPageChanged: (pageNumber) {
                if (mounted && pageNumber != _pageNumber) {
                  setState(() => _pageNumber = pageNumber);
                }
              },
              builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                options: const DefaultBuilderOptions(),
                documentLoaderBuilder: (_) => const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Učitavanje PDF-a',
                  ),
                ),
                errorBuilder: (_, _) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'PDF dokument nije moguće prikazati.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (pageCount != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Strana $_pageNumber od $pageCount'),
              ),
            ),
        ],
      ),
    );
  }
}
