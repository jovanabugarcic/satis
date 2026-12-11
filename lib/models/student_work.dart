import 'package:flutter/foundation.dart';

import 'thesis_submission.dart';

class Obligation {
  const Obligation({
    required this.title,
    required this.category,
    required this.dueDate,
    this.isCompleted = false,
  });

  final String title;
  final String category;
  final DateTime dueDate;
  final bool isCompleted;

  Obligation copyWith({bool? isCompleted}) {
    return Obligation(
      title: title,
      category: category,
      dueDate: dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class MentorComment {
  const MentorComment({
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.submissionVersion,
  });

  final String authorName;
  final String text;
  final DateTime createdAt;
  final int? submissionVersion;
}

class StudentWork extends ChangeNotifier {
  StudentWork();

  factory StudentWork.demo() {
    final now = DateTime.now();
    DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);
    return StudentWork()
      .._title = 'Preopterećenost izborom u onboardingu'
      .._dueDate = inDays(38)
      .._obligations.addAll([
        Obligation(
          title: 'Dovršiti pregled literature',
          category: 'Literatura',
          dueDate: inDays(1),
        ),
        Obligation(
          title: 'Poslati metodologiju mentoru',
          category: 'Mentor',
          dueDate: inDays(3),
        ),
        Obligation(
          title: 'Uneti komentare za rezultate',
          category: 'Rezultati',
          dueDate: inDays(7),
          isCompleted: true,
        ),
        Obligation(
          title: 'Pripremiti plan odbrane',
          category: 'Odbrana',
          dueDate: inDays(14),
        ),
      ]);
  }

  String _title = '';
  DateTime? _dueDate;
  final List<Obligation> _obligations = [];
  final List<MentorComment> _comments = [];
  final List<ThesisSubmission> _submissions = [];

  String get title => _title;
  DateTime? get dueDate => _dueDate;
  List<Obligation> get obligations => List.unmodifiable(_obligations);
  List<MentorComment> get comments => List.unmodifiable(_comments);
  List<ThesisSubmission> get submissions => List.unmodifiable(_submissions);

  void updateProject({required String title, required DateTime? dueDate}) {
    _title = title.trim();
    _dueDate = dueDate;
    notifyListeners();
  }

  void addObligation(Obligation obligation) {
    _obligations.insert(0, obligation);
    notifyListeners();
  }

  void updateObligation(Obligation previous, Obligation updated) {
    final index = _obligations.indexOf(previous);
    if (index == -1) return;
    _obligations[index] = updated;
    notifyListeners();
  }

  void removeObligation(Obligation obligation) {
    if (_obligations.remove(obligation)) notifyListeners();
  }

  void submitThesis({required String fileName, required Uint8List pdfBytes}) {
    _submissions.insert(
      0,
      ThesisSubmission(
        version: _submissions.length + 1,
        fileName: fileName,
        submittedAt: DateTime.now(),
        pdfBytes: pdfBytes,
      ),
    );
    notifyListeners();
  }

  bool addThesisReview(
    MentorComment comment, {
    ThesisSubmissionStatus? status,
  }) {
    final index = _submissions.indexWhere(
      (submission) => submission.version == comment.submissionVersion,
    );
    if (index == -1) return false;
    if (status != null) {
      _submissions[index] = _submissions[index].withStatus(status);
    }
    addComment(comment);
    return true;
  }

  void addComment(MentorComment comment) {
    _comments.insert(0, comment);
    notifyListeners();
  }
}
