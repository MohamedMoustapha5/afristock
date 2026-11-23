import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../abonnement/abonnement_page.dart' show BandeauFinAbonnement;
import '../auth/session.dart';
import '../clients/clients_repository.dart';
import '../dashboard/dashboard_repository.dart';
import '../dashboard/dashboard_section.dart';
import '../notifications/notifications_page.dart';
import '../notifications/notifications_repository.dart';
import '../stock/stock_providers.dart';
import 'widgets/alertes_card.dart';
import '../../core/langue.dart';
import '../../core/selecteur_langue.dart';

/// Accueil (maquette « Tableau de bord ») : salutation, quatre indicateurs, courbe du chiffre d'affaires,
/// alerte de stock et bouton « Nouvelle vente ».
class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voitStock = session.peut('produits.voir') || session.peut('produits.gerer');
    final peutVendre = session.peut('ventes.creer');
    final voitVentes = session.peut('ventes.voir') || session.peut('rapports.voir');
    // Le gérant (celui qui paie) est prévenu les 7 derniers jours de l'abonnement ou de l'essai.
    final jours = session.joursRestants();
    final finAbonnement = session.peut('parametres.gerer') && jours != null && jours >= 0 && jours <= 7 ? jours : null;

    void ouvrirProduits({String? etat}) {
      ref.read(filtreProduitsProvider.notifier).definir(FiltreProduits(etat: etat));
      context.go('/produits');
    }

    final milieu = <Widget>[
      if (voitStock) AlertesCard(onVoir: () => ouvrirProduits(etat: 'alerte')),
      if (peutVendre)
        FilledButton(
          key: const Key('accueil-vendre'),
          onPressed: () => context.push('/ventes/nouvelle'),
          child: Text(context.t.caisseTitre),
        ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(alertesProvider);
            ref.invalidate(dashboardProvider);
            ref.invalidate(resumeDettesProvider);
            actualiserNotifications(ref);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ContenuCentre(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _EnTete(session: session),
                      const SizedBox(height: Espace.l),
                      if (finAbonnement != null) ...[BandeauFinAbonnement(jours: finAbonnement), const SizedBox(height: Espace.m)],
                      if (voitVentes)
                        DashboardSection(
                          milieu: milieu,
                          onProduits: voitStock ? () => ouvrirProduits() : null,
                          onClients: () => context.go('/clients'),
                          onDettes: () {
                            ref.read(debiteursSeulsProvider.notifier).state = true;
                            context.go('/clients');
                          },
                        )
                      else
                        ...[for (final w in milieu) ...[w, const SizedBox(height: Espace.m)]],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnTete extends StatelessWidget {
  const _EnTete({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final prenom = session.userNom.split(' ').first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t.homeBonjour(prenom),
                  key: const Key('salutation'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
              Text(context.t.homeTableauDeBord,
                  style: texte.headlineSmall?.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: Couleurs.nuit)),
            ],
          ),
        ),
        const ClocheNotifications(),
        const SelecteurLangue(),
        const SizedBox(width: Espace.xs),
        const Padding(padding: EdgeInsets.only(top: 6), child: MarqueAfriStock(taille: 38)),
      ],
    );
  }
}
