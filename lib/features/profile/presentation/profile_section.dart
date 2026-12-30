import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';

final _nameProvider = FutureProvider.autoDispose<String>((ref) async {
  final user = ref.watch(authProvider).currentUser;
  return user == null ? '' : ref.watch(profileProvider).displayName(user.id);
});

class ProfileSection extends ConsumerStatefulWidget {
  const ProfileSection({super.key});
  @override
  ConsumerState<ProfileSection> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<ProfileSection> {
  String? _edited;

  Future<void> _run(Future<void> Function() action, String success) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.errGeneric;
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).currentUser;
    if (user == null) return const SizedBox.shrink();
    final name = ref.watch(_nameProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(user.email),
        const SizedBox(height: 12),
        if (name.isLoading)
          const LinearProgressIndicator()
        else
          TextFormField(
            initialValue: _edited ?? name.value ?? '',
            maxLength: 60,
            decoration: InputDecoration(labelText: l.displayName),
            onChanged: (v) => _edited = v,
          ),
        FilledButton(
          onPressed: name.isLoading
              ? null
              : () {
                  final value = (_edited ?? name.value ?? '').trim();
                  _run(
                    () => ref
                        .read(profileProvider)
                        .setDisplayName(user.id, value),
                    l.savedDone,
                  );
                },
          child: Text(l.save),
        ),
        TextButton(
          onPressed: () => _run(
            () => ref.read(authProvider).sendPasswordReset(user.email),
            l.resetSent,
          ),
          child: Text(l.changePassword),
        ),
      ],
    );
  }
}
