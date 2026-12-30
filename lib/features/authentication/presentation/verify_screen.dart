import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/auth_repository.dart';
import 'auth_action.dart';

class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key});
  @override
  ConsumerState<VerifyScreen> createState() => _VerifyState();
}

class _VerifyState extends ConsumerState<VerifyScreen> with AuthAction {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final auth = ref.read(authProvider);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${l.verify}\n${auth.currentUser?.email ?? ''}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        final ok = await auth.refreshVerification();
                        if (!ok && mounted) say(l.notYet);
                      }),
                child: Text(l.verified),
              ),
              TextButton(
                onPressed: busy ? null : () => run(auth.sendVerification),
                child: Text(l.resend),
              ),
              TextButton(onPressed: auth.signOut, child: Text(l.signOut)),
            ],
          ),
        ),
      ),
    );
  }
}
