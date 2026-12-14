import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/annonce_model.dart';
import '../repositories/annonce_repository_firebase.dart';
import '../repositories/auth_repository.dart';

final annonceRepositoryFirebaseProvider = Provider<AnnonceRepositoryFirebase>(
  (_) => AnnonceRepositoryFirebase(
    FirebaseFirestore.instance,
    FirebaseAuth.instance,
  ),
);

// AsyncValue distingue les états chargement, données et erreur.
// Les règles demandent d'être connecté : sans utilisateur, liste vide.
final annoncesFirebaseProvider = StreamProvider<List<Annonce>>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  // Premier lancement : si la base est vide, watchAnnonces ajoute
  // les annonces d'exemple dès que le serveur répond.
  return ref.watch(annonceRepositoryFirebaseProvider).watchAnnonces();
});
