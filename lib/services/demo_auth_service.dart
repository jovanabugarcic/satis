class DemoAuthResult {
  const DemoAuthResult({required this.success, required this.message});

  final bool success;
  final String message;
}

class DemoAuthService {
  DemoAuthService._();

  static final Map<String, _DemoAccount> _accounts = {};

  static DemoAuthResult register({
    required String name,
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    if (_accounts.containsKey(normalizedEmail)) {
      return const DemoAuthResult(
        success: false,
        message: 'Nalog sa ovom email adresom već postoji. Prijavi se.',
      );
    }

    _accounts[normalizedEmail] = _DemoAccount(
      name: name.trim(),
      password: password,
    );
    return const DemoAuthResult(
      success: true,
      message: 'Nalog je napravljen. Sada možeš da se prijaviš.',
    );
  }

  static DemoAuthResult signIn({
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final account = _accounts[normalizedEmail];
    if (account == null) {
      return const DemoAuthResult(
        success: false,
        message: 'Nalog sa ovom email adresom nije pronađen. Registruj se.',
      );
    }
    if (account.password != password) {
      return const DemoAuthResult(
        success: false,
        message: 'Lozinka nije ispravna. Pokušaj ponovo.',
      );
    }

    return DemoAuthResult(
      success: true,
      message: 'Dobro došla, ${account.name}!',
    );
  }
}

class _DemoAccount {
  const _DemoAccount({required this.name, required this.password});

  final String name;
  final String password;
}
