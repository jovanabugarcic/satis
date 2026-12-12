import 'dart:typed_data';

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

  bool proposeCriteria(
    DemoUser actor,
    DemoUser student,
    int chapterId,
    List<String> titles,
  ) {
    final (work, participant) = _criteriaAccess(actor, student);
    return work?.proposeCriteria(chapterId, participant, titles) ?? false;
  }

  bool confirmCriteria(
    DemoUser actor,
    DemoUser student,
    int chapterId,
    List<String> expectedCriteria,
  ) {
    final (work, participant) = _criteriaAccess(actor, student);
    return work?.confirmCriteria(chapterId, participant, expectedCriteria) ??
        false;
  }

  (StudentWork?, ThesisParticipant) _criteriaAccess(
    DemoUser actor,
    DemoUser student,
  ) {
    if (identical(actor, student)) {
      return (studentWork(actor), ThesisParticipant.student);
    }
    return (assignedWork(actor, student), ThesisParticipant.mentor);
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
