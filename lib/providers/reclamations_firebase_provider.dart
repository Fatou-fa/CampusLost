import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reclamation_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/reclamation_repository_firebase.dart';

final reclamationRepositoryFirebaseProvider =
    Provider<ReclamationRepositoryFirebase>(
  (_) => ReclamationRepositoryFirebase(
    FirebaseFirestore.instance,
    FirebaseAuth.instance,
  ),
);

// AsyncValue distingue les états chargement, données et erreur.
final reclamationsFirebaseProvider = StreamProvider<List<Reclamation>>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(reclamationRepositoryFirebaseProvider).watchReclamations(user.uid);
});
