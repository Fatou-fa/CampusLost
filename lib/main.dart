import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/routes.dart';
import 'firebase_options.dart'; // Généré UNIQUEMENT par flutterfire configure.
import 'theme/couleurs.dart';

// Point d'entrée : les services natifs doivent être prêts avant Firebase.
// (Même démarrage que dakarconnect.)
// La session est retenue par Firebase Auth : si l'étudiant est déjà
// connecté, le routeur l'envoie directement sur l'accueil.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: CampusLostApp()));
}

/// Racine de l'application CampusLost.
/// La configuration du routeur est détenue par Riverpod.
class CampusLostApp extends ConsumerWidget {
  const CampusLostApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'CampusLost',
      debugShowCheckedModeBanner: false, // retire le bandeau « DEBUG »
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Couleurs.marron),
        useMaterial3: true,
        // Messages flottants, au-dessus de la barre du bas
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
        // Transitions « iOS » sur tous les téléphones : l'écran glisse depuis
        // la droite, et on peut revenir en arrière en faisant glisser son doigt
        // du bord gauche vers la droite (en plus des boutons de retour).
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      // go_router gère toute la navigation
      routerConfig: ref.watch(routerProvider),
    );
  }
}
