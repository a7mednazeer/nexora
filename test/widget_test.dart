import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/app/app.dart';
import 'package:nexora/features/authentication/domain/auth_repository.dart';
import 'package:nexora/features/productivity/domain/task.dart';
import 'package:nexora/features/communication/domain/chat.dart';
import 'package:nexora/features/entertainment/domain/movie.dart';
import 'package:nexora/features/discover/domain/article.dart';
import 'package:nexora/features/marketplace/domain/product.dart';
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
  @override
  Future<String> displayName(String userId) async => '';
  @override
  Future<void> setDisplayName(String userId, String name) async {}
  final saved = <String>[];
  @override
  Future<void> ensure(AppUser user) async => saved.add(user.id);
}

class FakeTasks implements TasksRepository {
  final items = <String, Task>{};
  final _events = StreamController<List<Task>>.broadcast();
  final projects = <Project>[];
  final _projectEvents = StreamController<List<Project>>.broadcast();
  @override
  Stream<List<Project>> watchProjects(String userId) async* {
    yield [...projects];
    yield* _projectEvents.stream;
  }

  @override
  Future<void> addProject(String userId, String name) async {
    projects.add(Project(id: 'p${projects.length}', name: name));
    _projectEvents.add([...projects]);
  }

  @override
  Future<void> deleteProject(String id) async {
    projects.removeWhere((p) => p.id == id);
    _projectEvents.add([...projects]);
  }

  @override
  Stream<List<Task>> watch(String userId) async* {
    yield items.values.toList();
    yield* _events.stream;
  }

  @override
  Future<void> save(String userId, Task task) async {
    final id = task.id.isEmpty ? '${items.length}' : task.id;
    items[id] = task.copyWith(id: id);
    _events.add(items.values.toList());
  }

  @override
  Future<void> delete(String id) async {
    items.remove(id);
    _events.add(items.values.toList());
  }
}

class FakeChat implements ChatRepository {
  final sent = <Message>[];
  final _events = StreamController<List<Message>>.broadcast();
  @override
  Stream<List<Conversation>> conversations(String userId) =>
      Stream.value(const []);
  @override
  Future<String?> createGroup(
    AppUser me,
    String name,
    List<String> emails,
  ) async => null;
  @override
  Future<String?> start(AppUser me, String email) async => 'u1_u2';
  @override
  Stream<List<Message>> messages(String id) async* {
    yield [...sent];
    yield* _events.stream;
  }

  @override
  Future<void> send(String id, String senderId, String text) async {
    sent.insert(0, Message(id: '1', senderId: senderId, text: text));
    _events.add([...sent]);
  }
}

class FakeMovies implements MovieRepository {
  final saved = <Movie>[];
  final _events = StreamController<List<Movie>>.broadcast();
  @override
  bool get configured => true;
  @override
  Future<MovieDetails> details(int id, String language) async =>
      const MovieDetails();
  @override
  Future<List<Movie>> find(String query, String language) async => const [
    Movie(id: 1, title: 'Arrival'),
  ];
  @override
  Stream<List<Movie>> watchlist(String userId) async* {
    yield [...saved];
    yield* _events.stream;
  }

  @override
  Future<void> setSaved(String userId, Movie movie, bool value) async {
    value ? saved.add(movie) : saved.removeWhere((m) => m.id == movie.id);
    _events.add([...saved]);
  }
}

class FakeNews implements NewsRepository {
  final saved = <Article>[];
  final _events = StreamController<List<Article>>.broadcast();
  @override
  bool get configured => true;
  @override
  Future<List<Article>> find(String q, String category, String lang) async =>
      const [Article(title: 'Launch', url: 'https://example.com/a')];
  @override
  Stream<List<Article>> bookmarks(String userId) async* {
    yield [...saved];
    yield* _events.stream;
  }

  @override
  Future<void> setSaved(String userId, Article article, bool value) async {
    value ? saved.add(article) : saved.clear();
    _events.add([...saved]);
  }
}

class FakeMarket implements MarketRepository {
  final cartItems = <String, int>{};
  final _events = StreamController<Map<String, int>>.broadcast();
  @override
  Stream<List<Product>> products() => Stream.value(const [
    Product(id: 'p1', name: 'Laptop', priceMinor: 100000, stock: 2),
  ]);
  @override
  Stream<Map<String, int>> cart(String userId) async* {
    yield {...cartItems};
    yield* _events.stream;
  }

  @override
  Stream<Set<String>> wishlist(String userId) => Stream.value({});
  @override
  Future<void> setQuantity(String userId, String id, int quantity) async {
    cartItems[id] = quantity;
    _events.add({...cartItems});
  }

  @override
  Future<void> setWished(String userId, String id, bool wished) async {}
}

void main() {
  testWidgets('switches to RTL and remembers onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final profiles = FakeProfiles();
    final tasks = FakeTasks();
    final chat = FakeChat();
    final movies = FakeMovies();
    final news = FakeNews();
    final market = FakeMarket();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          authProvider.overrideWithValue(FakeAuth()),
          profileProvider.overrideWithValue(profiles),
          tasksRepositoryProvider.overrideWithValue(tasks),
          chatProvider.overrideWithValue(chat),
          moviesProvider.overrideWithValue(movies),
          newsProvider.overrideWithValue(news),
          marketProvider.overrideWithValue(market),
        ],
        child: const NexoraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text('تخطي'))),
      TextDirection.rtl,
    );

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
    await tester.tap(find.byIcon(Icons.add_shopping_cart));
    await tester.pumpAndSettle();
    expect(market.cartItems['p1'], 1);

    // Create a task, then complete it.
    await tester.tap(find.widgetWithText(NavigationDestination, 'المهام'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Ship it');
    await tester.ensureVisible(find.text('حفظ'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tasks.items.values.single.status, TaskStatus.completed);

    // Create a project.
    await tester.tap(find.text('المشاريع'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'NEXORA');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(tasks.projects.single.name, 'NEXORA');

    // Save a movie to the watchlist.
    await tester.tap(find.widgetWithText(NavigationDestination, 'استكشف'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'الأفلام'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pumpAndSettle();
    expect(movies.saved.single.title, 'Arrival');

    // Bookmark an article.
    await tester.tap(find.widgetWithText(Tab, 'الأخبار'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pumpAndSettle();
    expect(news.saved.single.title, 'Launch');

    // Start a chat and send a message.
    await tester.tap(find.byTooltip('التواصل'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'b@c.com');
    await tester.tap(find.text('بدء'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'مرحبا');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(chat.sent.single.text, 'مرحبا');
    expect(prefs.getBool('onboarded'), isTrue);
  });
}
