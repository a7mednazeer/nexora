import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/app/app.dart';
import 'package:nexora/features/authentication/domain/auth_repository.dart';
import 'package:nexora/core/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAuth implements AuthRepository {
  final _events = StreamController<AppUser?>.broadcast();
  @override
  AppUser? currentUser;
  @override
  Stream<AppUser?> changes() => _events.stream;
  @override
  Future<void> signIn(String email, String password) async {
    currentUser = AppUser(id: 'u1', email: email, verified: true);
    _events.add(currentUser);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeProfiles implements ProfileRepository {
  final saved = <String>[];
  @override
  Future<void> ensure(AppUser user) async => saved.add(user.id);
}

void main() {
  testWidgets('switches to RTL and remembers onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final profiles = FakeProfiles();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        authProvider.overrideWithValue(FakeAuth()),
        profileProvider.overrideWithValue(profiles),
      ],
      child: const NexoraApp(),
    ));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.text('تخطي'))),
        TextDirection.rtl);

    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(profiles.saved, ['u1']);

    // Arabic search jumps to the matching module.
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'المتجر');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    expect(prefs.getBool('onboarded'), isTrue);
  });
}
