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
  final DemoUser? user;
}

class DemoAuthService {
  static const demoStudentEmail = 'student@satis.test';
  static const demoMentorEmail = 'mentor@satis.test';
  static const demoAdministratorEmail = 'admin@satis.test';
  static const demoPassword = 'SatisDemo123!';

  final Map<String, _DemoAccount> _accounts = {
    demoStudentEmail: const _DemoAccount(
      DemoUser._(
        name: 'Jovana Petrović',
        email: demoStudentEmail,
        role: UserRole.student,
      ),
      demoPassword,
    ),
    'student2@satis.test': const _DemoAccount(
      DemoUser._(
        name: 'Nikola Marković',
        email: 'student2@satis.test',
        role: UserRole.student,
      ),
      demoPassword,
    ),
    demoMentorEmail: const _DemoAccount(
      DemoUser._(
        name: 'Ana Jovanović',
        email: demoMentorEmail,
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
  final Map<String, String> _mentorByStudentEmail = {
    demoStudentEmail: demoMentorEmail,
  };

  DemoAuthResult register({
    required String name,
    required String email,
    required String password,
  }) {
    final normalizedEmail = _normalize(email);
    if (_accounts.containsKey(normalizedEmail)) {
      return const DemoAuthResult(
        success: false,
        message: 'Nalog sa ovom email adresom već postoji.',
      );
    }

    _accounts[normalizedEmail] = _DemoAccount(
      DemoUser._(
        name: name.trim(),
        email: normalizedEmail,
        role: UserRole.student,
      ),
      password,
    );
    return const DemoAuthResult(
      success: true,
      message: 'Nalog je napravljen. Sada možeš da se prijaviš.',
    );
  }

  DemoAuthResult signIn({required String email, required String password}) {
    final account = _accounts[_normalize(email)];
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
    return identical(_accounts[actor.email]?.user, actor) &&
        actor.isActive &&
        actor.role == role;
  }

  List<DemoUser> usersFor(DemoUser administrator) {
    if (!hasRole(administrator, UserRole.administrator)) return [];
    return _accounts.values.map((account) => account.user).toList();
  }

  bool updateUser(
    DemoUser administrator,
    DemoUser target, {
    required UserRole role,
    required bool isActive,
  }) {
    if (!hasRole(administrator, UserRole.administrator) ||
        administrator.email == target.email) {
      return false;
    }

    final account = _accounts[target.email];
    if (account == null) return false;
    final user = account.user;
    if (user.role == role && user.isActive == isActive) return true;

    if (user.role != role) {
      if (user.role == UserRole.student) {
        _mentorByStudentEmail.remove(user.email);
      }
      if (user.role == UserRole.mentor) {
        _mentorByStudentEmail.removeWhere((_, email) => email == user.email);
      }
    }
    _accounts[user.email] = _DemoAccount(
      DemoUser._(
        name: user.name,
        email: user.email,
        role: role,
        isActive: isActive,
      ),
      account.password,
    );
    return true;
  }

  DemoUser? mentorFor(DemoUser administrator, DemoUser student) {
    if (!hasRole(administrator, UserRole.administrator)) return null;
    return _accounts[_mentorByStudentEmail[student.email]]?.user;
  }

  DemoUser? assignedMentor(DemoUser student) {
    if (!hasRole(student, UserRole.student)) return null;
    final mentor = _accounts[_mentorByStudentEmail[student.email]]?.user;
    return mentor != null && hasRole(mentor, UserRole.mentor) ? mentor : null;
  }

  bool assignMentor(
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
      return true;
    }
    if (!_isActiveWithRole(mentor.email, UserRole.mentor)) return false;
    _mentorByStudentEmail[student.email] = mentor.email;
    return true;
  }

  List<DemoUser> assignedStudents(DemoUser mentor) {
    if (!hasRole(mentor, UserRole.mentor)) return [];
    return [
      for (final email in _mentorByStudentEmail.keys)
        if (_canReviewStudent(mentor, email)) _accounts[email]!.user,
    ];
  }

  bool canReviewStudent(DemoUser mentor, DemoUser student) {
    return hasRole(mentor, UserRole.mentor) &&
        _canReviewStudent(mentor, student.email);
  }

  bool _canReviewStudent(DemoUser mentor, String studentEmail) {
    return _mentorByStudentEmail[studentEmail] == mentor.email &&
        _isActiveWithRole(studentEmail, UserRole.student);
  }

  bool _isActiveWithRole(String email, UserRole role) {
    final user = _accounts[email]?.user;
    return user != null && user.isActive && user.role == role;
  }

  static String _normalize(String email) => email.trim().toLowerCase();
}

class _DemoAccount {
  const _DemoAccount(this.user, this.password);

  final DemoUser user;
  final String password;
}
