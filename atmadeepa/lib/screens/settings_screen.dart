import 'package:flutter/material.dart';

import '../app_controller.dart';
import 'profile_screen.dart';

/// Unified Settings entry point.
///
/// Previously duplicated the entire settings UI from [ProfileScreen]. Now
/// delegates directly to the clean, bottom-sheet-driven [ProfileScreen] hub so
/// Profile (account-synced) settings, App & Device (local) settings, and
/// Developer Options stay in one single source of truth.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.app, this.targetSection});

  final AppController app;
  final String? targetSection;

  @override
  Widget build(BuildContext context) {
    return ProfileScreen(
      app: app,
      targetSection: targetSection,
      pageTitle: 'Settings',
      notificationOptionKey: const ValueKey('settings_notification_option'),
    );
  }
}
