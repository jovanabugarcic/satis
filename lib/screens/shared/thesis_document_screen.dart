import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import '../../services/thesis_document_picker.dart';

typedef SavePdfComment = bool Function(PdfCommentAnchor anchor, String text);

class ThesisDocumentScreen extends StatelessWidget {
  const ThesisDocumentScreen({
    required this.submission,
    required this.work,
    required this.chapterId,
    this.focusedComment,
    this.onAddPdfComment,
    super.key,
  });

  final ThesisSubmission submission;
  final StudentWork work;
  final int chapterId;
  final MentorComment? focusedComment;
  final SavePdfComment? onAddPdfComment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(submission.fileName)),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: work,
          builder: (context, _) => ThesisPdfPreview(
            submission: submission,
            enableAnnotations: true,
            comments: work
                .commentsFor(chapterId, submission.version)
                .where((comment) => comment.pdfAnchor != null)
                .toList(),
            focusedComment: focusedComment,
            onAddPdfComment: onAddPdfComment,
          ),
        ),
      ),
    );
  }
}

class ThesisPdfPreview extends StatefulWidget {
  const ThesisPdfPreview({
    required this.submission,
    this.enableAnnotations = false,
    this.comments = const [],
    this.focusedComment,
    this.onAddPdfComment,
    super.key,
  });

  final ThesisSubmission submission;
  final bool enableAnnotations;
  final List<MentorComment> comments;
  final MentorComment? focusedComment;
  final SavePdfComment? onAddPdfComment;

  @override
  State<ThesisPdfPreview> createState() => _ThesisPdfPreviewState();
}

class _ThesisPdfPreviewState extends State<ThesisPdfPreview> {
  Future<PdfDocument>? _document;
  PdfController? _pageController;
  PdfControllerPinch? _pinchController;
  int? _pageCount;
  int _pageNumber = 1;
  bool _placingComment = false;
  MentorComment? _selectedComment;

  @override
  void initState() {
    super.initState();
    if (!supportsThesisPdf) return;

    _selectedComment = widget.focusedComment;
    _pageNumber = _selectedComment?.pdfAnchor?.page ?? 1;
    _placingComment =
        widget.onAddPdfComment != null && _selectedComment == null;
    final document = PdfDocument.openData(widget.submission.pdfBytes);
    _document = document;
    // The paginated viewer lets the page image and comment pins zoom together.
    if (widget.enableAnnotations ||
        defaultTargetPlatform == TargetPlatform.windows) {
      _pageController = PdfController(
        document: document,
        initialPage: _pageNumber,
      );
    } else {
      _pinchController = PdfControllerPinch(document: document);
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    _pinchController?.dispose();
    if (_document case final document?) unawaited(_closeDocument(document));
    super.dispose();
  }

  Future<void> _closeDocument(Future<PdfDocument> pending) async {
    try {
      final document = await pending;
      if (!document.isClosed) await document.close();
    } on Object {
      // The viewer reports document loading errors.
    }
  }

  void _onDocumentLoaded(PdfDocument document) {
    if (mounted) setState(() => _pageCount = document.pagesCount);
  }

  void _onPageChanged(int pageNumber) {
    if (mounted && pageNumber != _pageNumber) {
      setState(() {
        _pageNumber = pageNumber;
        if (_selectedComment?.pdfAnchor?.page != pageNumber) {
          _selectedComment = null;
        }
      });
    }
  }

  Future<void> _addComment(PdfCommentAnchor anchor) async {
    final save = widget.onAddPdfComment;
    if (!_placingComment || save == null) return;
    setState(() => _placingComment = false);

    final text = await showDialog<String>(
      context: context,
      builder: (_) => _PdfCommentDialog(page: anchor.page),
    );
    if (!mounted || text == null) return;
    if (!save(anchor, text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar u PDF-u nije sačuvan.')),
      );
    }
  }

  void _jumpToComment(MentorComment comment) {
    final controller = _pageController;
    final page = comment.pdfAnchor?.page;
    if (controller == null || page == null || page > (_pageCount ?? 0)) return;

    setState(() {
      _placingComment = false;
      _selectedComment = comment;
    });
    if (_pageNumber != page) controller.jumpToPage(page);
  }

  Future<void> _openCommentList() async {
    final comment = await showModalBottomSheet<MentorComment>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(
              'Komentari u PDF-u',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final comment in widget.comments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mode_comment_outlined),
                title: Text(comment.text),
                subtitle: Text(
                  'Strana ${comment.pdfAnchor!.page} · ${comment.authorName}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(sheetContext).pop(comment),
              ),
          ],
        ),
      ),
    );
    if (mounted && comment != null) _jumpToComment(comment);
  }

  Widget _loading(BuildContext context) => const Center(
    child: CircularProgressIndicator(semanticsLabel: 'Učitavanje PDF-a'),
  );

  Widget _error(BuildContext context, Object error) =>
      _message('PDF dokument nije moguće prikazati.');

  Widget _message(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );

  Widget _buildPagedPdf(PdfController controller) {
    if (!widget.enableAnnotations) {
      return PdfView(
        controller: controller,
        onDocumentLoaded: _onDocumentLoaded,
        onPageChanged: _onPageChanged,
        builders: PdfViewBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          documentLoaderBuilder: _loading,
          errorBuilder: _error,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => PdfView(
        controller: controller,
        onDocumentLoaded: _onDocumentLoaded,
        onPageChanged: _onPageChanged,
        backgroundDecoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        builders: PdfViewBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          documentLoaderBuilder: _loading,
          errorBuilder: _error,
          pageBuilder: (context, image, index, document) =>
              PhotoViewGalleryPageOptions.customChild(
                childSize: constraints.biggest,
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.contained * 4,
                initialScale: PhotoViewComputedScale.contained,
                child: FutureBuilder<PdfPageImage>(
                  future: image,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _message('Stranicu nije moguće prikazati.');
                    }
                    final page = snapshot.data;
                    if (page == null) return _loading(context);

                    return _PdfAnnotationPage(
                      image: page,
                      comments: widget.comments,
                      selectedComment: _selectedComment,
                      onOpenComment: _jumpToComment,
                      onPlaceComment: _placingComment ? _addComment : null,
                    );
                  },
                ),
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageController = _pageController;
    final pinchController = _pinchController;
    if (pageController == null && pinchController == null) {
      return _message(thesisPdfUnavailableMessage);
    }
    final pageCount = _pageCount;
    return Column(
      children: [
        if (pageCount != null && widget.onAddPdfComment != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _placingComment
                ? Row(
                    children: [
                      const Expanded(child: Text('Dodirni mesto na stranici.')),
                      TextButton(
                        onPressed: () =>
                            setState(() => _placingComment = false),
                        child: const Text('Otkaži'),
                      ),
                    ],
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() {
                        _selectedComment = null;
                        _placingComment = true;
                      }),
                      icon: const Icon(Icons.add_comment_outlined),
                      label: const Text('Dodaj komentar'),
                    ),
                  ),
          ),
        Expanded(
          child: pageController != null
              ? _buildPagedPdf(pageController)
              : PdfViewPinch(
                  controller: pinchController!,
                  onDocumentLoaded: _onDocumentLoaded,
                  onPageChanged: _onPageChanged,
                  builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                    options: const DefaultBuilderOptions(),
                    documentLoaderBuilder: _loading,
                    errorBuilder: _error,
                  ),
                ),
        ),
        if (pageCount != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (pageController != null)
                IconButton(
                  tooltip: 'Prethodna strana',
                  onPressed: _pageNumber > 1
                      ? () => pageController.jumpToPage(_pageNumber - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Strana $_pageNumber od $pageCount'),
              ),
              if (pageController != null)
                IconButton(
                  tooltip: 'Sledeća strana',
                  onPressed: _pageNumber < pageCount
                      ? () => pageController.jumpToPage(_pageNumber + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              if (widget.comments.isNotEmpty)
                IconButton(
                  tooltip: 'Komentari u PDF-u',
                  onPressed: _openCommentList,
                  icon: const Icon(Icons.forum_outlined),
                ),
            ],
          ),
        if (_selectedComment case final comment?)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 128),
            child: SingleChildScrollView(
              child: ListTile(
                title: Text(comment.text),
                subtitle: Text(comment.authorName),
                trailing: IconButton(
                  tooltip: 'Sakrij komentar',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _selectedComment = null),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PdfAnnotationPage extends StatelessWidget {
  const _PdfAnnotationPage({
    required this.image,
    required this.comments,
    required this.selectedComment,
    required this.onOpenComment,
    this.onPlaceComment,
  });

  final PdfPageImage image;
  final List<MentorComment> comments;
  final MentorComment? selectedComment;
  final ValueChanged<MentorComment> onOpenComment;
  final ValueChanged<PdfCommentAnchor>? onPlaceComment;

  @override
  Widget build(BuildContext context) {
    final width = image.width;
    final height = image.height;
    if (width == null ||
        height == null ||
        width <= 0 ||
        height <= 0 ||
        image.bytes.isEmpty) {
      return const Center(child: Text('Stranicu nije moguće prikazati.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = applyBoxFit(
          BoxFit.contain,
          Size(width.toDouble(), height.toDouble()),
          constraints.biggest,
        ).destination;
        final placeComment = onPlaceComment;
        return Center(
          child: SizedBox.fromSize(
            size: size,
            child: GestureDetector(
              key: ValueKey('pdf-page-${image.pageNumber}'),
              behavior: HitTestBehavior.opaque,
              onTapUp: placeComment == null
                  ? null
                  : (details) {
                      final position = details.localPosition;
                      if (!size.contains(position)) return;
                      placeComment(
                        PdfCommentAnchor(
                          page: image.pageNumber,
                          x: position.dx / size.width,
                          y: position.dy / size.height,
                        ),
                      );
                    },
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  Image.memory(image.bytes, fit: BoxFit.fill),
                  for (final comment in comments)
                    if (comment.pdfAnchor case final anchor?
                        when anchor.page == image.pageNumber)
                      _commentPin(context, size, comment, anchor),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _commentPin(
    BuildContext context,
    Size size,
    MentorComment comment,
    PdfCommentAnchor anchor,
  ) {
    final colors = Theme.of(context).colorScheme;
    final selected = identical(comment, selectedComment);
    const pinSize = 36.0;
    return Positioned(
      left: size.width * anchor.x - pinSize / 2,
      top: size.height * anchor.y - pinSize / 2,
      width: pinSize,
      height: pinSize,
      child: IconButton.filled(
        tooltip: 'Otvori komentar na strani ${anchor.page}',
        icon: const Icon(Icons.mode_comment_outlined),
        iconSize: 18,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: selected ? colors.primary : colors.secondary,
          foregroundColor: selected ? colors.onPrimary : colors.onSecondary,
        ),
        onPressed: () => onOpenComment(comment),
      ),
    );
  }
}

class _PdfCommentDialog extends StatefulWidget {
  const _PdfCommentDialog({required this.page});

  final int page;

  @override
  State<_PdfCommentDialog> createState() => _PdfCommentDialogState();
}

class _PdfCommentDialogState extends State<_PdfCommentDialog> {
  String _text = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('Komentar na strani ${widget.page}'),
      content: TextField(
        autofocus: true,
        minLines: 2,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Komentar'),
        onChanged: (text) => setState(() => _text = text.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Otkaži'),
        ),
        FilledButton(
          onPressed: _text.isEmpty
              ? null
              : () => Navigator.of(context).pop(_text),
          child: const Text('Sačuvaj komentar'),
        ),
      ],
    );
  }
}
