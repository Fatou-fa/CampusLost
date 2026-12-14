import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/utilisateur_model.dart';
import '../repositories/auth_repository.dart';

// Les actions (connexion, inscription, déconnexion, profil) se font
// directement sur le repository, comme dans dakarconnect :
//   ref.read(authRepositoryProvider).signIn(email, motDePasse)
// Ce fichier ne fait que lire le profil de l'utilisateur connecté.

/// Profil de l'utilisateur connecté, en temps réel (null = personne).
final utilisateurProvider = StreamProvider<Utilisateur?>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchProfil(user);
});

/// Raccourci pour les écrans : le profil, ou null pendant le chargement
/// ou si personne n'est connecté.
///   final moi = ref.watch(authProvider);
final authProvider = Provider<Utilisateur?>(
  (ref) => ref.watch(utilisateurProvider).valueOrNull,
);
