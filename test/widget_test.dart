import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satis/app.dart';
import 'package:satis/models/student_work.dart';
import 'package:satis/models/thesis_submission.dart';
import 'package:satis/screens/shared/thesis_document_screen.dart';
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

Uint8List _revisedPdf(int version) => Uint8List.fromList(
  ascii.encode(
    ascii
        .decode(_testPdf)
        .replaceFirst('review sample', 'review draft$version'),
  ),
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
      expect(find.text('Kriterijumi za završetak'), findsOneWidget);
      expectNoStudentTabs();
      await tapAndSettle(tester, find.text('Pogledaj mentorski pregled'));

      final outcome = find.widgetWithText(
        FilledButton,
        'Prikaži ishod primera',
      );
      expect(find.text('Mentorski pregled'), findsOneWidget);
      expectNoStudentTabs();
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      await tapAndSettle(tester, find.text('Zadrži svoje'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      expect(find.text('Označi kao urađeno'), findsNothing);
      final sendTrialPdf = find.text('Pošalji probni PDF verzije 2');
      await tapAndSettle(tester, sendTrialPdf);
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
      expect(find.text('Kriterijumi za završetak'), findsOneWidget);
      await tapAndSettle(tester, find.text('Pogledaj mentorski pregled'));
      expect(tester.widget<FilledButton>(outcome).onPressed, isNull);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Zadrži svoje'))
            .selected,
        isFalse,
      );
      expect(find.text('Označi kao urađeno'), findsNothing);
      await tapAndSettle(tester, sendTrialPdf);
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      await tapAndSettle(tester, outcome);
      expect(find.text('Poglavlje je zatvoreno'), findsOneWidget);
      expect(find.text('Zadržana je prethodna formulacija.'), findsNothing);

      await tapAndSettle(tester, find.byTooltip('Povratak na početni ekran'));
      expect(find.text('Isprobaj demo'), findsOneWidget);
      await tapAndSettle(tester, find.text('Isprobaj demo'));
      expect(find.text('Kriterijumi za završetak'), findsOneWidget);
    },
  );

  testWidgets(
    'demo keeps progress when sign-in is canceled and closes after sign-in',
    (tester) async {
      await tester.pumpWidget(const SatisApp());
      await tapAndSettle(tester, find.text('Isprobaj demo'));
      await tapAndSettle(tester, find.text('Pogledaj mentorski pregled'));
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
      expect(find.byTooltip('Obaveštenja'), findsOneWidget);
      expect(find.text('Obaveštenja'), findsNothing);
      expect(find.text('Rad'), findsOneWidget);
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
      expect(find.text('1 od 1 obaveza završeno'), findsOneWidget);
      await tapAndSettle(tester, find.text('Pregled').hitTestable());
      expect(find.text('1 od 1 obaveza završeno'), findsNothing);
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
      await tapAndSettle(tester, find.byTooltip('Obaveštenja'));
      expect(find.text('Dodaj izvore u pregled literature.'), findsOneWidget);
      expect(find.text('Pregled'), findsNothing);
    },
  );

  testWidgets('the whole PDF uses the same review flow and one upload action', (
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

    final sendPdf = find.text('Pošalji PDF mentoru');
    await signIn(tester, DemoAuthService.demoStudentEmail);
    expect(sendPdf, findsNothing);
    await tapAndSettle(tester, find.text('Rad'));
    expect(find.text('Predaja celog rada'), findsNothing);
    expect(sendPdf, findsNothing);
    await tapAndSettle(tester, find.text('Dodaj poglavlje'));
    await tester.enterText(find.byType(TextFormField), 'Ceo rad');
    await tapAndSettle(tester, find.text('Dodaj'));

    await tapAndSettle(tester, find.text('Ceo rad'));
    expect(sendPdf, findsNothing);
    expect(find.text('Mentor još nije postavio kriterijume.'), findsOneWidget);
    expect(find.text('Postavi kriterijume'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoMentorEmail);
    await tapAndSettle(tester, find.text('Jovana Petrović'));
    expect(find.text('Dogovor čeka potvrdu'), findsNothing);
    await tapAndSettle(tester, find.text('Ceo rad'));
    await tapAndSettle(tester, find.text('Postavi kriterijume'));
    const titles = ['Obrazložen cilj', 'Naveden metod', 'Usklađeni zaključci'];
    final fields = find.byType(TextFormField);
    for (final (index, title) in titles.indexed) {
      await tester.enterText(fields.at(index), title);
    }
    await tapAndSettle(tester, find.text('Sačuvaj kriterijume'));
    expect(find.text('Dogovor čeka potvrdu'), findsNothing);
    expect(find.text('Kriterijumi su dostupni studentu.'), findsOneWidget);
    expect(find.text('Potvrdi kriterijume'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoStudentEmail);
    await tapAndSettle(tester, find.text('Obaveze'));
    for (final title in titles) {
      final task = find.widgetWithText(ListTile, title);
      expect(task, findsOneWidget);
      expect(
        find.descendant(of: task, matching: find.text('Za pripremu')),
        findsOneWidget,
      );
    }
    await tapAndSettle(tester, find.text(titles.first));
    expect(find.text('Ceo rad'), findsOneWidget);
    expect(find.text('Potvrdi kriterijume'), findsNothing);
    expect(sendPdf, findsOneWidget);
    await tapAndSettle(tester, sendPdf);
    await tapAndSettle(tester, find.text('Otkaži'));
    expect(find.text('Na pregledu'), findsNothing);
    await tapAndSettle(tester, sendPdf);
    await tapAndSettle(tester, find.text('Pošalji'));
    expect(find.text('Zavrsni-rad.pdf'), findsOneWidget);
    expect(sendPdf, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Čeka pregled mentora'), findsNWidgets(3));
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
    bool submit(DemoUser student, String fileName, {Uint8List? pdfBytes}) =>
        workspace.submitThesis(
          student,
          fileName: fileName,
          pdfBytes: pdfBytes ?? _testPdf,
        );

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
    expect(submit(student, 'preimenovan.pdf'), isFalse);
    expect(work.submissions, hasLength(1));
    expect(submit(student, 'v2.pdf', pdfBytes: _revisedPdf(2)), isTrue);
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
    expect(
      workspace.addPdfComment(
        mentor,
        student,
        chapterId: 0,
        version: 1,
        anchor: const PdfCommentAnchor(page: 1, x: 0.5, y: 0.5),
        text: 'Komentar uz arhiviranu verziju.',
      ),
      isFalse,
    );
  });

  test('chapter criteria, revision reports and the three-version limit', () {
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

    CriterionTask correctionTask() => chapter.criterionTasks.singleWhere(
      (task) => task.criterion == 'Opisan postupak',
    );
    bool mark(
      int version, {
      String criterion = 'Opisan postupak',
      bool done = true,
    }) => workspace.markCorrection(
      student,
      chapterId: chapter.id,
      version: version,
      criterion: criterion,
      done: done,
    );
    bool submit(
      int chapterId, {
      String fileName = 'nacrt.pdf',
      Uint8List? pdfBytes,
    }) => workspace.submitThesis(
      student,
      chapterId: chapterId,
      fileName: fileName,
      pdfBytes: pdfBytes ?? _testPdf,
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
      workspace.setCriteria(otherStudent, student, chapter.id, criteria),
      isFalse,
    );
    expect(
      workspace.setCriteria(mentor, student, chapter.id, ['A', 'B', ' a ']),
      isFalse,
    );
    expect(
      workspace.setCriteria(student, student, chapter.id, criteria),
      isFalse,
    );
    expect(
      work.setCriteria(chapter.id, ThesisParticipant.student, criteria),
      isFalse,
    );
    expect(
      workspace.setCriteria(mentor, student, chapter.id, criteria),
      isTrue,
    );
    expect(chapter.submissionBlock, isNull);
    expect(chapter.criterionTasks.map((task) => task.criterion), criteria);
    expect(
      chapter.criterionTasks.map((task) => task.status),
      everyElement(CriterionTaskStatus.prepare),
    );
    const revised = [
      'Obrazložen uzorak',
      'Detaljno opisan postupak',
      'Navedeni izvori',
    ];
    expect(workspace.setCriteria(mentor, student, chapter.id, revised), isTrue);
    expect(chapter.criterionTasks.map((task) => task.criterion), revised);
    expect(chapter.submissionBlock, isNull);
    expect(
      workspace.setCriteria(mentor, student, chapter.id, criteria),
      isTrue,
    );

    expect(submit(chapter.id), isTrue);
    expect(submit(chapter.id), isFalse);
    expect(
      workspace.setCriteria(mentor, student, chapter.id, criteria),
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
    final task = correctionTask();
    expect(chapter.criterionTasks, hasLength(3));
    expect(task.note, notes[task.criterion]);
    expect(task.status, CriterionTaskStatus.changesRequested);
    expect(task.canMark, isFalse);
    expect(mark(1), isFalse);
    expect(submit(secondChapter.id), isTrue);
    expect(submit(chapter.id, fileName: 'preimenovan.pdf'), isFalse);
    expect(chapter.versionCount, 1);
    expect(mark(1), isFalse);

    expect(submit(chapter.id, pdfBytes: _revisedPdf(2)), isTrue);
    expect(chapter.latest?.fileName, 'nacrt.pdf');
    expect(
      chapter.criterionTasks.map((item) => item.status),
      everyElement(CriterionTaskStatus.awaitingReview),
    );
    expect(correctionTask().note, task.note);
    expect(correctionTask().version, 1);
    expect(correctionTask().canMark, isTrue);
    expect(mark(2), isFalse);
    expect(mark(1, criterion: criteria.first), isFalse);
    expect(mark(1), isTrue);
    expect(correctionTask().status, CriterionTaskStatus.reported);
    expect(chapter.isCorrectionDone(1, task.criterion), isTrue);
    expect(mark(1, done: false), isTrue);
    expect(correctionTask().status, CriterionTaskStatus.awaitingReview);
    expect(mark(1), isTrue);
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
    expect(mark(1, done: false), isFalse);
    expect(mark(2), isFalse);
    expect(correctionTask().canMark, isFalse);
    expect(submit(chapter.id, pdfBytes: _revisedPdf(2)), isFalse);
    expect(
      chapter.submissionBlockFor(_testPdf),
      'Ovaj PDF je isti kao verzija 1. Pošalji izmenjenu verziju.',
    );
    expect(submit(chapter.id, fileName: 'ponovo-verzija-1.pdf'), isFalse);
    expect(chapter.versionCount, 2);
    expect(correctionTask().canMark, isFalse);
    expect(mark(2), isFalse);
    expect(submit(chapter.id, pdfBytes: _revisedPdf(3)), isTrue);
    expect(submit(chapter.id), isFalse);
    expect(mark(1, done: false), isFalse);
    expect(correctionTask().version, 2);
    expect(correctionTask().status, CriterionTaskStatus.awaitingReview);
    expect(mark(2), isTrue);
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
    expect(mark(2, done: false), isFalse);
    expect(mark(3), isFalse);
    expect(chapter.submissions.map((submission) => submission.version), [
      3,
      2,
      1,
    ]);
    expect(chapter.submissions.last.correctionNotes, notes);
    expect(submit(chapter.id), isFalse);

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
      var pickedDocument = PickedThesisDocument(
        fileName: 'rezultati.pdf',
        pdfBytes: _testPdf,
      );
      await tester.pumpWidget(
        SatisApp(thesisDocumentPicker: () async => pickedDocument),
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

      const criteria = [
        'Svaka hipoteza ima odgovarajući statistički test.',
        'Vrednosti u tekstu odgovaraju vrednostima u tabelama.',
        'Za ključna poređenja navedena je veličina efekta.',
      ];
      Finder choice(String criterion, String label) => find.descendant(
        of: find.byKey(ValueKey(criterion)),
        matching: find.widgetWithText(ChoiceChip, label),
      );
      Future<void> evaluate({required bool allMet}) async {
        for (final (index, criterion) in criteria.indexed) {
          final label = index == 0 && !allMet ? 'Potrebna izmena' : 'Ispunjen';
          await tapAndSettle(tester, choice(criterion, label));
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
      expect(find.text('Potvrdi kriterijume'), findsNothing);
      expect(find.text('Postavi kriterijume'), findsNothing);
      expect(find.text('Pošalji PDF mentoru'), findsOneWidget);
      await tapAndSettle(tester, find.text('Pošalji PDF mentoru'));
      await tapAndSettle(tester, find.text('Pošalji'));
      expect(find.text('rezultati.pdf'), findsOneWidget);
      expect(find.text('Verzija 1 od 3'), findsOneWidget);
      expect(
        find.text('Sačekaj mentorski pregled pre sledeće predaje.'),
        findsOneWidget,
      );
      await leaveDetail();

      await openMentorChapter();
      await tapAndSettle(tester, find.text('Pregledaj verziju'));
      final pdf = find.byType(ThesisPdfPreview);
      final criteriaHeading = find.text('Kriterijumi za odobrenje');
      expect(find.text('Pregled verzije 1'), findsOneWidget);
      expect(find.text('rezultati.pdf'), findsOneWidget);
      expect(
        tester.getTopLeft(pdf).dy,
        lessThan(tester.getTopLeft(criteriaHeading).dy),
      );
      await tapAndSettle(tester, find.text('Odobri verziju'));
      expect(find.text('Izaberi status.'), findsNWidgets(3));
      await evaluate(allMet: false);
      await tapAndSettle(tester, find.text('Zatraži izmene'));
      expect(find.text('Opiši potrebnu izmenu.'), findsOneWidget);
      await enterNote('Obavezna izmena', 'Dopuni opis statističkog testa.');
      await tapAndSettle(tester, find.text('Odobri verziju'));
      expect(
        find.text(
          'Za odobrenje je potrebno da svi kriterijumi budu ispunjeni.',
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Opcione napomene'));
      await tapAndSettle(tester, find.text('Dodaj predlog'));
      await enterNote('Predlog', 'Dodaj interkvartilni raspon.');
      await tapAndSettle(tester, find.text('Dodaj predlog'));
      await enterNote('Predlog', 'Preformuliši uvod rezultata.');
      await tapAndSettle(tester, find.text('Dodaj napomenu o stilu'));
      await enterNote('Stil', 'Po želji skrati poslednju rečenicu.');
      await tapAndSettle(tester, find.text('Zatraži izmene'));
      await leaveDetail();

      await signIn(tester, DemoAuthService.demoStudentEmail);
      expect(find.textContaining('obavezne izmene: 1'), findsOneWidget);
      await tapAndSettle(tester, find.text('Obaveze'));
      expect(find.text('Rezultati · Verzija 1'), findsOneWidget);
      expect(find.text('Dodaj interkvartilni raspon.'), findsNothing);
      await tapAndSettle(tester, find.text('Dopuni opis statističkog testa.'));
      expect(find.text('Rezultati'), findsOneWidget);
      expect(find.text('Verzija 1 od 3'), findsOneWidget);
      expect(find.text('Potrebna izmena'), findsOneWidget);
      expect(
        find.text('Mentor je potvrdio 2 od 3 kriterijuma.'),
        findsOneWidget,
      );
      expect(find.text('Dopuni opis statističkog testa.'), findsOneWidget);
      expect(find.text('Označi kao urađeno'), findsNothing);
      expect(
        find.text(
          'Izmene možeš da označiš kao urađene nakon slanja nove PDF verzije.',
        ),
        findsOneWidget,
      );
      expect(find.text('Mentor potvrdio'), findsNWidgets(2));
      await tapAndSettle(tester, find.text('Komentari i PDF'));
      expect(find.text('Dopuni opis statističkog testa.'), findsOneWidget);
      expect(find.text('Predlog 2'), findsOneWidget);
      expect(find.text('Stil 1'), findsOneWidget);
      await tapAndSettle(tester, find.text('Primeni').first);
      await tapAndSettle(tester, find.text('Zadrži svoje').last);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Potrebna izmena'), findsOneWidget);
      await tapAndSettle(tester, find.text('Dopuni opis statističkog testa.'));
      pickedDocument = PickedThesisDocument(
        fileName: 'rezultati-preimenovani.pdf',
        pdfBytes: Uint8List.fromList(_testPdf),
      );
      await tapAndSettle(tester, find.text('Pošalji PDF mentoru'));
      expect(
        find.text('Ovaj PDF je isti kao verzija 1. Pošalji izmenjenu verziju.'),
        findsOneWidget,
      );
      expect(find.text('Potvrdi predaju'), findsNothing);
      expect(find.text('Verzija 1 od 3'), findsOneWidget);
      expect(find.text('Označi kao urađeno'), findsNothing);

      pickedDocument = PickedThesisDocument(
        fileName: 'rezultati.pdf',
        pdfBytes: _revisedPdf(2),
      );
      await tapAndSettle(tester, find.text('Pošalji PDF mentoru'));
      await tapAndSettle(tester, find.text('Otkaži'));
      expect(find.text('Označi kao urađeno'), findsNothing);
      await tapAndSettle(tester, find.text('Pošalji PDF mentoru'));
      await tapAndSettle(tester, find.text('Pošalji'));
      expect(find.text('Verzija 2 od 3'), findsOneWidget);
      expect(find.text('Dopuni opis statističkog testa.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      expect(find.text('Označeno kao urađeno'), findsOneWidget);
      await tapAndSettle(tester, find.text('Poništi oznaku'));
      await tapAndSettle(tester, find.text('Označi kao urađeno'));
      await leaveDetail();

      await openMentorChapter();
      await tapAndSettle(tester, find.text('Pregledaj verziju'));
      expect(find.text('Student je označio kao urađeno'), findsOneWidget);
      expect(find.text('Dopuni opis statističkog testa.'), findsOneWidget);
      expect(
        tester.widget<ChoiceChip>(choice(criteria.first, 'Ispunjen')).selected,
        isFalse,
      );
      await evaluate(allMet: true);
      tester.view.physicalSize = const Size(1120, 900);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(pdf).dx,
        lessThan(tester.getTopLeft(criteriaHeading).dx),
      );
      expect(
        tester.widget<ChoiceChip>(choice(criteria.first, 'Ispunjen')).selected,
        isTrue,
      );
      await tapAndSettle(tester, find.text('Predlozi iz prethodne verzije'));
      expect(find.text('Predlog je primenjen'), findsOneWidget);
      expect(find.text('Zadržana je prethodna formulacija'), findsOneWidget);
      const praise = 'Rezultati su jasno povezani sa tabelama.';
      await enterNote('Sažetak pregleda (opciono)', praise);
      await tapAndSettle(tester, find.text('Odobri verziju'));
      tester.view.physicalSize = const Size(460, 1060);
      await tester.pumpAndSettle();
      await leaveDetail();

      await signIn(tester, DemoAuthService.demoStudentEmail);
      await tapAndSettle(tester, find.text('Obaveze'));
      expect(find.text('Dopuni opis statističkog testa.'), findsNothing);
      await tapAndSettle(tester, find.byTooltip('Obaveštenja'));
      expect(find.text('Rezultati · Verzija 2'), findsOneWidget);
      expect(find.text('Rezultati · Verzija 1'), findsOneWidget);
      await tapAndSettle(tester, find.text('Rezultati · Verzija 1'));
      expect(find.text('Verzija 1'), findsOneWidget);
      expect(find.text('Verzija 2'), findsNothing);
      expect(find.text('Dopuni opis statističkog testa.'), findsOneWidget);
      expect(find.text('Poništi oznaku'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Rezultati · Verzija 2'));
      final celebration = find.byKey(
        const ValueKey('chapter-approval-celebration'),
      );
      expect(
        tester.widget<TweenAnimationBuilder<Color?>>(celebration).duration,
        const Duration(milliseconds: 650),
      );
      expect(find.text('Poglavlje je odobreno'), findsOneWidget);
      expect(find.text(praise), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Moje obaveze'), findsOneWidget);
      await tapAndSettle(tester, find.text('Rad'));
      expect(find.text('Zatvorena poglavlja'), findsOneWidget);
      await tapAndSettle(tester, find.text('Rezultati'));
      expect(
        tester.widget<TweenAnimationBuilder<Color?>>(celebration).duration,
        Duration.zero,
      );
      expect(find.text('3/3 kriterijuma ispunjeno'), findsOneWidget);
      expect(find.text('Odobrena je verzija 2.'), findsOneWidget);
      expect(find.text('Otvori odobreni PDF'), findsOneWidget);
      expect(
        find.text('Zadržane formulacije po tvom izboru · 1'),
        findsOneWidget,
      );
      expect(find.text('Pošalji PDF mentoru'), findsNothing);
      await tapAndSettle(tester, find.text('Arhiva verzija'));
      expect(find.text('Otvori PDF'), findsNWidgets(2));
      expect(find.text('Poništi oznaku'), findsNothing);
      expect(find.text('Primeni'), findsNothing);
      await tapAndSettle(tester, find.text('Sledeće poglavlje · Diskusija'));
      expect(find.text('Diskusija'), findsOneWidget);
      expect(
        find.text('Mentor još nije postavio kriterijume.'),
        findsOneWidget,
      );
      expect(find.text('Postavi kriterijume'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Zatvorena poglavlja'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'mentor places a PDF comment and student opens its page',
    (tester) async {
      const pdfChannel = MethodChannel('io.scer.pdf_renderer');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final pageImage = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAAD0lEQVR4AQEEAPv/AP///wX+Av5JZm4rAAAAAElFTkSuQmCC',
      );
      var documentCount = 0;
      messenger.setMockMethodCallHandler(pdfChannel, (call) async {
        final args = call.arguments;
        return switch (call.method) {
          'open.document.data' => {
            'id': 'pdf-${++documentCount}',
            'pagesCount': 2,
          },
          'open.page' when args is Map => {
            'id': '${args['documentId']}-page-${args['page']}',
            'width': 600,
            'height': 800,
          },
          'render' when args is Map => {
            'width': args['width'],
            'height': args['height'],
            'data': pageImage,
          },
          'close.page' || 'close.document' => null,
          _ => throw MissingPluginException(call.method),
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(pdfChannel, null));
      tester.view.physicalSize = const Size(460, 980);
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
      await signIn(tester, DemoAuthService.demoStudentEmail);
      await tapAndSettle(tester, find.text('Otvori poglavlje'));
      await tapAndSettle(tester, find.text('Pošalji PDF mentoru'));
      await tapAndSettle(tester, find.text('Pošalji'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await confirmSignOut(tester);

      await signIn(tester, DemoAuthService.demoMentorEmail);
      await tapAndSettle(tester, find.text('Jovana Petrović'));
      await tapAndSettle(tester, find.text('Rezultati'));
      await tapAndSettle(tester, find.text('Pregledaj verziju'));
      await tapAndSettle(tester, find.text('Dodaj komentar u PDF-u'));
      await tapAndSettle(tester, find.byTooltip('Sledeća strana'));

      const text = 'Ovde dopuni objašnjenje rezultata.';
      final page = find.byKey(const ValueKey('pdf-page-2'));
      final marker = find.byTooltip('Otvori komentar na strani 2');
      Offset commentPosition() {
        final rect = tester.getRect(page);
        return rect.topLeft + Offset(rect.width * 0.68, rect.height * 0.37);
      }

      await tester.tapAt(commentPosition());
      await tester.pumpAndSettle();
      expect(find.text('Komentar na strani 2'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Komentar'), text);
      await tapAndSettle(tester, find.text('Sačuvaj komentar'));
      expect(marker, findsOneWidget);

      for (var route = 0; route < 3; route++) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await confirmSignOut(tester);

      await signIn(tester, DemoAuthService.demoStudentEmail);
      await tapAndSettle(tester, find.byTooltip('Obaveštenja'));
      await tapAndSettle(tester, find.text('Rezultati · Verzija 1'));
      await tapAndSettle(tester, find.text(text));
      expect(find.text('Strana 2 od 2'), findsOneWidget);
      expect(marker, findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.text('Dodaj komentar'), findsNothing);

      tester.view.physicalSize = const Size(880, 800);
      await tester.pumpAndSettle();
      final markerCenter = tester.getCenter(marker);
      final expectedPosition = commentPosition();
      expect(markerCenter.dx, closeTo(expectedPosition.dx, 1));
      expect(markerCenter.dy, closeTo(expectedPosition.dy, 1));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
    skip: !(Platform.isWindows || Platform.isLinux),
  );

  testWidgets('a new student can save a long title and request mentorship', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SatisApp());

    const studentName = 'Milica Petrović';
    const studentEmail = 'milica@satis.test';
    final bell = find.byTooltip('Obaveštenja');
    void expectUnread(bool unread) {
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, unread);
    }

    const title =
        'Uticaj pristupačnosti mobilnih aplikacija na zadovoljstvo korisnika '
        'pri učenju na daljinu i korišćenju digitalnih biblioteka';
    Finder mentorOption(String email, String text) => find.descendant(
      of: find.byKey(ValueKey(email)),
      matching: find.text(text),
    );

    await tapAndSettle(tester, find.text('Napravi nalog'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), studentName);
    await tester.enterText(fields.at(1), studentEmail);
    await tester.enterText(fields.at(2), DemoAuthService.demoPassword);
    await tester.enterText(fields.at(3), DemoAuthService.demoPassword);
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Napravi nalog'),
    );
    expect(find.text(studentName), findsOneWidget);
    expect(find.text('Pronađi mentora'), findsOneWidget);

    await tapAndSettle(tester, find.text('Dodaj rad'));
    final titleField = find.widgetWithText(
      TextFormField,
      'Naziv završnog rada',
    );
    final input = find.descendant(
      of: titleField,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(input).minLines, 2);
    await tester.enterText(titleField, title);
    await tapAndSettle(tester, find.text('Sačuvaj'));
    expect(find.text(title), findsOneWidget);

    await tapAndSettle(tester, find.text('Pronađi mentora'));
    expect(find.text('Ana Jovanović'), findsOneWidget);
    expect(find.text('Marko Ilić'), findsOneWidget);
    for (final email in [
      DemoAuthService.demoMentorEmail,
      DemoAuthService.demoSecondMentorEmail,
    ]) {
      await tapAndSettle(tester, mentorOption(email, 'Pošalji zahtev'));
      expect(mentorOption(email, 'Zahtev na čekanju'), findsOneWidget);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoSecondMentorEmail);
    expectUnread(true);
    await tapAndSettle(tester, bell);
    await tapAndSettle(tester, find.text('Novi zahtev za mentorstvo'));
    expect(find.text(studentName), findsOneWidget);
    expect(find.text(title), findsOneWidget);
    await tapAndSettle(tester, find.text('Odbij zahtev'));
    expect(find.text('Još nema obaveštenja.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectUnread(false);
    expect(find.text(studentName), findsNothing);
    await confirmSignOut(tester);

    await signIn(tester, studentEmail);
    expectUnread(true);
    await tapAndSettle(tester, bell);
    final declined = find.text('Zahtev za mentorstvo je odbijen');
    expect(find.textContaining('Marko Ilić'), findsOneWidget);
    await tapAndSettle(tester, declined);
    expect(
      mentorOption(DemoAuthService.demoSecondMentorEmail, 'Zahtev je odbijen'),
      findsOneWidget,
    );
    expect(
      mentorOption(DemoAuthService.demoMentorEmail, 'Zahtev na čekanju'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectUnread(false);
    await confirmSignOut(tester);

    await signIn(tester, DemoAuthService.demoMentorEmail);
    expectUnread(true);
    await tapAndSettle(tester, bell);
    expect(find.text('Novi zahtev za mentorstvo'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectUnread(false);
    await tapAndSettle(tester, find.text('Prihvati zahtev'));
    expect(find.text('Prihvati zahtev'), findsNothing);
    await tapAndSettle(tester, find.text(studentName));
    expect(find.text(title), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await confirmSignOut(tester);

    await signIn(tester, studentEmail);
    expect(find.text('Mentor · Ana Jovanović'), findsOneWidget);
    expect(find.text('Pronađi mentora'), findsNothing);
    expectUnread(true);
    await tapAndSettle(tester, bell);
    final accepted = find.text('Zahtev za mentorstvo je prihvaćen');
    expect(accepted, findsOneWidget);
    expect(declined, findsOneWidget);
    expect(find.textContaining('Ana Jovanović'), findsOneWidget);
    await tapAndSettle(tester, accepted);
    expect(find.text('Tvoj mentor je Ana Jovanović.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectUnread(false);
  });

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

    final secondMentor = login(DemoAuthService.demoSecondMentorEmail);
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

    expect(auth.requestMentor(student, secondMentor), isFalse);
    expect(auth.requestMentor(other, mentor), isTrue);
    expect(auth.requestMentor(other, mentor), isFalse);
    expect(auth.requestMentor(other, secondMentor), isTrue);
    expect(workspace.assignedWork(mentor, other), isNull);
    expect(auth.decideMentorRequest(student, other, accept: true), isFalse);
    expect(auth.decideMentorRequest(secondMentor, other, accept: true), isTrue);
    expect(auth.assignedMentor(other), same(secondMentor));
    expect(auth.pendingMentorRequests(mentor), isEmpty);
    expect(auth.mentorshipNotificationsFor(mentor), isEmpty);
    expect(auth.hasUnreadMentorshipNotifications(mentor), isFalse);
    expect(
      auth.mentorshipNotificationsFor(other).single.kind,
      MentorshipNotificationKind.accepted,
    );
    expect(auth.decideMentorRequest(mentor, other, accept: true), isFalse);
    expect(auth.mentorFor(admin, other), same(secondMentor));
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
    expect(auth.mentorOptionsFor(other).map((option) => option.mentor), [
      secondMentor,
    ]);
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
