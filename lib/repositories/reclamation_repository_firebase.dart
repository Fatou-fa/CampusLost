import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/annonce_model.dart';
import '../models/reclamation_model.dart';

// Un repository isole le SDK Firebase de la présentation.
// Collection « reclamations ». Le champ « participants » (demandeur +
// propriétaire) sert à la requête et aux règles de sécurité : le détail
// secret n'est visible que par ces deux personnes.
class ReclamationRepositoryFirebase {
  ReclamationRepositoryFirebase(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _reclamations =>
      _db.collection('reclamations');

  /// Les réclamations où j'interviens (envoyées ou reçues), en temps réel,
  /// de la plus ancienne à la plus récente.
  Stream<List<Reclamation>> watchReclamations(String uid) => _reclamations
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((snapshot) {
        final liste = snapshot.docs.map(Reclamation.fromFirestore).toList();
        // Tri ici plutôt qu'avec orderBy : évite de créer un index Firestore
        liste.sort((a, b) => a.date.compareTo(b.date));
        return liste;
      });

  /// Envoie une demande « cet objet est à moi ».
  Future<void> addReclamation({
    required Annonce annonce,
    required String demandeurNom,
    required String demandeurTelephone,
    required String message,
    required String detail,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    await _reclamations.doc().set({
      'message': message.trim(),
      'detail': detail.trim(),
      'statut': 'en_attente',
      'annonceId': annonce.id,
      'annonceTitre': annonce.titre,
      'proprietaireId': annonce.auteurId,
      'userId': user.uid,
      'demandeurNom': demandeurNom,
      'demandeurTelephone': demandeurTelephone,
      'participants': [user.uid, annonce.auteurId],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Accepte une demande : en une seule fois (batch), la demande est
  /// acceptée, les [autresEnAttente] sont refusées et l'annonce passe
  /// dans « Terminées ».
  Future<void> acceptReclamation(
      Reclamation choisie, List<String> autresEnAttente) async {
    final lot = _db.batch();
    lot.update(_reclamations.doc(choisie.id), {'statut': 'acceptee'});
    for (final id in autresEnAttente) {
      lot.update(_reclamations.doc(id), {'statut': 'refusee'});
    }
    lot.update(_db.collection('annonces').doc(choisie.annonceId),
        {'statut': 'restitue'});
    await lot.commit();
  }

  Future<void> refuseReclamation(String reclamationId) =>
      _reclamations.doc(reclamationId).update({'statut': 'refusee'});

  /// Supprime les demandes d'une annonce supprimée.
  Future<void> deleteReclamations(List<String> ids) async {
    if (ids.isEmpty) return;
    final lot = _db.batch();
    for (final id in ids) {
      lot.delete(_reclamations.doc(id));
    }
    await lot.commit();
  }
}
