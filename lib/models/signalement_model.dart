/// Un signalement : une annonce ou une personne jugée abusive.
/// Collection Firestore « signalements », lue par l'équipe CampusLost
/// depuis la console Firebase. L'application ne fait qu'en envoyer.
class Signalement {
  final String cible;   // "annonce" ou "personne"
  final String cibleId;
  final String motif;   // ex. : "Tentative d'arnaque"

  const Signalement({
    required this.cible,
    required this.cibleId,
    required this.motif,
  });
}
