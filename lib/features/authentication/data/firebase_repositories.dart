import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  final _auth = FirebaseAuth.instance;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(id: u.uid, email: u.email ?? '', verified: u.emailVerified);

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code);
    }
  }

  @override
  AppUser? get currentUser => _map(_auth.currentUser);
  @override
  Stream<AppUser?> changes() => _auth.userChanges().map(_map);

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> register(String email, String password) => _guard(() async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _auth.currentUser?.sendEmailVerification();
  });

  @override
  Future<void> signInWithGoogle() =>
      _guard(() => _auth.signInWithProvider(GoogleAuthProvider()));

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> sendVerification() =>
      _guard(() async => _auth.currentUser?.sendEmailVerification());

  @override
  Future<bool> refreshVerification() => _guard(() async {
    await _auth.currentUser?.reload();
    final verified = _auth.currentUser?.emailVerified ?? false;
    // Refresh the token so security rules see the new claim.
    if (verified) await _auth.currentUser?.getIdToken(true);
    return verified;
  });

  @override
  Future<void> signOut() => _auth.signOut();
}

class FirestoreProfileRepository implements ProfileRepository {
  @override
  Future<String> displayName(String userId) async {
    final doc = await FirebaseFirestore.instance.doc('users/$userId').get();
    return doc.data()?['displayName'] as String? ?? '';
  }

  @override
  Future<void> setDisplayName(String userId, String name) => FirebaseFirestore
      .instance
      .doc('users/$userId')
      .update({'displayName': name});

  @override
  Future<void> ensure(AppUser user) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.id);
    if (!(await doc.get()).exists) {
      await doc.set({
        'email': user.email,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    // Lets others start a chat with this exact email. It cannot be listed.
    final lookup = FirebaseFirestore.instance
        .collection('userLookup')
        .doc(user.email.toLowerCase());
    if (!(await lookup.get()).exists) await lookup.set({'uid': user.id});
  }
}
