import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/auth_repository.dart';

/// Busy state and error messages shared by the auth screens.
mixin AuthAction<T extends StatefulWidget> on State<T> {
  bool busy = false;

  void say(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      final l = AppLocalizations.of(context)!;
      final code = e is AuthFailure ? e.code : '';
      const cancelled = {
        'canceled',
        'web-context-canceled',
        'web-context-cancelled',
      };
      if (!cancelled.contains(code)) {
        say(switch (code) {
          'invalid-credential' ||
          'wrong-password' ||
          'user-not-found' => l.errCredentials,
          'email-already-in-use' => l.errInUse,
          'invalid-email' => l.errEmail,
          'network-request-failed' => l.errNetwork,
          _ => l.errGeneric,
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
