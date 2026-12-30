import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/communication/presentation/chat_screens.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../../features/authentication/presentation/login_screen.dart';
import '../../features/authentication/presentation/verify_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/secondary_screens.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authProvider);
  final profiles = ref.watch(profileProvider);
  final refresh = ValueNotifier(0);

  Future<void> ensureProfile(AppUser? user) async {
    if (user == null || !user.verified) return;
    try {
      await profiles.ensure(user);
    } catch (e) {
      debugPrint('Profile sync failed: $e'); // retried on next auth event
    }
  }

  final sub = auth.changes().listen((user) {
    refresh.value++;
    unawaited(ensureProfile(user));
  });

  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) {
      final path = state.matchedLocation;
      if (path == '/' || path == '/onboarding') return null;
      final user = auth.currentUser;
      if (user == null) return path == '/login' ? null : '/login';
      if (!user.verified) return path == '/verify' ? null : '/verify';
      return path.startsWith('/home') ? null : '/home';
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/verify', builder: (_, __) => const VerifyScreen()),
      GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeScreen(),
        routes: [
          GoRoute(path: 'search', builder: (_, __) => const SearchScreen()),
          GoRoute(
            path: 'notifications',
            builder: (_, __) => const NotificationsScreen(),
          ),
          GoRoute(
            path: 'connect',
            builder: (_, __) => const ConnectScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    ChatScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    sub.cancel();
    router.dispose();
    refresh.dispose();
  });
  return router;
});
