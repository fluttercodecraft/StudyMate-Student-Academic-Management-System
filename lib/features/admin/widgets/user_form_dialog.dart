import 'package:flutter/material.dart';
import 'package:study_mate/models/user_model.dart';

/// Account creation and editing stay disabled until a verified server-side
/// administrator workflow is available. Never create local-only credentials.
Future<void> showUserFormDialog(
  BuildContext context, {
  UserModel? existing,
  String defaultRole = 'student',
}) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Secure user management unavailable'),
      content: const Text(
        'Creating or editing accounts is temporarily disabled. '
        'StudyMate must use a verified server-side administrator workflow. '
        'No local account or default password will be created.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
