import 'package:flutter/foundation.dart';

import 'thesis_submission.dart';

part 'thesis_chapter.dart';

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
    this.chapterId = 0,
    this.category,
    this.isReviewSummary = false,
  });

  final String authorName;
  final String text;
  final DateTime createdAt;
  final int? submissionVersion;
  final int chapterId;
  final ThesisFeedbackCategory? category;
  final bool isReviewSummary;
}

class StudentWork extends ChangeNotifier {
  StudentWork();

  factory StudentWork.demo() {
    final now = DateTime.now();
    DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);
    return StudentWork()
      .._title = 'Preopterećenost izborom u onboardingu'
      .._dueDate = inDays(38)
      .._chapters.add(
        ThesisChapter._(id: 1, title: 'Rezultati')
          .._criteria = const [
            'Svaka hipoteza ima odgovarajući statistički test.',
            'Vrednosti u tekstu odgovaraju vrednostima u tabelama.',
            'Za ključna poređenja navedena je veličina efekta.',
          ]
          .._proposedBy = ThesisParticipant.student,
      )
      .._chapters.add(ThesisChapter._(id: 2, title: 'Diskusija'))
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
  final Map<MentorComment, SuggestionResponse> _suggestionResponses = {};
  final List<ThesisChapter> _chapters = [
    ThesisChapter._(id: 0, title: 'Završni rad', requiresAgreement: false),
  ];

  String get title => _title;
  DateTime? get dueDate => _dueDate;
  List<Obligation> get obligations => List.unmodifiable(_obligations);
  List<MentorComment> get comments => List.unmodifiable(_comments);
  List<ThesisChapter> get chapters => List.unmodifiable(_chapters.skip(1));
  ThesisChapter get wholeThesis => _chapters.first;
  List<ThesisSubmission> get submissions => wholeThesis.submissions;

  ThesisChapter? chapterById(int id) =>
      id >= 0 && id < _chapters.length ? _chapters[id] : null;

  Iterable<MentorComment> commentsFor(int chapterId, int version) =>
      _comments.where(
        (comment) =>
            comment.chapterId == chapterId &&
            comment.submissionVersion == version,
      );

  SuggestionResponse? suggestionResponseFor(MentorComment comment) =>
      _suggestionResponses[comment];

  bool respondToSuggestion(
    MentorComment comment,
    SuggestionResponse? response,
  ) {
    final chapter = chapterById(comment.chapterId);
    final submission = chapter?.latest;
    if (chapter == null ||
        submission == null ||
        !chapter.canRespondToSuggestions(submission) ||
        comment.submissionVersion != submission.version ||
        comment.category != ThesisFeedbackCategory.suggestion ||
        !_comments.contains(comment)) {
      return false;
    }
    if (response == null) {
      _suggestionResponses.remove(comment);
    } else {
      _suggestionResponses[comment] = response;
    }
    notifyListeners();
    return true;
  }

  bool markCorrection({
    required int chapterId,
    required int version,
    required String criterion,
    required bool done,
  }) {
    final chapter = chapterById(chapterId);
    final submission = chapter?.latest;
    if (chapter == null ||
        submission == null ||
        submission.version != version ||
        !chapter.canMarkCorrections(submission) ||
        !submission.correctionNotes.containsKey(criterion)) {
      return false;
    }
    final completions = chapter._completedCorrections.putIfAbsent(
      version,
      () => {},
    );
    if (done) {
      completions.add(criterion);
    } else {
      completions.remove(criterion);
    }
    notifyListeners();
    return true;
  }

  bool addChapter(String title) {
    final name = title.trim();
    if (name.isEmpty ||
        _chapters.any(
          (chapter) => chapter.title.toLowerCase() == name.toLowerCase(),
        )) {
      return false;
    }
    _chapters.add(ThesisChapter._(id: _chapters.length, title: name));
    notifyListeners();
    return true;
  }

  bool proposeCriteria(
    int chapterId,
    ThesisParticipant author,
    List<String> titles,
  ) {
    final chapter = chapterById(chapterId);
    final criteria = titles.map((title) => title.trim()).toList();
    if (chapter == null ||
        !chapter.canEditCriteria ||
        criteria.length < ThesisChapter.minCriteria ||
        criteria.length > ThesisChapter.maxCriteria ||
        criteria.any((title) => title.isEmpty) ||
        criteria.map((title) => title.toLowerCase()).toSet().length !=
            criteria.length) {
      return false;
    }
    chapter
      .._criteria = List.unmodifiable(criteria)
      .._proposedBy = author
      .._criteriaConfirmed = false;
    notifyListeners();
    return true;
  }

  bool confirmCriteria(
    int chapterId,
    ThesisParticipant actor,
    List<String> expectedCriteria,
  ) {
    final chapter = chapterById(chapterId);
    if (chapter == null ||
        !chapter.canEditCriteria ||
        chapter.criteriaConfirmed ||
        chapter.proposedBy == null ||
        chapter.proposedBy == actor ||
        !listEquals(chapter.criteria, expectedCriteria)) {
      return false;
    }
    chapter._criteriaConfirmed = true;
    notifyListeners();
    return true;
  }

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

  bool submitThesis({
    int chapterId = 0,
    required String fileName,
    required Uint8List pdfBytes,
  }) {
    final chapter = chapterById(chapterId);
    if (chapter == null || chapter.submissionBlock != null) return false;
    chapter._submissions.insert(
      0,
      ThesisSubmission(
        version: chapter.versionCount + 1,
        fileName: fileName,
        submittedAt: DateTime.now(),
        pdfBytes: pdfBytes,
      ),
    );
    notifyListeners();
    return true;
  }

  bool addThesisReview(
    MentorComment comment, {
    ThesisSubmissionStatus? status,
    Map<String, bool> criterionResults = const {},
    Map<String, String> correctionNotes = const {},
    List<MentorComment> optionalFeedback = const [],
  }) {
    final chapter = chapterById(comment.chapterId);
    final submission = chapter?.latest;
    if (chapter == null ||
        submission == null ||
        !chapter.canReview(submission) ||
        comment.submissionVersion != submission.version) {
      return false;
    }

    if (optionalFeedback.isNotEmpty &&
        (status == null ||
            submission.version == ThesisChapter.maxVersions ||
            optionalFeedback.any(
              (note) =>
                  note.chapterId != chapter.id ||
                  note.submissionVersion != submission.version ||
                  (note.category != ThesisFeedbackCategory.suggestion &&
                      note.category != ThesisFeedbackCategory.style) ||
                  note.text.trim().isEmpty,
            ))) {
      return false;
    }

    if (status == null) {
      if (comment.text.isEmpty ||
          criterionResults.isNotEmpty ||
          correctionNotes.isNotEmpty ||
          submission.version == ThesisChapter.maxVersions) {
        return false;
      }
    } else {
      if (status != ThesisSubmissionStatus.approved &&
          status != ThesisSubmissionStatus.changesRequested) {
        return false;
      }
      final criteria = chapter.criteria;
      if (criterionResults.length != criteria.length ||
          !criteria.every(criterionResults.containsKey)) {
        return false;
      }
      if (criteria.isNotEmpty &&
          (status == ThesisSubmissionStatus.approved) !=
              criterionResults.values.every((isMet) => isMet)) {
        return false;
      }
      final requiredFixes = criteria.where(
        (criterion) => criterionResults[criterion] == false,
      );
      if (correctionNotes.length != requiredFixes.length ||
          !requiredFixes.every(
            (criterion) =>
                correctionNotes[criterion]?.trim().isNotEmpty ?? false,
          )) {
        return false;
      }
      final outcome =
          status == ThesisSubmissionStatus.changesRequested &&
              submission.version == ThesisChapter.maxVersions
          ? ThesisSubmissionStatus.revisionLimitReached
          : status;
      chapter._submissions[0] = submission.reviewed(
        outcome,
        criterionResults,
        correctionNotes.map((title, note) => MapEntry(title, note.trim())),
      );
    }
    _comments.insertAll(0, optionalFeedback);
    addComment(comment);
    return true;
  }

  void addComment(MentorComment comment) {
    _comments.insert(0, comment);
    notifyListeners();
  }
}
