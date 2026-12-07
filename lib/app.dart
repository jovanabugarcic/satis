import 'package:flutter/material.dart';

import 'core/theme/satis_theme.dart';
import 'screens/guest_welcome_screen.dart';

class SatisApp extends StatelessWidget {
  const SatisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Satis',
      debugShowCheckedModeBanner: false,
      theme: SatisTheme.light,
      home: const GuestWelcomeScreen(),
    );
  }
}
