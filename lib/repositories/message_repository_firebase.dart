import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/message_model.dart';
import '../models/signalement_model.dart';

// Un repository isole le SDK Firebase de la présentation.
// Collections « conversations » et « signalements ».
class MessageRepositoryFirebase {
  MessageRepositoryFirebase(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

  /// Mes conversations, en temps réel : un message de l'autre personne
  /// apparaît tout seul, sans recharger.
  Stream<List<Conversation>> watchConversations(String uid) => _conversations
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Conversation.fromFirestore).toList());

  /// Ouvre (ou crée) la conversation et retourne son id tout de suite.
  /// L'id est fabriqué avec l'annonce et le visiteur : deux appuis sur
  /// « Écrire » ouvrent toujours la même conversation.
  String openConversation({
    required String annonceId,
    required String annonceTitre,
    String? annoncePhoto,
    required String proprietaireId,
    required String proprietaireNom,
    required String proprietaireTelephone,
    required String visiteurId,
    required String visiteurNom,
    required String visiteurTelephone,
  }) {
    final id = '${annonceId}_$visiteurId';
    // merge : si la conversation existe déjà, ses messages sont gardés.
    // On n'attend pas la fin (pas de await) : le cache de Firestore
    // l'affiche aussitôt.
    _conversations.doc(id).set({
      'annonceId': annonceId,
      'annonceTitre': annonceTitre,
      // Une photo prise au téléphone est lourde : on ne la recopie pas ici
      'annoncePhoto':
          (annoncePhoto ?? '').startsWith('assets/') ? annoncePhoto : null,
      'proprietaireId': proprietaireId,
      'proprietaireNom': proprietaireNom,
      'proprietaireTelephone': proprietaireTelephone,
      'visiteurId': visiteurId,
      'visiteurNom': visiteurNom,
      'visiteurTelephone': visiteurTelephone,
      'participants': [proprietaireId, visiteurId],
    }, SetOptions(merge: true));
    return id;
  }

  /// Ajoute un message à la fin de la conversation (arrayUnion : sans
  /// relire la conversation, donc sans écraser un message arrivé entre-temps).
  Future<void> sendMessage(String conversationId, String texte) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    final heure = DateTime.now();
    final message = Message(
      id: '${heure.millisecondsSinceEpoch}_${user.uid}',
      auteurId: user.uid,
      texte: texte.trim(),
      heure: heure,
    );
    await _conversations.doc(conversationId).update({
      'messages': FieldValue.arrayUnion([message.toMap()]),
    });
  }

  /// Marque comme lus les messages reçus par l'utilisateur connecté.
  Future<void> markAsRead(Conversation conversation) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || conversation.nonLus(uid) == 0) return;
    final lus = [
      for (final m in conversation.messages)
        m.auteurId == uid
            ? m.toMap()
            : Message(id: m.id, auteurId: m.auteurId, texte: m.texte, heure: m.heure, lu: true)
                .toMap(),
    ];
    await _conversations.doc(conversation.id).update({'messages': lus});
  }

  /// Bloque la conversation : plus personne ne peut y écrire.
  Future<void> blockConversation(String conversationId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    await _conversations.doc(conversationId).update({'bloqueePar': user.uid});
  }

  Future<void> unblockConversation(String conversationId) =>
      _conversations.doc(conversationId).update({'bloqueePar': null});

  /// Envoie un signalement à l'équipe CampusLost.
  Future<void> addSignalement(Signalement s) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    await _db.collection('signalements').add({
      'cible': s.cible,
      'cibleId': s.cibleId,
      'motif': s.motif,
      'userId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
