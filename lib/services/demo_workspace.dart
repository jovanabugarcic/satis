import 'dart:typed_data'; //za cuvanje pdf fajla u obliku bajtova

import '../models/student_work.dart';
import '../models/thesis_submission.dart';
import 'demo_auth_service.dart';

class DemoWorkspace {
  DemoWorkspace(this._auth);

  final DemoAuthService _auth;
  final Map<String, StudentWork> _workByEmail = {
    DemoAuthService.demoStudentEmail: StudentWork.demo(),
  };

  StudentWork? studentWork(DemoUser student) {
    if (!_auth.hasRole(student, UserRole.student)) return null;
    return _workFor(student.email);
  }

  StudentWork? assignedWork(DemoUser mentor, DemoUser student) {
    if (!_auth.canReviewStudent(mentor, student)) return null;
    return _workFor(student.email);
  }

  DemoUser? mentorForStudent(DemoUser student) => _auth.assignedMentor(student);

  String? thesisTitleForMentorRequest(DemoUser mentor, DemoUser student) {
    if (!_auth.hasPendingMentorRequest(mentor, student)) return null;
    return _workByEmail[student.email]?.title;
  }

  bool markCorrection(
    DemoUser student, {
    required int chapterId,
    required int version,
    required String criterion,
    required bool done,
  }) =>
      studentWork(student)?.markCorrection(
        chapterId: chapterId,
        version: version,
        criterion: criterion,
        done: done,
      ) ??
      false;

  bool respondToSuggestion(
    DemoUser student,
    MentorComment comment,
    SuggestionResponse? response,
  ) => studentWork(student)?.respondToSuggestion(comment, response) ?? false;

  bool addChapter(DemoUser student, String title) =>
      studentWork(student)?.addChapter(title) ?? false;

  bool setCriteria(
    DemoUser mentor,
    DemoUser student,
    int chapterId,
    List<String> titles,
  ) {
    return assignedWork(
          mentor,
          student,
        )?.setCriteria(chapterId, ThesisParticipant.mentor, titles) ??
        false;
  }

  bool addMentorComment(DemoUser mentor, DemoUser student, String text) {
    final message = text.trim();
    final work = assignedWork(mentor, student);
    if (work == null || message.isEmpty) return false;

    work.addComment(
      MentorComment(
        authorName: mentor.name,
        text: message,
        createdAt: DateTime.now(),
      ),
    );
    return true;
  }

  bool addPdfComment(
    DemoUser mentor,
    DemoUser student, {
    required int chapterId,
    required int version,
    required PdfCommentAnchor anchor,
    required String text,
  }) {
    final work = assignedWork(mentor, student);
    final chapter = work?.chapterById(chapterId);
    final submission = chapter?.latest;
    final message = text.trim();
    if (work == null ||
        chapter == null ||
        submission == null ||
        submission.version != version ||
        !chapter.canReview(submission) ||
        !anchor.isValid ||
        message.isEmpty) {
      return false;
    }

    work.addComment(
      MentorComment(
        authorName: mentor.name,
        text: message,
        createdAt: DateTime.now(),
        submissionVersion: version,
        chapterId: chapterId,
        pdfAnchor: anchor,
      ),
    );
    return true;
  }

  bool submitThesis(
    DemoUser student, {
    int chapterId = 0,
    required String fileName,
    required Uint8List pdfBytes,
  }) {
    final work = studentWork(student);
    final name = fileName.trim();
    if (work == null ||
        name.isEmpty ||
        pdfBytes.length > ThesisSubmission.maxPdfBytes ||
        !ThesisSubmission.hasPdfHeader(pdfBytes)) {
      return false;
    }

    return work.submitThesis(
      chapterId: chapterId,
      fileName: name,
      pdfBytes: pdfBytes,
    );
  }

  bool reviewThesis(
    DemoUser mentor,
    DemoUser student, {
    int chapterId = 0,
    required int version,
    required String text,
    ThesisSubmissionStatus? status,
    Map<String, bool> criterionResults = const {},
    Map<String, String> correctionNotes = const {},
    ThesisFeedbackCategory category = ThesisFeedbackCategory.suggestion,
    List<OptionalThesisFeedback> optionalFeedback = const [],
  }) {
    final message = text.trim();
    final work = assignedWork(mentor, student);
    if (work == null ||
        (message.isEmpty && criterionResults.isEmpty) ||
        (status == null && category == ThesisFeedbackCategory.required)) {
      return false;
    }

    final outcomeLabel =
        status == ThesisSubmissionStatus.changesRequested &&
            version == ThesisChapter.maxVersions
        ? ThesisSubmissionStatus.revisionLimitReached.label
        : status?.label;
    return work.addThesisReview(
      MentorComment(
        authorName: mentor.name,
        text: message.isNotEmpty ? message : outcomeLabel ?? '',
        createdAt: DateTime.now(),
        submissionVersion: version,
        chapterId: chapterId,
        isReviewSummary: status != null,
        category: switch (status) {
          null => category,
          ThesisSubmissionStatus.changesRequested =>
            ThesisFeedbackCategory.required,
          _ => null,
        },
      ),
      status: status,
      criterionResults: criterionResults,
      correctionNotes: correctionNotes,
      optionalFeedback: [
        for (final note in optionalFeedback)
          MentorComment(
            authorName: mentor.name,
            text: note.text.trim(),
            createdAt: DateTime.now(),
            chapterId: chapterId,
            submissionVersion: version,
            category: note.category,
          ),
      ],
    );
  }

  StudentWork _workFor(String email) {
    return _workByEmail.putIfAbsent(email, StudentWork.new);
  }

  void dispose() {
    for (final work in _workByEmail.values) {
      work.dispose();
    }
  }
}
