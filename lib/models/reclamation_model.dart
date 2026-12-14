import 'package:cloud_firestore/cloud_firestore.dart';

/// Une réclamation (« demande ») : une personne affirme qu'un objet trouvé
/// lui appartient. Collection Firestore « reclamations ».
class Reclamation {
  final String id;
  final String message;        // message libre du demandeur
  final String detail;         // détail que seul le propriétaire peut connaître
  final String statut;         // "en_attente", "acceptee" ou "refusee"
  final String annonceId;
  final String annonceTitre;
  final String proprietaireId; // auteur de l'annonce (celui qui répond)
  final String demandeurId;    // la personne qui réclame (champ « userId »)
  final String demandeurNom;
  final String demandeurTelephone;
  final DateTime date;         // date d'envoi (champ « createdAt »)

  const Reclamation({
    required this.id,
    required this.message,
    this.detail = '',
    required this.statut,
    required this.annonceId,
    required this.annonceTitre,
    required this.proprietaireId,
    required this.demandeurId,
    required this.demandeurNom,
    this.demandeurTelephone = '',
    required this.date,
  });

  /// Vrai si le trouveur n'a pas encore répondu.
  bool get estEnAttente => statut == 'en_attente';
  bool get estAcceptee => statut == 'acceptee';
  bool get estRefusee => statut == 'refusee';

  /// Date lisible pour l'écran, ex. : « 24/11 à 09 h 47 ».
  String get dateTexte {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(date.day)}/${deux(date.month)} à ${deux(date.hour)} h ${deux(date.minute)}';
  }

  factory Reclamation.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final timestamp = d['createdAt'];
    return Reclamation(
      id: doc.id,
      message: (d['message'] ?? '').toString(),
      detail: (d['detail'] ?? '').toString(),
      statut: (d['statut'] ?? 'en_attente').toString(),
      annonceId: (d['annonceId'] ?? '').toString(),
      annonceTitre: (d['annonceTitre'] ?? '').toString(),
      proprietaireId: (d['proprietaireId'] ?? '').toString(),
      demandeurId: (d['userId'] ?? '').toString(),
      demandeurNom: (d['demandeurNom'] ?? '').toString(),
      demandeurTelephone: (d['demandeurTelephone'] ?? '').toString(),
      date: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
    );
  }
}
