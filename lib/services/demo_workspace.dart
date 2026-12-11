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

    work.submitThesis(fileName: name, pdfBytes: pdfBytes);
    return true;
  }

  bool reviewThesis(
    DemoUser mentor,
    DemoUser student, {
    required int version,
    required String text,
    ThesisSubmissionStatus? status,
  }) {
    final message = text.trim();
    final work = assignedWork(mentor, student);
    if (work == null || message.isEmpty) return false;

    return work.addThesisReview(
      MentorComment(
        authorName: mentor.name,
        text: message,
        createdAt: DateTime.now(),
        submissionVersion: version,
      ),
      status: status,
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
