import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/authentication/data/firebase_repositories.dart';
import 'features/authentication/domain/auth_repository.dart';
import 'features/productivity/data/firestore_tasks.dart';
import 'features/productivity/domain/task.dart';
import 'features/communication/data/firestore_chat.dart';
import 'features/communication/domain/chat.dart';
import 'features/entertainment/data/movie_repository_impl.dart';
import 'features/entertainment/domain/movie.dart';
import 'features/discover/data/news_repository_impl.dart';
import 'features/discover/domain/article.dart';
import 'features/marketplace/data/firestore_market.dart';
import 'features/marketplace/domain/product.dart';
import 'firebase_options.dart';
import 'core/services/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        authProvider.overrideWithValue(FirebaseAuthRepository()),
        profileProvider.overrideWithValue(FirestoreProfileRepository()),
        tasksRepositoryProvider.overrideWithValue(FirestoreTasks()),
        chatProvider.overrideWithValue(FirestoreChat()),
        moviesProvider.overrideWithValue(TmdbFirestoreMovies()),
        newsProvider.overrideWithValue(GNewsFirestoreNews()),
        marketProvider.overrideWithValue(FirestoreMarket()),
      ],
      child: const NexoraApp(),
    ),
  );
}
