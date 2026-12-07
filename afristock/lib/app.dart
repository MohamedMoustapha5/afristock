import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/api_client.dart';
import 'core/langue.dart';
import 'core/theme.dart';
import 'features/abonnement/abonnement_models.dart';
import 'features/abonnement/abonnement_page.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_page.dart';
import 'features/auth/mot_de_passe_oublie_page.dart';
import 'features/auth/register_page.dart';
import 'features/clients/client_fiche_page.dart';
import 'features/clients/clients_page.dart';
import 'features/equipe/equipe_page.dart';
import 'features/journal/journal_page.dart';
import 'features/home/app_shell.dart';
import 'features/parametres/parametres_page.dart';
import 'features/reglages/reglages_page.dart';
import 'features/home/home_page.dart';
import 'features/stock/categories_page.dart';
import 'features/stock/produit_detail_page.dart';
import 'features/stock/produit_form_page.dart';
import 'features/stock/produits_page.dart';
import 'features/hors_ligne/synchronisation_page.dart';
import 'features/notifications/notifications_page.dart';
import 'features/rapports/rapports_models.dart' show TypeRapport;
import 'features/rapports/rapports_page.dart';
import 'features/stock/stock_providers.dart';
import 'features/ventes/caisse_page.dart';
import 'features/ventes/encaissement_page.dart';
import 'features/ventes/vente_detail_page.dart';
import 'features/ventes/ventes_page.dart';

/// Le routeur écoute l'état d'authentification et redirige en conséquence.
final routerProvider = Provider<GoRouter>((ref) {
  final changement = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, suivant) {
    // Déconnexion : on oublie les filtres de l'utilisateur précédent.
    if (suivant.hasValue && suivant.value == null) ref.invalidate(filtreProduitsProvider);
    changement.value++;
  });
  ref.onDispose(changement.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: changement,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final chemin = state.matchedLocation;

      if (auth.isLoading && !auth.hasValue) return chemin == '/chargement' ? null : '/chargement';
      if (auth.hasError && !auth.hasValue) return chemin == '/erreur' ? null : '/erreur';

      final connecte = auth.valueOrNull != null;
      // Abonnement expiré : la page de paiement s'ouvre sans session, avec les informations jointes au refus de connexion.
      // Sans elles (page rechargée dans le navigateur), on repart de la connexion.
      if (chemin == '/abonnement-expire') {
        if (connecte) return '/abonnement';
        return state.extra is InfosAbonnement || state.extra is RenouvellementAbonnement ? null : '/connexion';
      }
      final publique = chemin == '/connexion' || chemin == '/inscription' || chemin == '/mot-de-passe-oublie';

      if (!connecte) return publique ? null : '/connexion';
      return publique || chemin == '/chargement' || chemin == '/erreur' ? '/' : null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Consumer(builder: (context, ref, _) {
                final session = ref.watch(authControllerProvider).valueOrNull;
                return session == null ? const SizedBox.shrink() : HomePage(session: session);
              }),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/produits', builder: (_, _) => const ProduitsPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/reglages', builder: (_, _) => const ReglagesPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/ventes', builder: (_, _) => const VentesPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/clients', builder: (_, _) => const ClientsPage()),
          ]),
        ],
      ),
      GoRoute(
        path: '/clients/:id',
        builder: (_, state) => ClientFichePage(id: int.parse(state.pathParameters['id']!)),
      ),
      // Parcours de vente et détail (au-dessus de la barre de navigation). `nouvelle` et `encaisser` avant `:id`.
      GoRoute(path: '/ventes/nouvelle', builder: (_, _) => const CaissePage()),
      GoRoute(path: '/ventes/encaisser', builder: (_, state) => EncaissementPage(modeInitial: state.extra as String?)),
      GoRoute(
        path: '/ventes/:id',
        builder: (_, state) => VenteDetailPage(
          id: int.parse(state.pathParameters['id']!),
          nouvelle: state.uri.queryParameters['nouvelle'] == '1',
        ),
      ),
      GoRoute(
        path: '/rapports',
        builder: (_, state) => RapportsPage(
          initial: TypeRapport.values.where((t) => t.code == state.uri.queryParameters['onglet']).firstOrNull,
        ),
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsPage()),
      GoRoute(path: '/synchronisation', builder: (_, _) => const SynchronisationPage()),
      GoRoute(path: '/equipe', builder: (_, _) => const EquipePage()),
      GoRoute(path: '/journal', builder: (_, _) => const JournalPage()),
      GoRoute(path: '/parametres', builder: (_, _) => const ParametresPage()),
      GoRoute(path: '/abonnement', builder: (_, _) => const AbonnementPage()),
      GoRoute(
        path: '/abonnement-expire',
        builder: (_, state) {
          final extra = state.extra;
          if (extra is RenouvellementAbonnement) {
            return AbonnementPage(infosExpire: extra.infos, jetonRenouvellement: extra.jeton);
          }
          return AbonnementPage(infosExpire: extra as InfosAbonnement?);
        },
      ),
      // Écrans plein écran (au-dessus de la barre de navigation). `nouveau` avant `:id`.
      GoRoute(path: '/produits/nouveau', builder: (_, _) => const ProduitFormPage()),
      GoRoute(
        path: '/produits/:id',
        builder: (_, state) => ProduitDetailPage(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/categories', builder: (_, _) => const CategoriesPage()),
      GoRoute(path: '/connexion', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/inscription', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/mot-de-passe-oublie', builder: (_, _) => const MotDePasseOubliePage()),
      GoRoute(
        path: '/chargement',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/erreur', builder: (_, _) => const _ErreurReseauPage()),
    ],
  );
});

class _ErreurReseauPage extends ConsumerWidget {
  const _ErreurReseauPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final erreur = ref.watch(authControllerProvider).error;
    final message = erreur is ApiException ? erreur.message : context.t.erreurInconnue;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
                onPressed: () => ref.read(authControllerProvider.notifier).recharger(),
                child: Text(context.t.communReessayer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AfriStockApp extends ConsumerWidget {
  const AfriStockApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: construireTheme(),
      // Langue choisie par l'utilisateur (français ou anglais) : textes, calendriers et boutons système.
      locale: ref.watch(langueProvider),
      supportedLocales: languesSupportees,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => context.t.appNom,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
