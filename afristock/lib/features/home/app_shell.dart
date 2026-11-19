import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../hors_ligne/hors_ligne_widgets.dart';
import '../../core/langue.dart';

/// Navigation principale. Chaque onglet n'apparaît que si le rôle y a accès ; les sprints suivants
/// y ajoutent Ventes, Clients, etc. Téléphone : barre en bas. Grand écran : rail latéral.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Largeur à partir de laquelle on passe de la barre du bas au rail latéral.
  static const double largeurRail = 840;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final voitProduits = (session?.peut('produits.voir') ?? false) || (session?.peut('produits.gerer') ?? false);

    // (index de la branche dans le routeur, libellé, icône, icône sélectionnée)
    final voitVentes = (session?.peut('ventes.voir') ?? false) || (session?.peut('ventes.creer') ?? false);
    final voitClients = (session?.peut('clients.voir') ?? false) || (session?.peut('clients.gerer') ?? false);

    // Ordre de la maquette : Accueil, Ventes, Stock, Clients, Plus (toujours présent : il porte la déconnexion).
    final destinations = <(int, String, Widget, Widget)>[
      (0, context.t.navAccueil, const Icon(Icons.home_outlined), const Icon(Icons.home_outlined)),
      if (voitVentes) (3, context.t.navVentes, const IconeBarres(), const IconeBarres()),
      if (voitProduits) (1, context.t.navProduits, const Icon(Icons.view_in_ar_outlined), const Icon(Icons.view_in_ar_outlined)),
      if (voitClients) (4, context.t.navClients, const Icon(Icons.people_outline_rounded), const Icon(Icons.people_outline_rounded)),
      (2, context.t.navReglages, const Icon(Icons.more_horiz_rounded), const Icon(Icons.more_horiz_rounded)),
    ];
    final selection = destinations.indexWhere((d) => d.$1 == navigationShell.currentIndex);
    final index = selection < 0 ? 0 : selection;

    void aller(int i) => navigationShell.goBranch(
          destinations[i].$1,
          initialLocation: destinations[i].$1 == navigationShell.currentIndex,
        );

    // Bandeau « hors ligne / à envoyer » au-dessus de l'écran courant ; la synchronisation tourne tant que l'utilisateur est connecté.
    final contenu = ContenuAvecBandeau(child: navigationShell);

    if (destinations.length < 2) return DeclencheurSync(child: Scaffold(body: contenu));

    final large = MediaQuery.sizeOf(context).width >= largeurRail;

    if (large) {
      return DeclencheurSync(child: Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: aller,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: Espace.xl),
                child: MarqueAfriStock(taille: 34),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(icon: d.$3, selectedIcon: d.$4, label: Text(d.$2)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: contenu),
          ],
        ),
      ));
    }

    return DeclencheurSync(child: Scaffold(
      body: contenu,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Couleurs.bordure))),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: aller,
          destinations: [
            for (final d in destinations)
              NavigationDestination(icon: d.$3, selectedIcon: d.$4, label: d.$2),
          ],
        ),
      ),
    ));
  }
}
