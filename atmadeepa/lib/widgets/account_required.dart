import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../ui_components.dart';
import '../screens/login_screen.dart';

class AccountRequired extends StatelessWidget {
  const AccountRequired({super.key, required this.app});
  final AppController app;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline_rounded, size: 36),
          const SizedBox(height: 16),
          const AtmaText(
            'Sign In Required',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const AtmaText(
            'Sign in to keep your notes, offerings and community activity in your account.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          AtmaFilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LoginScreen(app: app, isPushed: true),
              ),
            ),
            child: const AtmaText('Sign In / Register'),
          ),
        ],
      ),
    ),
  );
}
