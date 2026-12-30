import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_repository.dart';
import 'auth_action.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> with AuthAction {
  final _form = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final auth = ref.read(authProvider);
    final email = _email.text.trim();
    run(
      () => _registering
          ? auth.register(email, _password.text)
          : auth.signIn(email, _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  const BrandMark(size: 72),
                  const SizedBox(height: 24),
                  TextFormField(
                    key: _emailKey,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(labelText: l.email),
                    validator: (v) =>
                        (v ?? '').trim().contains('@') ? null : l.errEmail,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: l.password),
                    validator: (v) =>
                        (v ?? '').isEmpty || (_registering && v!.length < 8)
                        ? l.errPassword
                        : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(_registering ? l.createAccount : l.signIn),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => run(ref.read(authProvider).signInWithGoogle),
                    child: Text(l.google),
                  ),
                  if (!_registering)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              if (!_emailKey.currentState!.validate()) return;
                              run(() async {
                                await ref
                                    .read(authProvider)
                                    .sendPasswordReset(_email.text.trim());
                                if (mounted) say(l.resetSent);
                              });
                            },
                      child: Text(l.forgot),
                    ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _registering = !_registering),
                    child: Text(_registering ? l.haveAccount : l.noAccount),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
