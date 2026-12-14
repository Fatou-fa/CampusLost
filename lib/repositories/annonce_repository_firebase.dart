import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../models/annonce_model.dart';

// Un repository isole le SDK Firebase de la présentation.
// (Même organisation que IncidentRepositoryFirebase de dakarconnect.)
//
// Photos : Firebase Storage demande maintenant un compte payant (Blaze).
// Pour rester gratuit, la photo, déjà réduite par image_picker, est rangée
// dans l'annonce sous forme de texte base64 (« data:image/jpeg;base64,… »).
// Un document Firestore peut faire 1 Mo au maximum.
class AnnonceRepositoryFirebase {
  AnnonceRepositoryFirebase(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _annonces =>
      _db.collection('annonces');

  /// Vrai pendant l'ajout des annonces d'exemple.
  bool _exemplesEnCours = false;

  /// Toutes les annonces, en temps réel, les plus récentes d'abord.
  /// Pas de orderBy('createdAt') : Firestore exclurait les documents qui
  /// n'ont pas ce champ. On trie donc ici, dans l'application.
  Stream<List<Annonce>> watchAnnonces() => _annonces
      .snapshots()
      .map((snapshot) {
        // Base vide confirmée par le serveur (et pas seulement par le cache
        // du téléphone, qui est vide tant qu'on est hors ligne) :
        // on ajoute les annonces d'exemple, sans attendre.
        if (snapshot.docs.isEmpty && !snapshot.metadata.isFromCache) {
          addExemplesSiVide().ignore();
        }
        final liste = snapshot.docs.map(Annonce.fromFirestore).toList();
        liste.sort((a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)));
        return liste;
      });

  /// Publie une nouvelle annonce au nom de l'utilisateur connecté.
  /// [photo] : image de l'app (assets/…) ou chemin d'une photo du téléphone.
  Future<void> addAnnonce({
    required String titre,
    required String description,
    required String type,
    required String date,
    required String categorie,
    required String lieu,
    required String auteurNom,
    required String auteurTelephone,
    String? photo,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    final reference = _annonces.doc();
    await reference.set({
      'titre': titre.trim(),
      'description': description.trim(),
      'type': type,
      'statut': 'active',
      'date': date.trim(),
      'categorie': categorie,
      'lieu': lieu.trim(),
      'photoUrl': await _photoEnvoyable(photo),
      'userId': user.uid,
      'auteurNom': auteurNom,
      'auteurTelephone': auteurTelephone,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Modifie une annonce existante (seul son auteur peut le faire).
  Future<void> updateAnnonce({
    required String annonceId,
    required String titre,
    required String description,
    required String date,
    required String categorie,
    required String lieu,
    String? photo,
  }) async {
    await _verifierAuteur(annonceId);
    await _annonces.doc(annonceId).update({
      'titre': titre.trim(),
      'description': description.trim(),
      'date': date.trim(),
      'categorie': categorie,
      'lieu': lieu.trim(),
      'photoUrl': await _photoEnvoyable(photo),
    });
  }

  /// L'objet a été rendu : l'annonce passe dans « Terminées ».
  Future<void> markAsRestituee(String annonceId) async {
    await _verifierAuteur(annonceId);
    await _annonces.doc(annonceId).update({'statut': 'restitue'});
  }

  Future<void> deleteAnnonce(String annonceId) async {
    await _verifierAuteur(annonceId);
    await _annonces.doc(annonceId).delete();
  }

  /// Base vide (premier lancement) : quelques annonces d'exemple pour que
  /// l'accueil ne soit pas vide pendant la démonstration.
  Future<void> addExemplesSiVide() async {
    if (_auth.currentUser == null || _exemplesEnCours) return;
    _exemplesEnCours = true; // évite d'ajouter les exemples deux fois
    try {
      // Source.server : on demande au serveur, pas au cache du téléphone
      final premier =
          await _annonces.limit(1).get(const GetOptions(source: Source.server));
      if (premier.docs.isNotEmpty) return;

      final lot = _db.batch(); // plusieurs écritures envoyées en une seule fois
      for (final e in _exemples) {
        lot.set(_annonces.doc(), {
          ...e,
          'statut': 'active',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await lot.commit();
    } finally {
      _exemplesEnCours = false; // en cas d'échec, on pourra réessayer
    }
  }

  // ---------------------------------------------------------------------

  /// Les règles Firestore vérifient également la propriété du document.
  Future<void> _verifierAuteur(String annonceId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Connexion obligatoire.');
    final snapshot = await _annonces.doc(annonceId).get();
    if (!snapshot.exists || snapshot.data()?['userId'] != user.uid) {
      throw StateError('Annonce introuvable ou accès refusé.');
    }
  }

  /// Photo du téléphone → texte base64. Les images de l'app (assets/…) et
  /// les photos déjà enregistrées (data:…) restent telles quelles.
  Future<String?> _photoEnvoyable(String? photo) async {
    if (photo == null ||
        photo.isEmpty ||
        photo.startsWith('assets/') ||
        photo.startsWith('data:')) {
      return photo;
    }
    final bytes = await XFile(photo).readAsBytes();
    // 700 Ko maximum, pour rester sous la limite de 1 Mo par document
    if (bytes.isEmpty || bytes.length > 700 * 1024) {
      throw StateError('Photo vide ou trop lourde : choisissez-en une autre.');
    }
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  /// Annonces d'exemple (auteurs fictifs : userId commençant par « exemple- »).
  static const _exemples = [
    {
      'titre': "Carte d'étudiant",
      'description':
          "Carte d'étudiant UGB au nom d'Awa Ndiaye, oubliée sur une table du 1er étage.",
      'type': 'perdu',
      'photoUrl': 'assets/images/objets/carte.png',
      'date': 'Il y a 2 h',
      'categorie': 'Papiers',
      'lieu': 'Bibliothèque universitaire',
      'userId': 'exemple-201',
      'auteurNom': 'Awa N.',
      'auteurTelephone': '771234567',
    },
    {
      'titre': 'Trousseau de clés',
      'description': "Deux clés sur un anneau argenté, dont une dorée. Trouvées "
          "sur une table près de l'entrée du Resto U, à l'heure du déjeuner.",
      'type': 'trouve',
      'photoUrl': 'assets/images/objets/cles.png',
      'date': 'Hier, 12 h 30',
      'categorie': 'Clés',
      'lieu': 'Resto U',
      'userId': 'exemple-202',
      'auteurNom': 'Moussa D.',
      'auteurTelephone': '781234567',
    },
    {
      'titre': 'Smartphone bleu',
      'description': 'Smartphone à coque bleue, écran légèrement fissuré en bas à droite.',
      'type': 'perdu',
      'photoUrl': 'assets/images/objets/telephone.png',
      'date': 'Lundi',
      'categorie': 'Téléphones',
      'lieu': 'Amphithéâtre A',
      'userId': 'exemple-203',
      'auteurNom': 'Ibrahima S.',
      'auteurTelephone': '761234567',
    },
    {
      'titre': 'Lunettes de vue',
      'description': 'Lunettes à monture noire dans un étui gris, laissées près du poste 12.',
      'type': 'trouve',
      'photoUrl': 'assets/images/objets/lunettes.png',
      'date': 'Lundi',
      'categorie': 'Lunettes',
      'lieu': 'Salle informatique',
      'userId': 'exemple-202',
      'auteurNom': 'Moussa D.',
      'auteurTelephone': '781234567',
    },
    {
      'titre': 'Portefeuille marron',
      'description': 'Portefeuille en cuir marron, trouvé sur les gradins. '
          'Contenu à décrire pour le récupérer.',
      'type': 'trouve',
      'photoUrl': 'assets/images/objets/portefeuille.png',
      'date': 'Dimanche',
      'categorie': 'Portefeuilles',
      'lieu': 'Terrain de sport',
      'userId': 'exemple-204',
      'auteurNom': 'Khady F.',
      'auteurTelephone': '701234567',
    },
  ];
}
