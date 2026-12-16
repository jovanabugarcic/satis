import 'dart:typed_data';

class PdfCommentAnchor { //tacno mesto u pdf fajlu gde je komentar vezan, page je broj strane, x i y su koordinate u opsegu [0, 1]
  const PdfCommentAnchor({
    required this.page,
    required this.x,
    required this.y,
  });

  final int page; //final sprecava promenu vrednosti nakon inicijalizacije, page je broj strane u pdf fajlu, x i y su koordinate u opsegu [0, 1] gde je (0, 0) gornji levi ugao, a (1, 1) donji desni ugao
  final double x;
  final double y;

  bool get isValid => page >= 1 && x >= 0 && x <= 1 && y >= 0 && y <= 1;//getter koji proverava da li su koordinate validne, page mora biti >= 1, x i y moraju biti u opsegu [0, 1]
}

enum ThesisSubmissionStatus { //moguci statusi rada
  pending('Na pregledu'),
  changesRequested('Potrebne izmene'),
  approved('Odobreno'),
  revisionLimitReached('Treća verzija nije odobrena');

  const ThesisSubmissionStatus(this.label); //svaki enum ima labelu koja se koristi za prikaz korisniku

  final String label; //cuva prikaznu vrednost statusa, npr. "Na pregledu" za pending
}

enum ThesisFeedbackCategory { //moguce kategorije komentara mentora
  required('Mora'),
  suggestion('Predlog'),
  style('Stil');

  const ThesisFeedbackCategory(this.label);

  final String label;
}

enum SuggestionResponse { //studentovi moguci odgovori na predloge
  applied('Predlog je primenjen'),
  kept('Zadržana je prethodna formulacija');

  const SuggestionResponse(this.label);

  final String label;
}

typedef OptionalThesisFeedback = ({ //povratna vrednost mentorskog komentara koji nije obavezan, sadrži kategoriju i tekst komentara
  ThesisFeedbackCategory category,
  String text,
});

class ThesisSubmission { //glavna klasa koja predstavlja rad koji student predaje, sadrži verziju, ime fajla, datum predaje, pdf bajtove, status, rezultate kriterijuma i napomene za ispravke
  ThesisSubmission({
    required this.version, //broj verzije rada, pocinje od 1 i povecava se sa svakom novom predajom
    required this.fileName,
    required this.submittedAt, //vreme predaje rada, koristi se za sortiranje i prikazivanje rada u istoriji predaja
    required Uint8List pdfBytes,
  }) : pdfBytes = Uint8List.fromList(pdfBytes).asUnmodifiableView(), //kreira nepromenljivu kopiju bajtova pdf fajla, kako bi se sprecile izmene nakon kreiranja objekta
       status = ThesisSubmissionStatus.pending,
       criterionResults = const {}, //lista rezultata kriterijuma za ocenjivanje rada, inicijalno prazna mapa
       correctionNotes = const {}; //lista napomena za ispravke koje mentor daje studentu, inicijalno prazna mapa

  ThesisSubmission._reviewed( //konstruktor koji se koristi kada mentor pregleda rad i doda svoj komentar, status, rezultate kriterijuma i napomene za ispravke
    ThesisSubmission submission, //originalni rad koji se pregleda
    this.status, //novi status rada nakon pregleda, npr. changesRequested ili approved
    Map<String, bool> results, //rezultati kriterijuma koje mentor ocenjuje, npr. {"Kriterijum 1": true, "Kriterijum 2": false}
    Map<String, String> notes, //napomene za ispravke koje mentor daje studentu, npr. {"Kriterijum 1": "Popraviti uvod", "Kriterijum 2": "Dodati referencu"}
  ) : version = submission.version,
      fileName = submission.fileName,
      submittedAt = submission.submittedAt,
      pdfBytes = submission.pdfBytes,
      criterionResults = Map.unmodifiable(results), //rezultati kriterijuma se cuvaju kao nepromenljiva mapa, kako bi se sprecile izmene nakon kreiranja objekta
      correctionNotes = Map.unmodifiable(notes);

  static const maxPdfBytes = 25 * 1024 * 1024; //maksimalna velicina pdf fajla koji student moze da predaje, 25 MB

  final int version;
  final String fileName;
  final DateTime submittedAt;
  final Uint8List pdfBytes;
  final ThesisSubmissionStatus status;

  final Map<String, bool> criterionResults; //povezuje naziv kriterijuma sa njegovim rezultatom (true = zadovoljen, false = nije zadovoljen)
  final Map<String, String> correctionNotes; //povezuje naziv kriterijuma sa napomenom mentora za ispravku, npr. {"Kriterijum 1": "Popraviti uvod", "Kriterijum 2": "Dodati referencu"}

  ThesisSubmission reviewed( //kreira novu instancu ThesisSubmission sa novim statusom, rezultatima kriterijuma i napomenama za ispravke, koristi se kada mentor pregleda rad
    ThesisSubmissionStatus status,
    Map<String, bool> criterionResults,
    Map<String, String> correctionNotes,
  ) => ThesisSubmission._reviewed(
    this, 
    status,
    criterionResults,
    correctionNotes,
  );

  static bool hasPdfHeader(Uint8List bytes) { //proverava da li bajtovi pocinju sa "%PDF-", sto je standardni header za pdf fajlove
    const header = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    if (bytes.length < header.length) return false; //ako je fajl manji od headera, nije validan pdf
    for (var index = 0; index < header.length; index++) { //poredi svaki bajt sa headerom, ako se razlikuju, vraca false
      if (bytes[index] != header[index]) return false;
    }
    return true;
  }
}
