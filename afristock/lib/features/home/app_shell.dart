import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/auth_controller.dart';
import '../hors_ligne/hors_ligne_widgets.dart';
import '../reglages/reglages_page.dart';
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

    final destinations = <(int, String, IconData, IconData)>[
      (0, context.t.navAccueil, Icons.home_outlined, Icons.home_rounded),
      if (voitVentes) (3, context.t.navVentes, Icons.point_of_sale_outlined, Icons.point_of_sale_rounded),
      if (voitClients) (4, context.t.navClients, Icons.groups_outlined, Icons.groups_rounded),
      if (voitProduits) (1, context.t.navProduits, Icons.inventory_2_outlined, Icons.inventory_2_rounded),
      if (session != null && ReglagesPage.accessible(session.peut))
        (2, context.t.navReglages, Icons.settings_outlined, Icons.settings_rounded),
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
                child: Icon(Icons.trending_up_rounded, color: Couleurs.bleu, size: 30),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(icon: Icon(d.$3), selectedIcon: Icon(d.$4), label: Text(d.$2)),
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
              NavigationDestination(icon: Icon(d.$3), selectedIcon: Icon(d.$4), label: d.$2),
          ],
        ),
      ),
    ));
  }
}
