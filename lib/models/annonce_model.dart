import 'package:cloud_firestore/cloud_firestore.dart';

/// Une annonce d'objet perdu ou trouvé (collection Firestore « annonces »).
class Annonce {
  final String id;         // id du document Firestore
  final String titre;
  final String description;
  final String type;       // "perdu" ou "trouve"
  final String statut;     // "active" ou "restitue"
  final String? photoUrl;  // image de l'app (assets/…), photo (data:image…) ou fichier local
  final String date;       // date choisie dans le formulaire, ex. : "17/11/2026"
  final String categorie;  // ex. : "Clés"
  final String lieu;       // ex. : "Resto U"
  final String auteurId;   // uid de l'auteur (champ « userId » dans Firestore)
  final String auteurNom;
  final String auteurTelephone; // pour appeler ou envoyer un SMS
  final DateTime? createdAt;    // date de publication (donnée par le serveur)

  const Annonce({
    required this.id,
    required this.titre,
    required this.description,
    required this.type,
    required this.statut,
    this.photoUrl,
    required this.date,
    required this.categorie,
    required this.lieu,
    required this.auteurId,
    required this.auteurNom,
    this.auteurTelephone = '',
    this.createdAt,
  });

  /// Vrai si l'objet a été perdu.
  bool get estPerdue => type == 'perdu';

  /// Vrai si l'objet a déjà été rendu à son propriétaire.
  bool get estRestituee => statut == 'restitue';

  /// Lecture d'un document Firestore (même principe que Incident.fromFirestore).
  factory Annonce.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final timestamp = d['createdAt'];
    return Annonce(
      id: doc.id,
      titre: (d['titre'] ?? '').toString(),
      description: (d['description'] ?? '').toString(),
      type: (d['type'] ?? 'trouve').toString(),
      statut: (d['statut'] ?? 'active').toString(),
      photoUrl: d['photoUrl']?.toString(),
      date: (d['date'] ?? '').toString(),
      categorie: (d['categorie'] ?? '').toString(),
      lieu: (d['lieu'] ?? '').toString(),
      auteurId: (d['userId'] ?? '').toString(),
      auteurNom: (d['auteurNom'] ?? '').toString(),
      auteurTelephone: (d['auteurTelephone'] ?? '').toString(),
      // Juste après l'envoi, le serveur n'a pas encore donné l'heure
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
    );
  }
}
