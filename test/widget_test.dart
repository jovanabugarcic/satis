import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satis/app.dart';
import 'package:satis/models/student_work.dart';
import 'package:satis/models/thesis_submission.dart';
import 'package:satis/services/demo_auth_service.dart';
import 'package:satis/services/demo_workspace.dart';
import 'package:satis/services/thesis_document_picker.dart';

final _testPdf = base64Decode(
  'JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5k'
  'b2JqCjIgMCBvYmoKPDwgL1R5cGUgL1BhZ2VzIC9LaWRzIFszIDAgUl0gL0NvdW50IDEgPj4K'
  'ZW5kb2JqCjMgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3gg'
  'WzAgMCA1OTUgODQyXSAvUmVzb3VyY2VzIDw8IC9Gb250IDw8IC9GMSA1IDAgUiA+PiA+PiAv'
  'Q29udGVudHMgNCAwIFIgPj4KZW5kb2JqCjQgMCBvYmoKPDwgL0xlbmd0aCA1OSA+PgpzdHJl'
  'YW0KQlQgL0YxIDI0IFRmIDc0IDc0NCBUZCAoU2F0aXMgLSBUaGVzaXMgcmV2aWV3IHNhbXBs'
  'ZSkgVGogRVQKZW5kc3RyZWFtCmVuZG9iago1IDAgb2JqCjw8IC9UeXBlIC9Gb250IC9TdWJ0'
  'eXBlIC9UeXBlMSAvQmFzZUZvbnQgL0hlbHZldGljYSA+PgplbmRvYmoKeHJlZgowIDYKMDAw'
  'MDAwMDAwMCA2NTUzNSBmIAowMDAwMDAwMDA5IDAwMDAwIG4gCjAwMDAwMDAwNTggMDAwMDAg'
  'biAKMDAwMDAwMDExNSAwMDAwMCBuIAowMDAwMDAwMjQxIDAwMDAwIG4gCjAwMDAwMDAzNTAg'
  'MDAwMDAgbiAKdHJhaWxlcgo8PCAvU2l6ZSA2IC9Sb290IDEgMCBSID4+CnN0YXJ0eHJlZgo0'
  'MjAKJSVFT0YK',
);

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> signIn(
  WidgetTester tester,
  String email, {
  Finder? entryPoint,
}) async {
  await tapAndSettle(tester, entryPoint ?? find.text('Prijavi se'));
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), DemoAuthService.demoPassword);
  await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Prijavi se'));
}

Future<void> confirmSignOut(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('Odjavi se'));
  expect(find.text('Potvrdi odjavu'), findsOneWidget);
  expect(find.text('Želiš li da se odjaviš?'), findsOneWidget);
  await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Odjavi se'));
}

void main() {
  testWidgets(
    'demo shows only the example flow, verifies required work and resets',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const SatisApp());

      void expectNoStudentTabs() {
        expect(find.text('Obaveze'), findsNothing);
        expect(find.text('Obaveštenja'), findsNothing);
      }

      await tapAndSettle(tester, find.text('Isprobaj demo'));
      expect(find.text('Rezultati'), findsOneWidget);
      expect(find.text('Probno poglavlje bez naloga'), findsOneWidget);
      expect(find.text('Dogovor o kriterijumima'), findsOneWidget);
      expectNoStudentTabs();
      await tapAndSettle(tester, find.text('Potvrdi kriterijume'));

      final outcome = find.widgetWithText(
        FilledButton,
        'Prikaži ishod primera',
      );
      expect(find.text('Mentorski pregled'), findsOneWidget);
      expectNoStudentTabs();
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      await tapAndSettle(tester, find.text('Zadrži svoje'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNotNull);
      await tapAndSettle(tester, find.text('Poništi oznaku'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      await tapAndSettle(tester, outcome);

      expect(find.text('Poglavlje je zatvoreno'), findsOneWidget);
      expect(find.text('3/3 kriterijuma ispunjeno'), findsOneWidget);
      expect(find.text('Zadržana je prethodna formulacija.'), findsOneWidget);
      expectNoStudentTabs();
      await tapAndSettle(tester, find.text('Ponovi demo'));
      expect(find.text('Dogovor o kriterijumima'), findsOneWidget);
      await tapAndSettle(tester, find.text('Potvrdi kriterijume'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Zadrži svoje'))
            .selected,
        isFalse,
      );
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      await tapAndSettle(tester, outcome);
      expect(find.text('Poglavlje je zatvoreno'), findsOneWidget);
      expect(find.text('Zadržana je prethodna formulacija.'), findsNothing);

      await tapAndSettle(tester, find.byTooltip('Povratak na početni ekran'));
      expect(find.text('Isprobaj demo'), findsOneWidget);
      await tapAndSettle(tester, find.text('Isprobaj demo'));
      expect(find.text('Dogovor o kriterijumima'), findsOneWidget);
    },
  );

  testWidgets(
    'demo keeps progress when sign-in is canceled and closes after sign-in',
    (tester) async {
      await tester.pumpWidget(const SatisApp());
      await tapAndSettle(tester, find.text('Isprobaj demo'));
      await tapAndSettle(tester, find.text('Potvrdi kriterijume'));
      await tapAndSettle(tester, find.text('Primeni'));

      final signInButton = find.widgetWithText(TextButton, 'Prijavi se');
      await tapAndSettle(tester, signInButton);
      expect(find.text('Dobro došla nazad'), findsOneWidget);
      await tapAndSettle(tester, find.text('Nazad'));
      expect(find.text('Mentorski pregled'), findsOneWidget);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Primeni'))
            .selected,
        isTrue,
      );

      await signIn(
        tester,
        DemoAuthService.demoStudentEmail,
        entryPoint: signInButton,
      );
      expect(find.text('Jovana Petrović'), findsOneWidget);
      expect(find.text('Obaveze'), findsOneWidget);
      expect(find.text('Obaveštenja'), findsOneWidget);
      expect(find.text('Satis demo'), findsNothing);
    },
  );

  testWidgets('role-based sign-in opens each home and supports sign-out', (
    tester,
  ) async {
    await tester.pumpWidget(const SatisApp());

    await signIn(tester, DemoAuthService.demoStudentEmail);
    expect(find.text('Jovana Petrović'), findsOneWidget);
    expect(find.text('Pregled'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Odjavi se'));
    expect(find.text('Potvrdi odjavu'), findsOneWidget);
    await tapAndSettle(tester, find.text('Otkaži'));
    expect(find.text('Potvrdi odjavu'), findsNothing);
    expect(find.text('Jovana Petrović'), findsOneWidget);
    await confirmSignOut(tester);
    expect(find.text('Isprobaj demo'), findsOneWidget);

    await signIn(tester, DemoAuthService.demoMentorEmail);
    expect(find.text('Dodeljeni studenti'), findsOneWidget);
    expect(find.text('Jovana Petrović'), findsOneWidget);
    expect(find.text('Nikola Marković'), findsNothing);
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoAdministratorEmail);
    expect(find.text('Korisnici'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tvoj nalog'), 200);
    expect(find.text('Tvoj nalog'), findsOneWidget);
    await confirmSignOut(tester);
    expect(find.text('Isprobaj demo'), findsOneWidget);
  });

  testWidgets(
    'admin assigns a student and mentor feedback reaches the student',
    (tester) async {
      tester.view.physicalSize = const Size(460, 1060);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const SatisApp());

      await signIn(tester, 'student2@satis.test');
      await tapAndSettle(tester, find.text('Dodaj rad'));
      await tester.enterText(
        find.byType(TextFormField),
        'Pristupačnost u dizajnu',
      );
      await tapAndSettle(tester, find.text('Sačuvaj'));
      await tapAndSettle(tester, find.text('Obaveze').hitTestable());
      await tapAndSettle(tester, find.text('Nova obaveza'));
      await tester.enterText(find.byType(TextFormField), 'Pregled literature');
      await tapAndSettle(tester, find.text('Dodaj'));
      await tapAndSettle(tester, find.byType(Checkbox).hitTestable());
      await tapAndSettle(tester, find.text('Pregled').hitTestable());
      expect(find.text('1 od 1 obaveza završeno'), findsOneWidget);
      await confirmSignOut(tester);

      await signIn(tester, DemoAuthService.demoAdministratorEmail);
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byKey(const ValueKey('student2@satis.test')),
          matching: find.text('Dodeli mentora'),
        ),
      );
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Ana Jovanović'),
        ),
      );
      await confirmSignOut(tester);

      await signIn(tester, DemoAuthService.demoMentorEmail);
      await tapAndSettle(tester, find.text('Nikola Marković'));
      expect(find.text('Pristupačnost u dizajnu'), findsOneWidget);
      expect(find.text('Pregled literature'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField),
        'Dodaj izvore u pregled literature.',
      );
      await tapAndSettle(tester, find.text('Pošalji komentar'));
      expect(find.text('Dodaj izvore u pregled literature.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await confirmSignOut(tester);

      await signIn(tester, 'student2@satis.test');
      await tapAndSettle(tester, find.text('Obaveštenja').hitTestable());
      expect(find.text('Dodaj izvore u pregled literature.'), findsOneWidget);
    },
  );

  testWidgets('student submits a PDF and sees the mentor review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(460, 1060);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      SatisApp(
        thesisDocumentPicker: () async => PickedThesisDocument(
          fileName: 'Zavrsni-rad.pdf',
          pdfBytes: _testPdf,
        ),
      ),
    );

    await signIn(tester, DemoAuthService.demoStudentEmail);
    await tapAndSettle(tester, find.text('Predaj rad'));
    expect(find.text('Potvrdi predaju'), findsOneWidget);
    await tapAndSettle(tester, find.text('Otkaži'));
    expect(find.text('Verzija 1'), findsNothing);

    await tapAndSettle(tester, find.text('Predaj rad'));
    await tapAndSettle(tester, find.text('Predaj'));
    expect(find.text('Zavrsni-rad.pdf'), findsOneWidget);
    expect(find.text('Na pregledu'), findsOneWidget);
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoMentorEmail);
    await tapAndSettle(tester, find.text('Jovana Petrović'));
    expect(find.text('Zavrsni-rad.pdf'), findsOneWidget);
    expect(find.text('Otvori PDF'), findsOneWidget);
    await tapAndSettle(tester, find.text('Pregledaj verziju'));
    expect(find.text('Pregled verzije 1'), findsOneWidget);
    await tapAndSettle(tester, find.text('Samo komentar'));
    await tapAndSettle(tester, find.text('Zatraži izmene').last);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Dopuni zaključak.',
    );
    await tapAndSettle(tester, find.text('Sačuvaj pregled'));
    expect(find.text('Potrebne izmene'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoStudentEmail);
    expect(find.text('Potrebne izmene'), findsOneWidget);
    await tester.ensureVisible(find.text('Dopuni zaključak.'));
    await tester.pumpAndSettle();
    expect(find.text('Dopuni zaključak.').hitTestable(), findsOneWidget);
    expect(find.text('Predaj novu verziju'), findsOneWidget);
  });

  test('thesis review requires assignment and stays with its version', () {
    final auth = DemoAuthService();
    final workspace = DemoWorkspace(auth);
    addTearDown(workspace.dispose);
    DemoUser login(String email) =>
        auth.signIn(email: email, password: DemoAuthService.demoPassword).user!;

    final student = login(DemoAuthService.demoStudentEmail);
    final otherStudent = login('student2@satis.test');
    final mentor = login(DemoAuthService.demoMentorEmail);
    final administrator = login(DemoAuthService.demoAdministratorEmail);
    bool submit(DemoUser student, String fileName) =>
        workspace.submitThesis(student, fileName: fileName, pdfBytes: _testPdf);

    expect(submit(mentor, 'rad.pdf'), isFalse);
    expect(
      workspace.submitThesis(
        student,
        fileName: 'neispravan.pdf',
        pdfBytes: Uint8List.fromList([1, 2, 3]),
      ),
      isFalse,
    );
    expect(submit(student, 'v1.pdf'), isTrue);
    expect(submit(otherStudent, 'nedodeljen.pdf'), isTrue);
    expect(workspace.assignedWork(mentor, otherStudent), isNull);
    expect(
      workspace.reviewThesis(
        mentor,
        otherStudent,
        version: 1,
        text: 'Nedostupno',
      ),
      isFalse,
    );
    expect(
      workspace.reviewThesis(
        administrator,
        student,
        version: 1,
        text: 'Nedostupno',
      ),
      isFalse,
    );

    final work = workspace.assignedWork(mentor, student)!;
    expect(work.submissions.single.pdfBytes, orderedEquals(_testPdf));
    expect(
      workspace.reviewThesis(
        mentor,
        student,
        version: 1,
        text: 'Dopuni zaključak.',
        status: ThesisSubmissionStatus.changesRequested,
      ),
      isTrue,
    );
    expect(submit(student, 'v2.pdf'), isTrue);
    expect(work.submissions.map((submission) => submission.version), [2, 1]);
    expect(work.submissions.first.status, ThesisSubmissionStatus.pending);
    expect(
      workspace.reviewThesis(
        mentor,
        student,
        version: 2,
        text: 'Izmene su prihvaćene.',
        status: ThesisSubmissionStatus.approved,
      ),
      isTrue,
    );
    expect(work.submissions.first.status, ThesisSubmissionStatus.approved);
    expect(
      work.submissions.last.status,
      ThesisSubmissionStatus.changesRequested,
    );
    expect(work.comments.map((comment) => comment.submissionVersion), [2, 1]);
  });

  test('chapter agreement, review decisions and the three-version limit', () {
    final auth = DemoAuthService();
    final workspace = DemoWorkspace(auth);
    addTearDown(workspace.dispose);
    DemoUser login(String email) =>
        auth.signIn(email: email, password: DemoAuthService.demoPassword).user!;

    final student = login(DemoAuthService.demoStudentEmail);
    final mentor = login(DemoAuthService.demoMentorEmail);
    final otherStudent = login('student2@satis.test');
    final work = workspace.studentWork(student)!;
    expect(workspace.addChapter(student, 'Metod'), isTrue);
    expect(workspace.addChapter(student, '  metod '), isFalse);
    final chapter = work.chapters.last;
    final secondChapter = work.chapters.first;
    const criteria = [
      'Obrazložen uzorak',
      'Opisan postupak',
      'Navedeni izvori',
    ];
    const allMet = {
      'Obrazložen uzorak': true,
      'Opisan postupak': true,
      'Navedeni izvori': true,
    };
    const needsChanges = {
      'Obrazložen uzorak': true,
      'Opisan postupak': false,
      'Navedeni izvori': true,
    };
    const notes = {'Opisan postupak': 'Dopuni opis postupka.'};

    bool submit(int chapterId) => workspace.submitThesis(
      student,
      chapterId: chapterId,
      fileName: 'nacrt.pdf',
      pdfBytes: _testPdf,
    );
    bool review(
      int chapterId,
      int version,
      ThesisSubmissionStatus status,
      Map<String, bool> results, [
      Map<String, String> correctionNotes = const {},
    ]) => workspace.reviewThesis(
      mentor,
      student,
      chapterId: chapterId,
      version: version,
      text: '',
      status: status,
      criterionResults: results,
      correctionNotes: correctionNotes,
    );

    expect(submit(chapter.id), isFalse);
    expect(
      workspace.proposeCriteria(otherStudent, student, chapter.id, criteria),
      isFalse,
    );
    expect(
      workspace.proposeCriteria(student, student, chapter.id, [
        'A',
        'B',
        ' a ',
      ]),
      isFalse,
    );
    expect(
      workspace.proposeCriteria(student, student, chapter.id, criteria),
      isTrue,
    );
    expect(
      workspace.confirmCriteria(student, student, chapter.id, criteria),
      isFalse,
    );
    expect(
      workspace.confirmCriteria(mentor, student, chapter.id, ['A', 'B', 'C']),
      isFalse,
    );
    expect(submit(chapter.id), isFalse);
    expect(
      workspace.confirmCriteria(mentor, student, chapter.id, criteria),
      isTrue,
    );

    expect(submit(chapter.id), isTrue);
    expect(submit(chapter.id), isFalse);
    expect(
      workspace.proposeCriteria(mentor, student, chapter.id, criteria),
      isFalse,
    );
    expect(
      review(
        chapter.id,
        1,
        ThesisSubmissionStatus.approved,
        needsChanges,
        notes,
      ),
      isFalse,
    );
    expect(
      review(
        chapter.id,
        1,
        ThesisSubmissionStatus.changesRequested,
        needsChanges,
      ),
      isFalse,
    );
    expect(
      review(
        chapter.id,
        1,
        ThesisSubmissionStatus.changesRequested,
        needsChanges,
        notes,
      ),
      isTrue,
    );
    expect(chapter.fulfilledCriteria, 2);

    expect(submit(chapter.id), isTrue);
    expect(chapter.fulfilledCriteria, 2);
    expect(
      review(chapter.id, 1, ThesisSubmissionStatus.approved, allMet),
      isFalse,
    );
    expect(
      review(
        chapter.id,
        2,
        ThesisSubmissionStatus.changesRequested,
        needsChanges,
        notes,
      ),
      isTrue,
    );
    expect(submit(chapter.id), isTrue);
    expect(submit(chapter.id), isFalse);
    expect(
      workspace.reviewThesis(
        mentor,
        student,
        chapterId: chapter.id,
        version: 3,
        text: 'Predlog',
      ),
      isFalse,
    );
    expect(
      review(
        chapter.id,
        3,
        ThesisSubmissionStatus.changesRequested,
        needsChanges,
        notes,
      ),
      isTrue,
    );
    expect(chapter.isExhausted, isTrue);
    expect(chapter.isClosed, isFalse);
    expect(chapter.submissions.map((submission) => submission.version), [
      3,
      2,
      1,
    ]);
    expect(chapter.submissions.last.correctionNotes, notes);
    expect(submit(chapter.id), isFalse);

    expect(
      workspace.confirmCriteria(
        mentor,
        student,
        secondChapter.id,
        secondChapter.criteria,
      ),
      isTrue,
    );
    expect(submit(secondChapter.id), isTrue);
    final secondResults = {
      for (final title in secondChapter.criteria) title: true,
    };
    expect(
      review(
        secondChapter.id,
        1,
        ThesisSubmissionStatus.approved,
        secondResults,
      ),
      isTrue,
    );
    expect(secondChapter.isClosed, isTrue);
    expect(submit(secondChapter.id), isFalse);
    expect(work.commentsFor(secondChapter.id, 1).single.text, 'Odobreno');
    expect(work.commentsFor(chapter.id, 1).single.text, 'Potrebne izmene');
  });

  testWidgets(
    'student actions follow a revision through mentor approval and archive',
    (tester) async {
      tester.view.physicalSize = const Size(460, 1060);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        SatisApp(
          thesisDocumentPicker: () async => PickedThesisDocument(
            fileName: 'rezultati.pdf',
            pdfBytes: _testPdf,
          ),
        ),
      );

      Future<void> leaveDetail() async {
        await tester.pageBack();
        await tester.pumpAndSettle();
        await confirmSignOut(tester);
      }

      Future<void> openMentorChapter() async {
        await signIn(tester, DemoAuthService.demoMentorEmail);
        await tapAndSettle(tester, find.text('Jovana Petrović'));
        await tapAndSettle(tester, find.text('Rezultati'));
      }

      Future<void> evaluate({required bool allMet}) async {
        final statuses = find.byType(DropdownButtonFormField<bool>);
        for (var index = 0; index < 3; index++) {
          await tapAndSettle(tester, statuses.at(index));
          final label = index == 0 && !allMet ? 'Potrebna izmena' : 'Ispunjen';
          await tapAndSettle(tester, find.text(label).hitTestable().last);
        }
      }

      Future<void> enterNote(String label, String text) async {
        final field = find.widgetWithText(TextFormField, label).last;
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
      }

      await signIn(tester, DemoAuthService.demoStudentEmail);
      expect(find.text('Mentor · Ana Jovanović'), findsOneWidget);
      await tapAndSettle(tester, find.textContaining('Otvori poglavlje'));
      expect(
        find.text('Potvrdite kriterijume pre prve predaje.'),
        findsOneWidget,
      );
      expect(find.text('Predaj poglavlje'), findsNothing);
      await leaveDetail();

      await openMentorChapter();
      await tapAndSettle(tester, find.text('Potvrdi kriterijume'));
      expect(find.text('Dogovor potvrđen'), findsOneWidget);
      await leaveDetail();

      await signIn(tester, DemoAuthService.demoStudentEmail);
      await tapAndSettle(tester, find.text('Rezultati'));
      await tapAndSettle(tester, find.text('Predaj poglavlje'));
      await tapAndSettle(tester, find.text('Predaj'));
      expect(find.text('rezultati.pdf'), findsOneWidget);
      expect(find.text('Krug revizije 1/3'), findsOneWidget);
      expect(
        find.text('Sačekaj mentorski pregled pre sledeće predaje.'),
        findsOneWidget,
      );
      await leaveDetail();

      await openMentorChapter();
      await tapAndSettle(tester, find.text('Pregledaj verziju'));
      await tapAndSettle(tester, find.text('Sačuvaj pregled'));
      expect(find.text('Izaberi status.'), findsNWidgets(3));
      await evaluate(allMet: false);
      await enterNote('Obavezna izmena', 'Dopuni opis statističkog testa.');
      await tapAndSettle(tester, find.text('Dodaj predlog'));
      await enterNote('Predlog', 'Dodaj interkvartilni raspon.');
      await tapAndSettle(tester, find.text('Dodaj predlog'));
      await enterNote('Predlog', 'Preformuliši uvod rezultata.');
      await tapAndSettle(tester, find.text('Dodaj napomenu o stilu'));
      await enterNote('Stil', 'Po želji skrati poslednju rečenicu.');
      await tapAndSettle(tester, find.text('Sačuvaj pregled'));
      await leaveDetail();

      await signIn(tester, DemoAuthService.demoStudentEmail);
      expect(find.textContaining('obavezne izmene: 1'), findsOneWidget);
      await tapAndSettle(tester, find.textContaining('Otvori poglavlje'));
      expect(find.text('Preostale obavezne izmene · 1'), findsOneWidget);
      expect(find.text('Predlog 2'), findsOneWidget);
      expect(find.text('Stil 1'), findsOneWidget);
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      expect(
        find.text('Sve obavezne izmene su označene kao urađene.'),
        findsOneWidget,
      );
      expect(find.text('2/3 kriterijuma ispunjeno'), findsOneWidget);
      await tapAndSettle(tester, find.text('Primeni').first);
      await tapAndSettle(tester, find.text('Zadrži svoje').last);
      await tapAndSettle(tester, find.text('Predaj novu verziju'));
      await tapAndSettle(tester, find.text('Predaj'));
      expect(find.text('Krug revizije 2/3'), findsOneWidget);
      await leaveDetail();

      await openMentorChapter();
      await tapAndSettle(tester, find.text('Pregledaj verziju'));
      await tapAndSettle(
        tester,
        find.text('Izmene i odgovori iz prethodne verzije'),
      );
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Student je označio kao urađeno'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Predlog je primenjen'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Zadržana je prethodna formulacija'),
        ),
        findsOneWidget,
      );
      await evaluate(allMet: true);
      await tapAndSettle(tester, find.text('Sačuvaj pregled'));
      await leaveDetail();

      await signIn(tester, DemoAuthService.demoStudentEmail);
      expect(find.text('Zatvorena poglavlja'), findsOneWidget);
      await tapAndSettle(tester, find.text('Rezultati'));
      expect(find.text('3/3 kriterijuma ispunjeno'), findsOneWidget);
      expect(find.text('Zatvoreno u krugu 2 od 3.'), findsOneWidget);
      expect(
        find.text('Zadržane formulacije po tvom izboru · 1'),
        findsOneWidget,
      );
      expect(find.text('Predaj novu verziju'), findsNothing);
      await tapAndSettle(tester, find.text('Arhiva verzija'));
      expect(find.text('Otvori PDF'), findsNWidgets(2));
      expect(find.text('Poništi oznaku'), findsNothing);
      expect(find.text('Primeni'), findsNothing);
      await tapAndSettle(tester, find.text('Sledeće poglavlje · Diskusija'));
      expect(find.text('Diskusija'), findsOneWidget);
      expect(find.text('Predloži kriterijume'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Zatvorena poglavlja'), findsOneWidget);
    },
  );

  test('registration creates a student with isolated work', () {
    final auth = DemoAuthService();
    final workspace = DemoWorkspace(auth);
    addTearDown(workspace.dispose);

    expect(
      auth
          .register(
            name: 'Novi Student',
            email: ' New@Satis.test ',
            password: 'Student123!',
          )
          .success,
      isTrue,
    );
    final student = auth
        .signIn(email: 'new@satis.test', password: 'Student123!')
        .user!;
    final demo = auth
        .signIn(
          email: DemoAuthService.demoStudentEmail,
          password: DemoAuthService.demoPassword,
        )
        .user!;
    expect(student.role, UserRole.student);
    expect(auth.usersFor(student), isEmpty);
    expect(workspace.studentWork(student)!.obligations, isEmpty);
    expect(workspace.studentWork(demo)!.obligations, isNotEmpty);
  });

  test('mentor reviews assigned work and admin controls membership', () {
    final auth = DemoAuthService();
    final workspace = DemoWorkspace(auth);
    addTearDown(workspace.dispose);
    DemoUser login(String email) =>
        auth.signIn(email: email, password: DemoAuthService.demoPassword).user!;

    final admin = login(DemoAuthService.demoAdministratorEmail);
    final mentor = login(DemoAuthService.demoMentorEmail);
    final student = login(DemoAuthService.demoStudentEmail);
    final other = login('student2@satis.test');

    final work = workspace.studentWork(student)!;
    work.addObligation(
      Obligation(
        title: 'Nova verzija rada',
        category: 'Pisanje',
        dueDate: DateTime(2027),
      ),
    );
    expect(
      workspace.assignedWork(mentor, student)!.obligations.first.title,
      'Nova verzija rada',
    );
    expect(
      workspace.addMentorComment(mentor, student, ' Dopuni uvod. '),
      isTrue,
    );
    expect(work.comments.single.text, 'Dopuni uvod.');
    expect(
      workspace.addMentorComment(mentor, other, 'Nedostupan rad'),
      isFalse,
    );
    expect(
      workspace.addMentorComment(student, student, 'Nevažeći autor'),
      isFalse,
    );

    expect(auth.assignMentor(student, other, mentor), isFalse);
    expect(auth.assignMentor(admin, other, mentor), isTrue);
    expect(auth.assignedStudents(mentor), contains(other));
    expect(
      auth.updateUser(admin, admin, role: UserRole.student, isActive: false),
      isFalse,
    );
    expect(
      auth.updateUser(admin, mentor, role: UserRole.mentor, isActive: false),
      isTrue,
    );
    expect(workspace.assignedWork(mentor, student), isNull);
    expect(
      auth
          .signIn(email: mentor.email, password: DemoAuthService.demoPassword)
          .success,
      isFalse,
    );
    expect(
      auth.updateUser(admin, other, role: UserRole.mentor, isActive: true),
      isTrue,
    );
    expect(login(other.email).role, UserRole.mentor);
    expect(workspace.studentWork(other), isNull);
  });
}
