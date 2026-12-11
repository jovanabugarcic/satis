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
  await tester.ensureVisible(finder);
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
  testWidgets('guest can open the demo and go back to welcome', (tester) async {
    await tester.pumpWidget(const SatisApp());

    await tapAndSettle(tester, find.text('Nastavi kao gost'));
    expect(find.text('Pregled'), findsOneWidget);
    await tapAndSettle(tester, find.text('Obaveze'));
    expect(find.text('Dovršiti pregled literature'), findsOneWidget);
    await tapAndSettle(tester, find.text('Pregled'));
    await tapAndSettle(tester, find.byTooltip('Povratak na početni ekran'));
    expect(find.text('Nastavi kao gost'), findsOneWidget);
  });

  testWidgets('guest can sign in from the overview', (tester) async {
    await tester.pumpWidget(const SatisApp());
    await tapAndSettle(tester, find.text('Nastavi kao gost'));

    final signInIcon = find.byTooltip('Prijavi se');
    await tapAndSettle(tester, signInIcon);
    expect(find.text('Dobro došla nazad'), findsOneWidget);

    await tapAndSettle(tester, find.text('Nazad'));
    expect(find.text('Master rad · UX psihologija'), findsOneWidget);
    expect(signInIcon, findsOneWidget);

    await signIn(
      tester,
      DemoAuthService.demoStudentEmail,
      entryPoint: signInIcon,
    );
    expect(find.text('Jovana Petrović'), findsOneWidget);
    expect(signInIcon, findsNothing);
  });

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
    expect(find.text('Nastavi kao gost'), findsOneWidget);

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
    expect(find.text('Nastavi kao gost'), findsOneWidget);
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
