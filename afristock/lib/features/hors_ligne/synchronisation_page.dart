import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'file_attente.dart';
import 'hors_ligne_models.dart';
import 'synchroniseur.dart';

/// Ventes gardées sur l'appareil : ce qui attend la connexion, et ce que le serveur a refusé (NOT-03).
class SynchronisationPage extends ConsumerWidget {
  const SynchronisationPage({super.key});

  Future<void> _abandonner(BuildContext context, WidgetRef ref, OperationEnAttente o) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t.syncAbandonnerTitre),
        content: Text(context.t.syncAbandonnerMessage),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t.communAnnuler)),
          FilledButton(
            key: const Key('confirmer-abandon'),
            style: FilledButton.styleFrom(backgroundColor: Couleurs.danger, minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t.syncAbandonner),
          ),
        ],
      ),
    );
    if (confirme == true) await ref.read(fileAttenteProvider.notifier).retirer(o.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(fileAttenteProvider);
    final horsLigne = ref.watch(horsLigneProvider);
    final etat = ref.watch(synchroniseurProvider);
    final t = context.t;
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.syncTitre)),
      body: ContenuCentre(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.xxl),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Espace.l),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    IconeTeintee(horsLigne ? Icons.cloud_off_rounded : Icons.cloud_done_outlined, couleur: horsLigne ? Couleurs.attention : Couleurs.succes),
                    const SizedBox(width: Espace.m),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(horsLigne ? t.syncHorsLigne : t.syncConnecte, key: const Key('etat-connexion'), style: texte.titleMedium),
                        Text(
                          etat.derniere == null ? t.syncJamais : t.syncDerniere(formatDateHeure(etat.derniere!)),
                          style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                        ),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: Espace.l),
                  FilledButton.icon(
                    key: const Key('synchroniser-maintenant'),
                    onPressed: etat.enCours
                        ? null
                        : () async {
                            final synchro = ref.read(synchroniseurProvider.notifier);
                            await synchro.verifierConnexion();
                            await synchro.synchroniser();
                          },
                    icon: etat.enCours
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                        : const Icon(Icons.sync_rounded),
                    label: Text(t.syncMaintenant),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: Espace.l),
            if (file.isEmpty)
              EtatVide(icone: Icons.cloud_done_outlined, titre: t.syncToutAJour, message: t.syncToutAJourAide)
            else
              for (final o in file) ...[
                _CarteOperation(
                  o,
                  onReessayer: () async {
                    await ref.read(fileAttenteProvider.notifier).reessayer(o.id);
                    await ref.read(synchroniseurProvider.notifier).synchroniser();
                  },
                  onAbandonner: () => _abandonner(context, ref, o),
                ),
                const SizedBox(height: Espace.s),
              ],
          ],
        ),
      ),
    );
  }
}

class _CarteOperation extends StatelessWidget {
  const _CarteOperation(this.operation, {required this.onReessayer, required this.onAbandonner});

  final OperationEnAttente operation;
  final VoidCallback onReessayer;
  final VoidCallback onAbandonner;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final texte = Theme.of(context).textTheme;
    final v = operation.vente;
    final conflit = operation.etat == EtatOperation.conflit;
    final couleur = conflit ? Couleurs.danger : Couleurs.attention;

    return Card(
      key: Key('operation-${operation.id}'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.grand),
        side: BorderSide(color: couleur.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Espace.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(t.syncVenteTitre(formatFcfa(v.total)), style: texte.titleSmall)),
            Pastille(conflit ? t.syncEtatConflit : t.syncEtatAttente, couleur: couleur),
          ]),
          const SizedBox(height: 2),
          Text(
            [
              t.syncCreeLe(formatDateHeure(operation.creeLe)),
              if (v.clientNom != null) v.clientNom!,
            ].join(' · '),
            style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
          ),
          const SizedBox(height: Espace.s),
          for (final l in v.lignes)
            Text('${formatQuantite(l.quantite)} ${libelleUnite(context, l.unite)} × ${l.nom}', style: texte.bodySmall),
          const SizedBox(height: Espace.xs),
          Text(
            v.reste > 0 ? t.syncPayeReste(formatFcfa(v.paye), formatFcfa(v.reste)) : t.syncPaye(formatFcfa(v.paye)),
            style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
          ),
          if (conflit) ...[
            const SizedBox(height: Espace.s),
            Container(
              key: const Key('erreur-operation'),
              width: double.infinity,
              padding: const EdgeInsets.all(Espace.m),
              decoration: BoxDecoration(color: Couleurs.dangerClair, borderRadius: BorderRadius.circular(Rayon.moyen)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(operation.erreur ?? '', style: texte.bodySmall?.copyWith(color: Couleurs.danger, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(t.syncConflitExplication, style: texte.bodySmall?.copyWith(color: Couleurs.danger)),
              ]),
            ),
            const SizedBox(height: Espace.s),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(key: Key('abandonner-${operation.id}'), onPressed: onAbandonner, child: Text(t.syncAbandonner)),
              const SizedBox(width: Espace.s),
              FilledButton(
                key: Key('reessayer-${operation.id}'),
                style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
                onPressed: onReessayer,
                child: Text(t.syncReessayer),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}
