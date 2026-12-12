import 'dart:typed_data';

enum ThesisSubmissionStatus {
  pending('Na pregledu'),
  changesRequested('Potrebne izmene'),
  approved('Odobreno'),
  revisionLimitReached('Treća verzija nije odobrena');

  const ThesisSubmissionStatus(this.label);

  final String label;
}

enum ThesisFeedbackCategory {
  required('Mora'),
  suggestion('Predlog'),
  style('Stil');

  const ThesisFeedbackCategory(this.label);

  final String label;
}

enum SuggestionResponse {
  applied('Predlog je primenjen'),
  kept('Zadržana je prethodna formulacija');

  const SuggestionResponse(this.label);

  final String label;
}

typedef OptionalThesisFeedback = ({
  ThesisFeedbackCategory category,
  String text,
});

class ThesisSubmission {
  ThesisSubmission({
    required this.version,
    required this.fileName,
    required this.submittedAt,
    required Uint8List pdfBytes,
  }) : pdfBytes = Uint8List.fromList(pdfBytes).asUnmodifiableView(),
       status = ThesisSubmissionStatus.pending,
       criterionResults = const {},
       correctionNotes = const {};

  ThesisSubmission._reviewed(
    ThesisSubmission submission,
    this.status,
    Map<String, bool> results,
    Map<String, String> notes,
  ) : version = submission.version,
      fileName = submission.fileName,
      submittedAt = submission.submittedAt,
      pdfBytes = submission.pdfBytes,
      criterionResults = Map.unmodifiable(results),
      correctionNotes = Map.unmodifiable(notes);

  static const maxPdfBytes = 25 * 1024 * 1024;

  final int version;
  final String fileName;
  final DateTime submittedAt;
  final Uint8List pdfBytes;
  final ThesisSubmissionStatus status;

  final Map<String, bool> criterionResults;
  final Map<String, String> correctionNotes;

  ThesisSubmission reviewed(
    ThesisSubmissionStatus status,
    Map<String, bool> criterionResults,
    Map<String, String> correctionNotes,
  ) => ThesisSubmission._reviewed(
    this,
    status,
    criterionResults,
    correctionNotes,
  );

  static bool hasPdfHeader(Uint8List bytes) {
    const header = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    if (bytes.length < header.length) return false;
    for (var index = 0; index < header.length; index++) {
      if (bytes[index] != header[index]) return false;
    }
    return true;
  }
}
