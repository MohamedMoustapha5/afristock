import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/session.dart';
import '../clients/clients_repository.dart';
import '../dashboard/dashboard_repository.dart';
import '../dashboard/dashboard_section.dart';
import '../hors_ligne/file_attente.dart';
import '../notifications/notifications_page.dart';
import '../notifications/notifications_repository.dart';
import '../stock/stock_providers.dart';
import 'widgets/alertes_card.dart';
import 'widgets/dettes_card.dart';
import '../../core/langue.dart';
import '../../core/selecteur_langue.dart';

/// Accueil : en-tête de bienvenue, indicateurs de stock, accès rapides et abonnement.
/// Le tableau de bord complet (ventes, chiffre d'affaires) arrive au Sprint 5.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voitStock = session.peut('produits.voir') || session.peut('produits.gerer');
    final peutEntrer = session.peut('stock.gerer');
    final peutVendre = session.peut('ventes.creer');
    final voitVentes = session.peut('ventes.voir') || session.peut('rapports.voir');
    final voitRapports = session.peut('rapports.voir');
    final voitClients = session.peut('clients.voir') || session.peut('clients.gerer');

    void ouvrirProduits({String? etat}) {
      ref.read(filtreProduitsProvider.notifier).definir(FiltreProduits(etat: etat));
      context.go('/produits');
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(alertesProvider);
          ref.invalidate(dashboardProvider);
          ref.invalidate(resumeDettesProvider);
          actualiserNotifications(ref);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _EnTete(session: session)),
            SliverToBoxAdapter(
              child: ContenuCentre(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Espace.l, Espace.l, Espace.l, Espace.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (peutVendre) ...[
                        FilledButton.icon(
                          key: const Key('accueil-vendre'),
                          onPressed: () => context.push('/ventes/nouvelle'),
                          icon: const Icon(Icons.point_of_sale_rounded),
                          label: Text(context.t.caisseTitre),
                        ),
                        const SizedBox(height: Espace.l),
                      ],
                      if (voitVentes) ...[
                        const DashboardSection(),
                        const SizedBox(height: Espace.l),
                      ],
                      if (voitStock) ...[
                        AlertesCard(onVoir: () => ouvrirProduits(etat: 'alerte')),
                        const SizedBox(height: Espace.l),
                        SectionTitre(context.t.homeAccesRapide),
                        Row(
                          children: [
                            Expanded(
                              child: _Raccourci(
                                key: const Key('raccourci-produits'),
                                icone: Icons.inventory_2_outlined,
                                libelle: context.t.navProduits,
                                onTap: () => ouvrirProduits(),
                              ),
                            ),
                            const SizedBox(width: Espace.m),
                            Expanded(
                              child: _Raccourci(
                                key: const Key('raccourci-ruptures'),
                                icone: Icons.report_gmailerrorred_outlined,
                                libelle: context.t.homeRuptures,
                                couleur: Couleurs.danger,
                                onTap: () => ouvrirProduits(etat: 'rupture'),
                              ),
                            ),
                            if (peutEntrer) ...[
                              const SizedBox(width: Espace.m),
                              Expanded(
                                child: _Raccourci(
                                  key: const Key('raccourci-nouveau-produit'),
                                  icone: Icons.add_box_outlined,
                                  libelle: context.t.homeNouveau,
                                  couleur: Couleurs.succes,
                                  onTap: () => context.push('/produits/nouveau'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: Espace.l),
                      ],
                      if (voitRapports) ...[
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('accueil-rapports'),
                            onTap: () => context.push('/rapports'),
                            child: const Padding(
                              padding: EdgeInsets.all(Espace.l),
                              child: Row(children: [
                                IconeTeintee(Icons.bar_chart_rounded),
                                SizedBox(width: Espace.m),
                                Expanded(child: _TitreRapports()),
                                Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
                              ]),
                            ),
                          ),
                        ),
                        const SizedBox(height: Espace.l),
                      ],
                      if (voitClients) ...[
                        DettesCard(onVoir: () {
                          ref.read(debiteursSeulsProvider.notifier).state = true;
                          context.go('/clients');
                        }),
                        const SizedBox(height: Espace.l),
                      ],
                      SectionTitre(context.t.homeAbonnement),
                      _CarteAbonnement(session: session),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitreRapports extends StatelessWidget {
  const _TitreRapports();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.t.homeRapportsTitre, style: t.titleMedium),
      Text(context.t.homeRapportsSous, style: t.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
    ]);
  }
}

class _EnTete extends ConsumerWidget {
  const _EnTete({required this.session});

  final Session session;

  /// Des ventes faites hors ligne et pas encore envoyées restent sur l'appareil : on prévient avant de quitter.
  Future<void> _seDeconnecter(BuildContext context, WidgetRef ref) async {
    final enFile = ref.read(fileAttenteProvider).length;
    if (enFile > 0) {
      final confirme = await showDialog<bool>(
        context: context,
        // L'accueil est dans un onglet (navigateur imbriqué) : on ferme la boîte avec SON contexte, sinon on fermerait l'accueil.
        builder: (dialogue) => AlertDialog(
          title: Text(context.t.deconnexionAttenteTitre),
          content: Text(context.t.deconnexionAttenteMessage(enFile)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogue, false), child: Text(context.t.communAnnuler)),
            FilledButton(key: const Key('confirmer-deconnexion'), onPressed: () => Navigator.pop(dialogue, true), child: Text(context.t.deconnexionAttenteConfirmer)),
          ],
        ),
      );
      if (confirme != true) return;
    }
    await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final prenom = session.userNom.split(' ').first;

    return Container(
      decoration: const BoxDecoration(
        gradient: Couleurs.degrade,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: ContenuCentre(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.s, Espace.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: LogoAfriStock(taille: 20, surFondSombre: true)),
                    const ClocheNotifications(),
                    const SelecteurLangue(surFondSombre: true),
                    IconButton(
                      key: const Key('bouton-deconnexion'),
                      tooltip: context.t.homeSeDeconnecter,
                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      onPressed: () => _seDeconnecter(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: Espace.l),
                Padding(
                  padding: const EdgeInsets.only(right: Espace.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t.homeBonjour(prenom),
                          key: const Key('salutation'),
                          style: texte.headlineSmall?.copyWith(color: Colors.white)),
                      const SizedBox(height: Espace.xs),
                      Text(session.entrepriseNom,
                          style: texte.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                      const SizedBox(height: Espace.m),
                      Pastille(libelleRole(context, session.roleCode, session.roleNom),
                          couleur: Colors.white, fond: Colors.white.withValues(alpha: 0.18), icone: Icons.badge_outlined),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Raccourci extends StatelessWidget {
  const _Raccourci({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onTap,
    this.couleur = Couleurs.bleu,
  });

  final IconData icone;
  final String libelle;
  final Color couleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Espace.l, horizontal: Espace.s),
            child: Column(
              children: [
                IconeTeintee(icone, couleur: couleur),
                const SizedBox(height: Espace.s),
                Text(libelle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
        ),
      );
}

class _CarteAbonnement extends StatelessWidget {
  const _CarteAbonnement({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final jours = session.joursRestants();
    final essai = session.abonnementStatut == 'essai';
    final bientotFini = jours != null && jours <= 7;
    final couleur = bientotFini ? Couleurs.attention : Couleurs.succes;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Row(
          children: [
            IconeTeintee(Icons.workspace_premium_outlined, couleur: couleur),
            const SizedBox(width: Espace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.abonnementPlan ?? context.t.homeAucunAbonnement, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    jours == null
                        ? context.t.homeStatut(session.abonnementStatut ?? '—')
                        : jours <= 0
                            ? context.t.homeSeTermineAujourdhui
                            : context.t.homeEncoreJours(jours),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.texteSecondaire),
                  ),
                ],
              ),
            ),
            Pastille(essai ? context.t.homeEssai : context.t.homeActif, couleur: couleur),
          ],
        ),
      ),
    );
  }
}
