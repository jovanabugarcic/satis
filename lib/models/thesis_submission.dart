import 'dart:typed_data';

enum ThesisSubmissionStatus {
  pending('Na pregledu'),
  changesRequested('Potrebne izmene'),
  approved('Odobreno');

  const ThesisSubmissionStatus(this.label);

  final String label;
}

class ThesisSubmission {
  ThesisSubmission({
    required this.version,
    required this.fileName,
    required this.submittedAt,
    required Uint8List pdfBytes,
  }) : pdfBytes = Uint8List.fromList(pdfBytes).asUnmodifiableView(),
       status = ThesisSubmissionStatus.pending;

  ThesisSubmission._reviewed(ThesisSubmission submission, this.status)
    : version = submission.version,
      fileName = submission.fileName,
      submittedAt = submission.submittedAt,
      pdfBytes = submission.pdfBytes;

  static const maxPdfBytes = 25 * 1024 * 1024;

  final int version;
  final String fileName;
  final DateTime submittedAt;
  final Uint8List pdfBytes;
  final ThesisSubmissionStatus status;

  ThesisSubmission withStatus(ThesisSubmissionStatus status) =>
      ThesisSubmission._reviewed(this, status);

  static bool hasPdfHeader(Uint8List bytes) {
    const header = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    if (bytes.length < header.length) return false;
    for (var index = 0; index < header.length; index++) {
      if (bytes[index] != header[index]) return false;
    }
    return true;
  }
}
