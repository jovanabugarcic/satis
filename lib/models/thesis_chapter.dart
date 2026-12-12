part of 'student_work.dart';

enum ThesisParticipant { student, mentor }

class ThesisChapter {
  ThesisChapter._({
    required this.id,
    required this.title,
    this.requiresAgreement = true,
  });

  static const maxVersions = 3;
  static const minCriteria = 3;
  static const maxCriteria = 5;

  final int id;
  final String title;
  final bool requiresAgreement;
  final List<ThesisSubmission> _submissions = [];
  final Map<int, Set<String>> _completedCorrections = {};
  List<String> _criteria = const [];
  ThesisParticipant? _proposedBy;
  bool _criteriaConfirmed = false;

  List<ThesisSubmission> get submissions => List.unmodifiable(_submissions);
  ThesisSubmission? get latest =>
      _submissions.isEmpty ? null : _submissions.first;
  List<String> get criteria => _criteria;
  ThesisParticipant? get proposedBy => _proposedBy;
  bool get criteriaConfirmed => _criteriaConfirmed;
  bool get canEditCriteria => _submissions.isEmpty;
  bool get isClosed => latest?.status == ThesisSubmissionStatus.approved;
  bool get isExhausted =>
      latest?.status == ThesisSubmissionStatus.revisionLimitReached;
  int get versionCount => _submissions.length;
  Map<String, bool> get latestCriterionResults {
    for (final submission in _submissions) {
      if (submission.criterionResults.isNotEmpty) {
        return submission.criterionResults;
      }
    }
    return const {};
  }

  int get fulfilledCriteria =>
      latestCriterionResults.values.where((isMet) => isMet).length;

  String get roundLabel {
    final version = latest?.version;
    return version == null
        ? 'Predaje 0/$maxVersions'
        : 'Krug revizije $version/$maxVersions';
  }

  bool isCorrectionDone(int version, String criterion) =>
      _completedCorrections[version]?.contains(criterion) ?? false;

  int get openCorrections {
    final submission = latest;
    if (submission == null) return 0;
    return submission.correctionNotes.keys
        .where((criterion) => !isCorrectionDone(submission.version, criterion))
        .length;
  }

  bool awaitsConfirmationFrom(ThesisParticipant participant) =>
      canEditCriteria &&
      !_criteriaConfirmed &&
      _proposedBy != null &&
      _proposedBy != participant;

  bool canMarkCorrections(ThesisSubmission submission) =>
      identical(latest, submission) &&
      submission.status == ThesisSubmissionStatus.changesRequested;

  bool canRespondToSuggestions(ThesisSubmission submission) =>
      identical(latest, submission) &&
      (submission.status == ThesisSubmissionStatus.pending ||
          submission.status == ThesisSubmissionStatus.changesRequested);

  String get progressLabel {
    if (isClosed) return 'Zatvoreno';
    if (isExhausted) return 'Iskorišćene sve revizije';
    if (latest case final submission?) return submission.status.label;
    if (criteriaConfirmed) return 'U pisanju';
    if (proposedBy != null) return 'Dogovor čeka potvrdu';
    return requiresAgreement ? 'Dogovor o kriterijumima' : 'U pripremi';
  }

  String? get submissionBlock {
    if (isClosed) return 'Ova celina je zatvorena. Verzije su u arhivi.';
    if (isExhausted) {
      return 'Treća verzija nije ispunila sve uslove. Dogovori naredni korak sa mentorom.';
    }
    if (latest?.status == ThesisSubmissionStatus.pending) {
      return 'Sačekaj mentorski pregled pre sledeće predaje.';
    }
    if (versionCount >= maxVersions) return 'Iskorišćene su sve tri predaje.';
    if (!_criteriaConfirmed && (requiresAgreement || _criteria.isNotEmpty)) {
      return 'Potvrdite kriterijume pre prve predaje.';
    }
    return null;
  }

  bool canReview(ThesisSubmission submission) =>
      identical(latest, submission) &&
      submission.status == ThesisSubmissionStatus.pending;
}
