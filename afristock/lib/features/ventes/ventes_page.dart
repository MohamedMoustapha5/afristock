import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../hors_ligne/file_attente.dart';
import '../hors_ligne/hors_ligne_models.dart';
import 'ventes_models.dart';
import 'ventes_repository.dart';
import '../../core/langue.dart';

/// Onglet « Ventes » : encaissé aujourd'hui, liste des ventes, bouton de nouvelle vente.
class VentesPage extends ConsumerWidget {
  const VentesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutVendre = session?.peut('ventes.creer') ?? false;
    final periode = ref.watch(periodeVentesProvider);
    final ventes = ref.watch(ventesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.t.navVentes)),
      floatingActionButton: peutVendre
          ? FloatingActionButton.extended(
            heroTag: null, // plusieurs boutons dans les onglets : pas d'étiquette d'animation commune
              key: const Key('bouton-nouvelle-vente'),
              onPressed: () => context.push('/ventes/nouvelle'),
              icon: const Icon(Icons.point_of_sale_rounded),
              label: Text(context.t.ventesVendre),
            )
          : null,
      body: ContenuCentre(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(ventesProvider);
            ref.invalidate(encaissementsJourProvider);
            await ref.read(ventesProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, 96),
            children: [
              _CarteEncaisse(),
              const _VentesAEnvoyer(),
              SizedBox(height: Espace.l),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (libelle, p) in [
                      (context.t.periodeAujourdhui, PeriodeVentes.aujourdhui),
                      (context.t.periodeToutes, PeriodeVentes.toutes),
                      (context.t.periodeAnnulees, PeriodeVentes.annulees),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: Espace.s),
                        child: ChoiceChip(
                          label: Text(libelle),
                          selected: periode == p,
                          showCheckmark: false,
                          onSelected: (_) => ref.read(periodeVentesProvider.notifier).state = p,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Espace.m),
              ventes.when(
                loading: () => const Padding(padding: EdgeInsets.all(Espace.xl), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => EtatErreur(
                  message: e is ApiException ? e.message : context.t.communChargementImpossible,
                  onRetry: () => ref.invalidate(ventesProvider),
                ),
                data: (page) => page.items.isEmpty
                    ? EtatVide(
                        icone: Icons.receipt_long_outlined,
                        titre: periode == PeriodeVentes.annulees ? context.t.ventesAucuneAnnulee : context.t.ventesAucune,
                        message: peutVendre && periode != PeriodeVentes.annulees ? context.t.ventesAppuyerVendre : null,
                      )
                    : Column(
                        children: [
                          for (final v in page.items) ...[
                            _CarteVente(v),
                            const SizedBox(height: Espace.s),
                          ],
                          if (page.aSuite)
                            Padding(
                              padding: const EdgeInsets.all(Espace.m),
                              child: Text(context.t.ventesSeulesRecentes(page.items.length),
                                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Montant encaissé aujourd'hui, détaillé par mode de paiement (VEN-06).
class _CarteEncaisse extends ConsumerWidget {
  const _CarteEncaisse();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final enc = ref.watch(encaissementsJourProvider);

    return Container(
      padding: const EdgeInsets.all(Espace.l),
      decoration: BoxDecoration(gradient: Couleurs.degrade, borderRadius: BorderRadius.circular(Rayon.grand)),
      child: enc.when(
        loading: () => const SizedBox(height: 70, child: Center(child: CircularProgressIndicator(color: Colors.white))),
        error: (_, _) => Row(children: [
          Expanded(child: Text(context.t.ventesEncaissementsIndispo, style: const TextStyle(color: Colors.white))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => ref.invalidate(encaissementsJourProvider),
            child: Text(context.t.communReessayer),
          ),
        ]),
        data: (e) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t.ventesEncaisseAujourdhui, style: texte.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
            const SizedBox(height: Espace.xs),
            Text(formatFcfa(e.total), key: const Key('encaisse-jour'), style: texte.headlineMedium?.copyWith(color: Colors.white)),
            if (e.parMode.isNotEmpty) ...[
              const SizedBox(height: Espace.m),
              Wrap(
                spacing: Espace.s,
                runSpacing: Espace.s,
                children: [
                  for (final m in e.parMode.entries)
                    Pastille(
                      '${m.key.libelle(context.t)} ${formatFcfa(m.value)}',
                      couleur: Colors.white,
                      fond: Colors.white.withValues(alpha: 0.18),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CarteVente extends StatelessWidget {
  const _CarteVente(this.vente);

  final Vente vente;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final (couleur, icone) = switch (vente.statut) {
      StatutVente.soldee => (Couleurs.succes, Icons.check_circle_outline_rounded),
      StatutVente.partielle => (Couleurs.attention, Icons.timelapse_rounded),
      StatutVente.impayee => (Couleurs.danger, Icons.schedule_rounded),
      StatutVente.annulee => (Couleurs.texteDiscret, Icons.block_rounded),
    };
    final heure = '${vente.date.toLocal().hour.toString().padLeft(2, '0')}:${vente.date.toLocal().minute.toString().padLeft(2, '0')}';

    return Card(
      key: Key('vente-${vente.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/ventes/${vente.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              IconeTeintee(icone, couleur: couleur, taille: 44),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vente.numero, style: texte.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      [vente.clientNom ?? context.t.clientDePassage, heure, if (vente.vendeur != null) vente.vendeur!].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatFcfa(vente.total),
                    style: texte.titleSmall?.copyWith(
                      color: vente.annulee ? Couleurs.texteDiscret : Couleurs.texte,
                      decoration: vente.annulee ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (vente.statut != StatutVente.soldee) Pastille(vente.statut.libelle(context.t), couleur: couleur),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Ventes faites hors ligne, pas encore enregistrées sur le serveur : elles restent visibles ici jusqu'à leur envoi.
class _VentesAEnvoyer extends ConsumerWidget {
  const _VentesAEnvoyer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(fileAttenteProvider);
    if (file.isEmpty) return const SizedBox.shrink();
    final texte = Theme.of(context).textTheme;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: Espace.l),
      SectionTitre(context.t.ventesAEnvoyer),
      for (final o in file)
        Card(
          key: Key('a-envoyer-${o.id}'),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/synchronisation'),
            child: Padding(
              padding: const EdgeInsets.all(Espace.m),
              child: Row(children: [
                IconeTeintee(
                  o.etat == EtatOperation.conflit ? Icons.error_outline_rounded : Icons.cloud_upload_outlined,
                  couleur: o.etat == EtatOperation.conflit ? Couleurs.danger : Couleurs.attention,
                  taille: 40,
                ),
                const SizedBox(width: Espace.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.t.syncVenteTitre(formatFcfa(o.vente.total)), style: texte.titleSmall),
                    Text(
                      [formatDateHeure(o.creeLe), if (o.vente.clientNom != null) o.vente.clientNom!].join(' · '),
                      style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
                    ),
                  ]),
                ),
                Pastille(
                  o.etat == EtatOperation.conflit ? context.t.syncEtatConflit : context.t.syncEtatAttente,
                  couleur: o.etat == EtatOperation.conflit ? Couleurs.danger : Couleurs.attention,
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}