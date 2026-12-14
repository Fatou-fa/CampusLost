import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/utilisateur_model.dart';

// Rôle : encapsuler Firebase Auth. L'interface ne manipule pas le SDK.
// (Même organisation que l'AuthRepository de dakarconnect.)
// En plus de Firebase Auth, CampusLost enregistre le profil de l'étudiant
// (nom, prénom, téléphone) dans Firestore : collection « utilisateurs ».
class AuthRepository {
  AuthRepository(this._auth, this._db);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Compte de démonstration : créé automatiquement à la première connexion.
  static const emailDemo = 'demo@ugb.edu.sn';
  static const motDePasseDemo = 'campus123';

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  CollectionReference<Map<String, dynamic>> get _profils =>
      _db.collection('utilisateurs');

  /// Inscription : compte Firebase Auth + profil Firestore.
  Future<void> signUp({
    required String email,
    required String password,
    required String prenom,
    required String nom,
    required String telephone,
  }) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final user = result.user;
    if (user == null) throw StateError('Inscription sans utilisateur.');
    await user.updateDisplayName('${prenom.trim()} ${nom.trim()}'.trim());
    await _profils.doc(user.uid).set({
      'prenom': prenom.trim(),
      'nom': nom.trim(),
      'email': email.trim().toLowerCase(),
      'telephone': telephone.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signIn(String email, String password) async {
    final saisi = email.trim().toLowerCase();
    try {
      await _auth.signInWithEmailAndPassword(email: saisi, password: password);
    } on FirebaseAuthException {
      // Première utilisation du compte de démonstration : on le crée
      if (saisi == emailDemo && password == motDePasseDemo) {
        await signUp(
          email: emailDemo,
          password: motDePasseDemo,
          prenom: 'Étudiant',
          nom: 'Démo',
          telephone: '770000000',
        );
        return;
      }
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Profil de l'utilisateur, en temps réel.
  /// Si le document n'existe pas encore, on utilise les infos de Firebase Auth.
  Stream<Utilisateur> watchProfil(User user) {
    return _profils.doc(user.uid).snapshots().map((doc) {
      if (doc.exists) return Utilisateur.fromFirestore(doc);
      // Pas de profil (compte créé avant la publication des règles) :
      // prénom tiré du nom affiché, sinon du début de l'e-mail
      final nomAffiche = (user.displayName ?? '').trim().isNotEmpty
          ? user.displayName!.trim()
          : (user.email ?? '').split('@').first;
      final morceaux = nomAffiche.split(' ');
      return Utilisateur(
        id: user.uid,
        prenom: morceaux.first,
        nom: morceaux.length > 1 ? morceaux.sublist(1).join(' ') : '',
        email: user.email ?? '',
        telephone: '',
      );
    });
  }

  /// Modifie le prénom, le nom et le téléphone de l'utilisateur connecté.
  Future<void> updateProfil({
    required String prenom,
    required String nom,
    required String telephone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    // merge : les autres champs du document (email, createdAt) sont gardés
    await _profils.doc(user.uid).set({
      'prenom': prenom.trim(),
      'nom': nom.trim(),
      'telephone': telephone.trim(),
      'email': user.email ?? '',
    }, SetOptions(merge: true));
    await user.updateDisplayName('${prenom.trim()} ${nom.trim()}'.trim());
  }

  /// Traduit une erreur Firebase en phrase simple pour l'utilisateur.
  static String messageErreur(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Adresse e-mail invalide';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email ou mot de passe incorrect';
        case 'email-already-in-use':
          return 'Un compte existe déjà avec cet e-mail';
        case 'weak-password':
          return 'Mot de passe trop faible (6 caractères minimum)';
        case 'network-request-failed':
          return 'Pas de connexion Internet';
        case 'too-many-requests':
          return 'Trop de tentatives : réessayez dans quelques minutes';
        case 'operation-not-allowed':
          return 'Connexion par e-mail non activée dans la console Firebase';
      }
      return e.message ?? e.code;
    }
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Accès refusé : les règles Firestore ne sont pas publiées';
    }
    if (e is StateError) return e.message;
    return e.toString();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance),
);

// Utilisateur Firebase connecté (null = personne), en temps réel.
final authUserProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);
