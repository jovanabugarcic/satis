part of 'student_work.dart'; //ovo nije samostalna klasa, vec deo student_work.dart fajla

enum ThesisParticipant { student, mentor } //ko ucestvuje u radu, student ili mentor

class ThesisChapter { //poglavlje rada, sadrzi listu predaja rada, kriterijume i napomene za ispravke
  ThesisChapter._({
    required this.id,
    required this.title,
    this.requiresCriteria = true, //mora imati kriterijume da bi predaja bila validna, default je true
  });

  static const maxVersions = 3;
  static const minCriteria = 3;
  static const maxCriteria = 5;

  final int id;
  final String title;
  final bool requiresCriteria;
  final List<ThesisSubmission> _submissions = [];
  final Map<int, Set<String>> _completedCorrections = {}; //rezultat mentorovih recenzija
  List<String> _criteria = const [];

  List<ThesisSubmission> get submissions => List.unmodifiable(_submissions); //vraca nepromenljivu listu predaja rada, kako bi se sprecile izmene nakon kreiranja objekta
  ThesisSubmission? get latest =>
      _submissions.isEmpty ? null : _submissions.first; //vraca najnoviju predaju rada, ili null ako nema predaja
  ThesisSubmission? submissionForVersion(int version) { //vraca predaju rada za zadatoj verziju, ili null ako ne postoji
    for (final submission in _submissions) {
      if (submission.version == version) return submission;
    }
    return null;
  }

  List<String> get criteria => _criteria; //vraca listu kriterijuma poglavlja
  bool get hasCriteria => _criteria.isNotEmpty; //proverava da li poglavlje ima kriterijume
  bool get canEditCriteria => _submissions.isEmpty;//proverava da li se kriterijumi mogu menjati, dozvoljeno je samo ako nema predaja
  bool get isClosed => latest?.status == ThesisSubmissionStatus.approved; //poglavlje je zatvoreno ako je najnovija predaja odobrena, tj. status je approved
  bool get isExhausted =>
      latest?.status == ThesisSubmissionStatus.revisionLimitReached; //poglavlje je iscrpljeno ako je najnovija predaja dostigla limit revizija, tj. status je revisionLimitReached
  int get versionCount => _submissions.length; //koliko je predaja rada do sada bilo, tj. broj verzija
  Map<String, bool> get latestCriterionResults { //pronalazi najnovije rezultate kriterijuma iz predaje rada, ili praznu mapu ako nema predaja
    for (final submission in _submissions) {
      if (submission.criterionResults.isNotEmpty) {
        return submission.criterionResults;
      }
    }
    return const {};
  }

  int get fulfilledCriteria => //broji koliko vrednosti kriterijuma su zadovoljene (true) u najnovijoj predaji rada
      latestCriterionResults.values.where((isMet) => isMet).length;

  String get summaryLabel => //vraca labelu koja opisuje trenutni status poglavlja, npr. "Na pregledu · Verzija 2 od 3"
      latest == null ? progressLabel : '$progressLabel · $roundLabel';

  String get roundLabel { //vraca labelu koja opisuje trenutnu verziju poglavlja, npr. "Verzija 2 od 3"
    final version = latest?.version;
    return version == null
        ? 'Još nema predaje'
        : 'Verzija $version od $maxVersions';
  }

  Iterable<CriterionTask> get criterionTasks sync* { //sync generator koji vraca vrednosti postupno kljucnom reci yield, za svaki kriterijum poglavlja vraca instancu CriterionTask sa nazivom, statusom, napomenom mentora, verzijom predaje rada i informacijom da li student moze da oznaci kriterijum kao ispunjen
    if (!hasCriteria) return; //ako nema kriterijuma, ne vraca nista
    final submission = latest;
    final previousReview = _reviewWithReportableCorrections;
    for (final criterion in criteria) {
      final correctionSource =
          previousReview?.correctionNotes.containsKey(criterion) == true //ako prethodna recenzija sadrzi napomenu za dati kriterijum, koristi je kao izvor za ispravku, inace koristi najnoviju predaju rada
          ? previousReview
          : null; //ako ne izvor je null
      final taskSubmission = correctionSource ?? submission; //prijava koja sadrzi napomenu za ispravku, ili najnovija predaja rada ako nema napomene
      final accepted = submission?.criterionResults[criterion] == true; //da li je kriterijum zadovoljen u najnovijoj predaji rada
      final status = switch (submission?.status) { //na osnovu statusa najnovije predaje rada i da li je kriterijum zadovoljen, odredjuje status zadatka za dati kriterijum
        null => CriterionTaskStatus.prepare, //ako nema predaje rada, status je prepare
        ThesisSubmissionStatus.pending => //ako je na pregledu 
          correctionSource != null && //ako postoji izvor za ispravku, status je awaitingReview, inace je awaitingSubmission
                  isCorrectionDone(correctionSource.version, criterion)
              ? CriterionTaskStatus.reported
              : CriterionTaskStatus.awaitingReview,
        ThesisSubmissionStatus.approved => CriterionTaskStatus.approved, //kriterijum odobren
        ThesisSubmissionStatus.changesRequested => //ako su potrebne izmene, status zavisi od toga da li je kriterijum zadovoljen ili ne
          accepted
              ? CriterionTaskStatus.approved
              : CriterionTaskStatus.changesRequested,
        ThesisSubmissionStatus.revisionLimitReached => //poslednja verzija se ne moze ponovo predati, status zavisi od toga da li je kriterijum zadovoljen ili ne
          accepted ? CriterionTaskStatus.approved : CriterionTaskStatus.discuss,
      };
      yield ( //za svaki kriterijum vraca instancu CriterionTask sa nazivom, statusom, napomenom mentora, verzijom predaje rada i informacijom da li student moze da oznaci kriterijum kao ispunjen
        chapter: this,
        criterion: criterion,
        note: taskSubmission?.correctionNotes[criterion],
        version: taskSubmission?.version, //verzija u kojoj je napomena nastala
        status: status,
        canMark: correctionSource != null, //da li student moze da oznaci kriterijum kao ispunjen, dozvoljeno je samo ako postoji izvor za ispravku
      );
    }
  }

  bool isCorrectionDone(int version, String criterion) => //da li je za odredjenu verziju odredjeni kriterijum oznacen kao zavrsen, proverava se u mapi _completedCorrections koja cuva set kriterijuma koji su oznaceni kao zavrseni za svaku verziju
      _completedCorrections[version]?.contains(criterion) ?? false;

  ThesisSubmission? get _reviewWithReportableCorrections { //pronalazenje prethodne recenzije za korekcije, vraca prethodnu predaju rada koja je na pregledu i ima napomene za ispravke, ili null ako ne postoji
    if (latest?.status != ThesisSubmissionStatus.pending || versionCount < 2) {
      return null;
    }
    final previous = _submissions[1];
    return previous.status == ThesisSubmissionStatus.changesRequested
        ? previous
        : null;
  }

  bool canRespondToSuggestions(ThesisSubmission submission) => //odgovori na mentorske predloge su dozvoljeni samo za najnoviju predaju rada koja je na pregledu ili ima potrebne izmene, tj. status je pending ili changesRequested
      identical(latest, submission) &&
      (submission.status == ThesisSubmissionStatus.pending ||
          submission.status == ThesisSubmissionStatus.changesRequested);

  String get progressLabel { //opsti tekst stanja poglavlja, npr. "Na pregledu", "Potrebne izmene", "Odobreno", "Treća verzija nije odobrena", "U pisanju", "Čeka kriterijume mentora" ili "U pripremi"
    if (isClosed) return 'Zatvoreno';
    if (isExhausted) return 'Iskorišćene sve tri predaje';
    if (latest case final submission?) return submission.status.label;
    if (hasCriteria) return 'U pisanju';
    return requiresCriteria ? 'Čeka kriterijume mentora' : 'U pripremi';
  }

  String? get submissionBlock { //blokada predaje rada, vraca poruku koja opisuje zasto student ne moze da predaje rad, ili null ako je predaja dozvoljena
    if (isClosed) return 'Ova celina je zatvorena. Verzije su u arhivi.';
    if (isExhausted) {
      return 'Treća verzija nije ispunila sve uslove. Dogovori naredni korak sa mentorom.';
    }
    if (latest?.status == ThesisSubmissionStatus.pending) {
      return 'Sačekaj mentorski pregled pre sledeće predaje.';
    }
    if (versionCount >= maxVersions) return 'Iskorišćene su sve tri predaje.';
    if (requiresCriteria && !hasCriteria) {
      return 'Mentor još nije postavio kriterijume.';
    }
    return null;
  }

  String? submissionBlockFor(Uint8List pdfBytes) { //provera da li je predaja rada blokirana zbog istog pdf fajla, vraca poruku koja opisuje zasto student ne moze da predaje rad sa istim pdf fajlom, ili null ako je predaja dozvoljena
    if (submissionBlock case final block?) return block;
    for (final submission in _submissions) {//provera svakog postojeceg pdfa
      if (listEquals(submission.pdfBytes, pdfBytes)) { //poredi dva niza bajtova 
        return 'Ovaj PDF je isti kao verzija ${submission.version}. '
            'Pošalji izmenjenu verziju.';
      }
    }
    return null;
  }

  bool canReview(ThesisSubmission submission) => //provera dozvole za recenziju rada, dozvoljeno je samo ako je predaja rada najnovija i na pregledu, tj. status je pending
      identical(latest, submission) &&
      submission.status == ThesisSubmissionStatus.pending;
}
