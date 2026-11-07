import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'ventes_models.dart';
import 'ventes_repository.dart';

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
      appBar: AppBar(title: const Text('Ventes')),
      floatingActionButton: peutVendre
          ? FloatingActionButton.extended(
              key: const Key('bouton-nouvelle-vente'),
              onPressed: () => context.push('/ventes/nouvelle'),
              icon: const Icon(Icons.point_of_sale_rounded),
              label: const Text('Vendre'),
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
              const _CarteEncaisse(),
              const SizedBox(height: Espace.l),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (libelle, p) in const [
                      ("Aujourd'hui", PeriodeVentes.aujourdhui),
                      ('Toutes', PeriodeVentes.toutes),
                      ('Annulées', PeriodeVentes.annulees),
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
                  message: e is ApiException ? e.message : 'Chargement impossible.',
                  onRetry: () => ref.invalidate(ventesProvider),
                ),
                data: (page) => page.items.isEmpty
                    ? EtatVide(
                        icone: Icons.receipt_long_outlined,
                        titre: periode == PeriodeVentes.annulees ? 'Aucune vente annulée.' : 'Aucune vente pour le moment.',
                        message: peutVendre && periode != PeriodeVentes.annulees ? 'Appuyez sur « Vendre » pour enregistrer la première.' : null,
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
                              child: Text('Seules les ${page.items.length} ventes les plus récentes sont affichées.',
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
          const Expanded(child: Text("Encaissements indisponibles", style: TextStyle(color: Colors.white))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => ref.invalidate(encaissementsJourProvider),
            child: const Text('Réessayer'),
          ),
        ]),
        data: (e) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Encaissé aujourd'hui", style: texte.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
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
                      '${m.key.libelle} ${formatFcfa(m.value)}',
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
                      [vente.clientNom ?? 'Client de passage', heure, if (vente.vendeur != null) vente.vendeur!].join(' · '),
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
                  if (vente.statut != StatutVente.soldee) Pastille(vente.statut.libelle, couleur: couleur),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
