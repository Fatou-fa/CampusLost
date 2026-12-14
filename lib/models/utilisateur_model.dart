import 'package:cloud_firestore/cloud_firestore.dart';

/// Un utilisateur de CampusLost.
///
/// Le mot de passe n'est pas stocké ici : c'est Firebase Auth qui le garde.
/// Le profil (nom, prénom, téléphone) est enregistré dans Firestore :
/// collection « utilisateurs », document nommé avec l'uid.
class Utilisateur {
  final String id; // uid donné par Firebase Auth
  final String nom;
  final String prenom;
  final String email;
  final String telephone; // texte, pour garder le +221

  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.telephone,
  });

  /// Lecture d'un document Firestore (même principe que Incident.fromFirestore).
  factory Utilisateur.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Utilisateur(
      id: doc.id,
      nom: (d['nom'] ?? '').toString(),
      prenom: (d['prenom'] ?? '').toString(),
      email: (d['email'] ?? '').toString(),
      telephone: (d['telephone'] ?? '').toString(),
    );
  }
}
