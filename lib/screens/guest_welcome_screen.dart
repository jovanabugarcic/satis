import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';

class GuestWelcomeScreen extends StatelessWidget {
  const GuestWelcomeScreen({
    required this.onSignIn,
    required this.onRegister,
    required this.onContinueAsGuest,
    super.key,
  });

  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onContinueAsGuest;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: SatisPalette.ink,
                    size: 27,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'satis',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 22,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: SatisPalette.sage,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.auto_awesome_outlined,
                  color: SatisPalette.ink,
                  size: 32,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Manje stresa.\nViše jasnoće.',
                style: textTheme.headlineSmall?.copyWith(fontSize: 34),
              ),
              const SizedBox(height: 14),
              Text(
                'Organizuj rad na završnom radu, prati obaveze i uvek znaj koji je sledeći korak.',
                style: textTheme.bodyMedium?.copyWith(
                  color: SatisPalette.mutedText,
                  fontSize: 16,
                ),
              ),
              const Spacer(), //dodaje fleksibilni prostor između prethodnog teksta i dugmadi ispod, gurajući dugmad ka dnu ekrana.
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onSignIn,
                  child: const Text('Prijavi se'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onRegister,
                  child: const Text('Napravi nalog'),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: onContinueAsGuest,
                  child: const Text('Nastavi kao gost'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
