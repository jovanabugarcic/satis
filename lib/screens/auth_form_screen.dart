import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../navigation/satis_shell.dart';
import '../services/demo_auth_service.dart';

class AuthFormScreen extends StatefulWidget {
  const AuthFormScreen({required this.isRegistration, super.key});

  final bool isRegistration;

  @override
  State<AuthFormScreen> createState() => _AuthFormScreenState();
}

class _AuthFormScreenState extends State<AuthFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late bool _isRegistration;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _isRegistration = widget.isRegistration;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode() {
    final email = _emailController.text.trim();
    _formKey.currentState?.reset();
    _nameController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _emailController.text = email;

    setState(() {
      _isRegistration = !_isRegistration;
      _isPasswordVisible = false;
      _isConfirmPasswordVisible = false;
    });
  }

  void _showMessage(String message, {required bool success}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success
              ? SatisPalette.closedText
              : Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _submitForm() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showMessage(
        'Proveri označena polja i ispravi unete podatke.',
        success: false,
      );
      return;
    }

    final result = _isRegistration
        ? DemoAuthService.register(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          )
        : DemoAuthService.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (!result.success) {
      _showMessage(result.message, success: false);
      return;
    }

    if (_isRegistration) {
      _switchMode();
      _showMessage(result.message, success: true);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: SatisPalette.closedText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SatisShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('satis'),
        backgroundColor: SatisPalette.background,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isRegistration ? 'Napravi nalog' : 'Dobro došla nazad',
                  style: textTheme.headlineSmall?.copyWith(fontSize: 32),
                ),
                const SizedBox(height: 8),
                Text(
                  _isRegistration
                      ? 'Unesi podatke da započneš organizaciju svog rada.'
                      : 'Prijavi se da nastaviš tamo gde si stala.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: SatisPalette.mutedText,
                  ),
                ),
                const SizedBox(height: 28),
                if (_isRegistration) ...[
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Ime i prezime',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.isEmpty) return 'Unesi ime i prezime.';
                      if (name.split(RegExp(r'\s+')).length < 2) {
                        return 'Unesi i ime i prezime.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Email adresa',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Unesi email adresu.';
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(email)) {
                      return 'Unesi ispravnu email adresu.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: !_isPasswordVisible,
                  textInputAction: _isRegistration
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!_isRegistration) _submitForm();
                  },
                  decoration: InputDecoration(
                    labelText: 'Lozinka',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _isPasswordVisible
                          ? 'Sakrij lozinku'
                          : 'Prikaži lozinku',
                      onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible,
                      ),
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final password = value ?? '';
                    if (password.isEmpty) return 'Unesi lozinku.';
                    if (_isRegistration && password.length < 8) {
                      return 'Lozinka treba da ima najmanje 8 znakova.';
                    }
                    return null;
                  },
                ),
                if (_isRegistration) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: !_isConfirmPasswordVisible,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submitForm(),
                    decoration: InputDecoration(
                      labelText: 'Potvrdi lozinku',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _isConfirmPasswordVisible
                            ? 'Sakrij lozinku'
                            : 'Prikaži lozinku',
                        onPressed: () => setState(
                          () => _isConfirmPasswordVisible =
                              !_isConfirmPasswordVisible,
                        ),
                        icon: Icon(
                          _isConfirmPasswordVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Ponovo unesi lozinku.';
                      }
                      if (value != _passwordController.text) {
                        return 'Lozinke se ne podudaraju.';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitForm,
                    child: Text(
                      _isRegistration ? 'Napravi nalog' : 'Prijavi se',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _switchMode,
                    child: Text(
                      _isRegistration
                          ? 'Već imaš nalog? Prijavi se'
                          : 'Nemaš nalog? Napravi nalog',
                    ),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Nazad'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
