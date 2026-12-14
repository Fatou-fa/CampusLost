import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/message_repository_firebase.dart';

final messageRepositoryFirebaseProvider = Provider<MessageRepositoryFirebase>(
  (_) => MessageRepositoryFirebase(
    FirebaseFirestore.instance,
    FirebaseAuth.instance,
  ),
);

// AsyncValue distingue les états chargement, données et erreur.
final conversationsFirebaseProvider = StreamProvider<List<Conversation>>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(messageRepositoryFirebaseProvider).watchConversations(user.uid);
});
