import 'package:flutter/foundation.dart';

enum UserRole {
  student('Student'),
  mentor('Mentor'),
  administrator('Administrator');

  const UserRole(this.label); 

  final String label;
}

class DemoUser {
  const DemoUser._({
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
  });

  final String name;
  final String email;
  final UserRole role;
  final bool isActive;
}

class DemoAuthResult {
  const DemoAuthResult({
    required this.success,
    required this.message,
    this.user, 
  });

  final bool success;
  final String message;
  final DemoUser? user; //samo kada je success true, user je non-null
}

enum MentorRequestStatus { pending, declined } 

enum MentorshipNotificationKind { request, accepted, declined }

class MentorshipNotification {
  const MentorshipNotification({
    required this.kind,
    required this.sender,
    required this.createdAt,
  });

  final MentorshipNotificationKind kind;
  final DemoUser sender;
  final DateTime createdAt;
}

class DemoAuthService extends ChangeNotifier { //može da obavesti UI kada se stanje promeni
  static const demoStudentEmail = 'student@satis.test';
  static const demoMentorEmail = 'mentor@satis.test';
  static const demoSecondMentorEmail = 'mentor2@satis.test';
  static const demoAdministratorEmail = 'admin@satis.test';
  static const demoPassword = 'SatisDemo123!';

  final Map<String, _DemoAccount> _accounts = { //mapa povezuje email adrese na demo naloge
    demoStudentEmail: const _DemoAccount(
      DemoUser._(
        name: 'Jelena Simikić',
        email: demoStudentEmail,
        role: UserRole.student,
      ),
      demoPassword,
    ),
    'student2@satis.test': const _DemoAccount(
      DemoUser._(
        name: 'Andjela Grujić',
        email: 'student2@satis.test',
        role: UserRole.student,
      ),
      demoPassword,
    ),
    demoMentorEmail: const _DemoAccount(
      DemoUser._(
        name: 'Teodora Čelić',
        email: demoMentorEmail,
        role: UserRole.mentor,
      ),
      demoPassword,
    ),
    demoSecondMentorEmail: const _DemoAccount(
      DemoUser._(
        name: 'Trivo Ilić',
        email: demoSecondMentorEmail,
        role: UserRole.mentor,
      ),
      demoPassword,
    ),
    demoAdministratorEmail: const _DemoAccount(
      DemoUser._(
        name: 'Satis administrator',
        email: demoAdministratorEmail,
        role: UserRole.administrator,
      ),
      demoPassword,
    ),
  };
  final Map<String, String> _mentorByStudentEmail = { //mapa povezuje email adrese studenata na email adrese mentora
    demoStudentEmail: demoMentorEmail,
  };
  final _mentorRequestsByStudentEmail =
      <String, Map<String, MentorRequestStatus>>{}; //zahtevi studenata prema mentorima
  final _mentorshipNotificationsByEmail =
      <String, List<MentorshipNotification>>{}; //notifikacije o mentorstvu po email adresi
  final _readMentorshipNotifications = <MentorshipNotification>{}; //procitana obavestenja o mentorstvu

  DemoAuthResult register({
    required String name,
    required String email,
    required String password,
  }) {
    final normalizedEmail = _normalize(email); //email se normalizuje (trim i lowercase) da bi se izbegli problemi sa razlicitim formatima
    if (_accounts.containsKey(normalizedEmail)) { //ako nalog sa ovom email adresom već postoji, vraća se neuspešan rezultat registracije
      return const DemoAuthResult(
        success: false,
        message: 'Nalog sa ovom email adresom već postoji.',
      );
    }

    final user = DemoUser._(
      name: name.trim(),
      email: normalizedEmail,
      role: UserRole.student, //automatski se dodeljuje uloga studenta prilikom registracije
    );
    _accounts[normalizedEmail] = _DemoAccount(user, password); //korisnik se dodaje u mapu naloga
    notifyListeners(); //obaveštava UI da se stanje promenilo (npr. novi korisnik je registrovan)
    return DemoAuthResult(
      success: true,
      message: 'Nalog je napravljen.',
      user: user,
    );
  }

  DemoAuthResult signIn({required String email, required String password}) {
    final account = _accounts[_normalize(email)]; //pretraga naloga po normalizovanom emailu
    if (account == null || account.password != password) {
      return const DemoAuthResult(
        success: false,
        message: 'Email adresa ili lozinka nisu ispravni.',
      );
    }
    if (!account.user.isActive) {
      return const DemoAuthResult(
        success: false,
        message: 'Nalog je deaktiviran. Obrati se administratoru.',
      );
    }
    return DemoAuthResult(
      success: true,
      message: 'Uspešna prijava.',
      user: account.user,
    );
  }

  bool hasRole(DemoUser actor, UserRole role) {
    return identical(_accounts[actor.email]?.user, actor) && //proverava da li je prosleđeni korisnik isti kao onaj u mapi naloga
        actor.isActive &&
        actor.role == role;
  }

  List<DemoUser> usersFor(DemoUser administrator) {
    if (!hasRole(administrator, UserRole.administrator)) return []; //ako nije administrator, vraća se prazna lista
    return _accounts.values.map((account) => account.user).toList(); //ako jeste administrator, vraća se lista svih korisnika iz mape naloga
  }

  bool updateUser( 
    DemoUser administrator,
    DemoUser target, {
    required UserRole role,
    required bool isActive,
  }) {
    if (!hasRole(administrator, UserRole.administrator) || 
        administrator.email == target.email) { //da li administrator pokušava da menja svoj nalog, što nije dozvoljeno
      return false;
    }

    final account = _accounts[target.email]; //preuzimanje naloga korisnika koji se menja iz mape naloga
    if (account == null) return false;
    final user = account.user;
    if (user.role == role && user.isActive == isActive) return true;

    if (user.role != role) {
      if (user.role == UserRole.student) {
        _mentorByStudentEmail.remove(user.email); //uklanjanje mentora ako se menja uloga studenta
      }
      if (user.role == UserRole.mentor) {
        _mentorByStudentEmail.removeWhere((_, email) => email == user.email); //uklanjanje svih studenata koji su dodeljeni ovom mentoru ako se menja uloga mentora
      }
    }
    if (user.role != role || !isActive) {
      _mentorRequestsByStudentEmail.remove(user.email); //uklanjanje svih zahteva za mentorstvo ako se menja uloga ili se korisnik deaktivira
      for (final requests in _mentorRequestsByStudentEmail.values) {
        requests.remove(user.email);
      }
    }
    if (role == UserRole.mentor && isActive && !user.isActive) {
      _mentorRequestsByStudentEmail.removeWhere(
        (studentEmail, _) => _mentorByStudentEmail[studentEmail] == user.email,
      );
    }
    _accounts[user.email] = _DemoAccount( //stari nalog se zamenjuje novim nalogom sa ažuriranim informacijama
      DemoUser._(
        name: user.name,
        email: user.email,
        role: role,
        isActive: isActive,
      ),
      account.password,
    );
    notifyListeners();
    return true;
  }

  DemoUser? mentorFor(DemoUser administrator, DemoUser student) { //samo admin može da vidi mentora za određenog studenta
    if (!hasRole(administrator, UserRole.administrator)) return null;
    return _accounts[_mentorByStudentEmail[student.email]]?.user;
  }

  DemoUser? assignedMentor(DemoUser student) { //student može da vidi svog mentora
    if (!hasRole(student, UserRole.student)) return null;
    final mentor = _accounts[_mentorByStudentEmail[student.email]]?.user; 
    return mentor != null && hasRole(mentor, UserRole.mentor) ? mentor : null;
  }

  List<({DemoUser mentor, MentorRequestStatus? status})> mentorOptionsFor( //student može da vidi sve mentore i status zahteva za svakog od njih
    DemoUser student,
  ) {
    if (!hasRole(student, UserRole.student)) return [];
    final requests = _mentorRequestsByStudentEmail[student.email];
    return [
      for (final account in _accounts.values)
        if (hasRole(account.user, UserRole.mentor))
          (mentor: account.user, status: requests?[account.user.email]), //status može biti null ako student nije poslao zahtev za tog mentora
    ];
  }

  bool requestMentor(DemoUser student, DemoUser mentor) { //student šalje zahtev za mentora
    if (!hasRole(student, UserRole.student) ||
        !hasRole(mentor, UserRole.mentor) || //prpverava da li student i mentor imaju odgovarajuće uloge
        assignedMentor(student) != null || //proverava da li student već ima dodeljenog mentora
        hasPendingMentorRequest(mentor, student)) { //proverava da li student već ima aktivan zahtev za ovog mentora
      return false;
    }

    final requests = _mentorRequestsByStudentEmail.putIfAbsent( //uzima ili kreira mapu zahteva za datog studenta
      student.email,
      () => {},
    );
    requests[mentor.email] = MentorRequestStatus.pending; //postavlja status zahteva za ovog mentora na pending
    _addMentorshipNotification(
      mentor,
      student,
      MentorshipNotificationKind.request,
    );
    notifyListeners();
    return true;
  }

  bool hasPendingMentorRequest(DemoUser mentor, DemoUser student) => //kratak metod koji proverava da li student ima aktivan zahtev za određenog mentora
      hasRole(mentor, UserRole.mentor) &&
      hasRole(student, UserRole.student) &&
      assignedMentor(student) == null &&
      _mentorRequestsByStudentEmail[student.email]?[mentor.email] ==
          MentorRequestStatus.pending;

  List<DemoUser> pendingMentorRequests(DemoUser mentor) => [ //vraca listu svih studenata koji su poslali zahtev za datog mentora
    for (final account in _accounts.values)
      if (hasPendingMentorRequest(mentor, account.user)) account.user,
  ];

  bool decideMentorRequest( //mentor odlučuje da li prihvata ili odbija zahtev studenta
    DemoUser mentor,
    DemoUser student, {
    required bool accept,
  }) {
    if (!hasPendingMentorRequest(mentor, student)) return false; //ako zahtev ne postoji, vraća se false

    if (accept) { //ako mentor prihvata zahtev, postavlja se mentor za studenta i uklanja se zahtev iz mape
      _setMentor(student.email, mentor.email);
    } else {
      _mentorRequestsByStudentEmail[student.email]![mentor.email] =
          MentorRequestStatus.declined; //ako mentor odbija zahtev, status zahteva se postavlja na declined
    }
    _addMentorshipNotification( //dodaje obaveštenje o odluci mentora
      student,
      mentor,
      accept
          ? MentorshipNotificationKind.accepted
          : MentorshipNotificationKind.declined,
    );
    notifyListeners();
    return true;
  }

  List<MentorshipNotification> mentorshipNotificationsFor(DemoUser recipient) {
    final notifications =
        _mentorshipNotificationsByEmail[recipient.email] ?? const []; //uzima listu obaveštenja za datog korisnika ili praznu listu ako ne postoje obaveštenja
    if (hasRole(recipient, UserRole.student)) {
      return [ //student vidi samo obaveštenja koja nisu zahtevi za mentora
        for (final notification in notifications)
          if (notification.kind != MentorshipNotificationKind.request)
            notification,
      ];
    }
    if (!hasRole(recipient, UserRole.mentor)) return [];
//mentor vidi samo obaveštenja koja su zahtevi za mentora i koja još nisu obrađena (ne nalaze se u pendingStudentEmails)
    final pendingStudentEmails = pendingMentorRequests(recipient)
        .map((student) => student.email)
        .toSet(); //dobija listu email adresa studenata koji su poslali zahtev za datog mentora
    return [ //vraća listu obaveštenja koja su zahtevi za mentora i koja još nisu obrađena (ne nalaze se u pendingStudentEmails)
      for (final notification in notifications)
        if (notification.kind == MentorshipNotificationKind.request &&
            pendingStudentEmails.remove(notification.sender.email)) //sprečava duplikate obaveštenja za istog studenta tako što uklanja email adrese studenata iz pendingStudentEmails nakon što su obrađene
          notification,
    ];
  }

  bool hasUnreadMentorshipNotifications(DemoUser recipient) => //proverava da li bar jedno obaveštenje za datog korisnika nije pročitano (ne nalazi se u _readMentorshipNotifications)
      mentorshipNotificationsFor(recipient).any(
        (notification) => !_readMentorshipNotifications.contains(notification),
      );

  void markMentorshipNotificationsRead(DemoUser recipient) {
    final notifications = mentorshipNotificationsFor(recipient);//uzima listu obaveštenja za datog korisnika
    if (notifications.every(_readMentorshipNotifications.contains)) return;
    _readMentorshipNotifications.addAll(notifications);//dodaje sva obaveštenja u set pročitana obaveštenja
    notifyListeners();
  }

  void _addMentorshipNotification(
    DemoUser recipient,
    DemoUser sender,
    MentorshipNotificationKind kind,
  ) {
    final notifications = _mentorshipNotificationsByEmail.putIfAbsent(
      recipient.email,
      () => [], //ako ne postoji lista obaveštenja za datog korisnika, kreira se prazna lista
    );
    notifications.insert(
      0, //notifikacija se dodaje na početak liste kako bi se prikazivala kao najnovija
      MentorshipNotification(
        kind: kind,
        sender: sender,
        createdAt: DateTime.now(),
      ),
    );
  }

  bool assignMentor( //samo administrator može da dodeli mentora studentu, ili da ukloni mentora ako je mentor null
    DemoUser administrator,
    DemoUser student,
    DemoUser? mentor,
  ) {
    if (!hasRole(administrator, UserRole.administrator) ||
        !_isActiveWithRole(student.email, UserRole.student)) {
      return false;
    }
    if (mentor == null) {
      _mentorByStudentEmail.remove(student.email);
    } else {
      if (!_isActiveWithRole(mentor.email, UserRole.mentor)) return false;
      _setMentor(student.email, mentor.email);
    }
    notifyListeners();
    return true;
  }

  void _setMentor(String studentEmail, String mentorEmail) { //postavlja mentora za studenta i uklanja sve zahteve za mentorstvo koje je student poslao
    _mentorByStudentEmail[studentEmail] = mentorEmail;
    _mentorRequestsByStudentEmail.remove(studentEmail);
  }

  List<DemoUser> assignedStudents(DemoUser mentor) {//mentor može da vidi sve studente koji su mu dodeljeni
    if (!hasRole(mentor, UserRole.mentor)) return [];
    return [
      for (final email in _mentorByStudentEmail.keys)
        if (_canReviewStudent(mentor, email)) _accounts[email]!.user, //dodaje samo aktivne studente koji su dodeljeni ovom mentoru
    ];
  }

  bool canReviewStudent(DemoUser mentor, DemoUser student) {//proverava da li mentor može da pregleda studenta, tj. da li je student dodeljen ovom mentoru i da li student ima ulogu studenta i aktivan je
    return hasRole(mentor, UserRole.mentor) &&
        _canReviewStudent(mentor, student.email);
  }

  bool _canReviewStudent(DemoUser mentor, String studentEmail) { //da li je mentor dodeljen studentu i da li je student aktivan i ima ulogu studenta
    return _mentorByStudentEmail[studentEmail] == mentor.email &&
        _isActiveWithRole(studentEmail, UserRole.student);
  }

  bool _isActiveWithRole(String email, UserRole role) {//proverava da li korisnik sa datim emailom postoji, da li je aktivan i da li ima odgovarajuću ulogu
    final user = _accounts[email]?.user;
    return user != null && user.isActive && user.role == role;
  }

  static String _normalize(String email) => email.trim().toLowerCase();
}

class _DemoAccount { //povezuje korisnika sa njegovom lozinkom, koristi se interno u DemoAuthService
  const _DemoAccount(this.user, this.password);

  final DemoUser user;
  final String password;
}
