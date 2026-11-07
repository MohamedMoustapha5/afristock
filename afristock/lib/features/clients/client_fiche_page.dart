import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../ventes/ventes_models.dart';
import 'client_form_page.dart';
import 'clients_models.dart';
import 'clients_repository.dart';
import 'remboursement_sheet.dart';
import '../../core/langue.dart';

/// Fiche d'un client : ce qu'il doit, ce qu'il a payé, tout ce qu'il a acheté (CLI-02 à CLI-04).
class ClientFichePage extends ConsumerWidget {
  const ClientFichePage({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fiche = ref.watch(ficheClientProvider(id));
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutModifier = session?.peut('clients.gerer') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(fiche.valueOrNull?.client.nom ?? context.t.clientTitreDefaut, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (peutModifier && fiche.hasValue)
            IconButton(
              key: const Key('bouton-modifier-client'),
              tooltip: context.t.communModifier,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ClientFormPage(client: fiche.value!.client)),
              ),
            ),
          const SizedBox(width: Espace.xs),
        ],
      ),
      body: fiche.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EtatErreur(
          message: e is ApiException ? e.message : context.t.communChargementImpossible,
          onRetry: () => ref.invalidate(ficheClientProvider(id)),
        ),
        data: (f) => ContenuCentre(
          child: RefreshIndicator(
            onRefresh: () async {
              actualiserClients(ref, clientId: id);
              await ref.read(ficheClientProvider(id).future);
            },
            child: _Contenu(fiche: f, peutRembourser: session?.peut('dettes.gerer') ?? false),
          ),
        ),
      ),
    );
  }
}

class _Contenu extends ConsumerWidget {
  const _Contenu({required this.fiche, required this.peutRembourser});

  final FicheClient fiche;
  final bool peutRembourser;

  Future<void> _rembourser(BuildContext context, WidgetRef ref) async {
    final r = await ouvrirRemboursement(context, fiche.client);
    if (r == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.soldeClient == 0
          ? context.t.remboursementEnregistreSolde(formatFcfa(r.montant))
          : context.t.remboursementEnregistreReste(formatFcfa(r.montant), formatFcfa(r.soldeClient))),
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final c = fiche.client;
    final doit = c.doitDeLArgent;
    final couleur = doit ? Couleurs.attention : Couleurs.succes;
    final achats = ref.watch(achatsClientProvider(c.id));
    final session = ref.watch(authControllerProvider).valueOrNull;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Espace.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: couleur.withValues(alpha: 0.13),
                      child: Text(c.nom.characters.first.toUpperCase(), style: TextStyle(color: couleur, fontWeight: FontWeight.w700, fontSize: 20)),
                    ),
                    const SizedBox(width: Espace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.nom, style: texte.titleMedium),
                          if (c.telephone != null) Text(c.telephone!, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                          if (c.adresse != null) Text(c.adresse!, style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: Espace.xl),
                Text(doit ? context.t.ficheDoitEncore : context.t.ficheSituation, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                const SizedBox(height: Espace.xs),
                Text(
                  doit ? formatFcfa(c.soldeDette) : context.t.ficheAJour,
                  key: const Key('solde-client'),
                  style: texte.headlineMedium?.copyWith(color: doit ? Couleurs.attention : Couleurs.succes),
                ),
                if (doit && peutRembourser) ...[
                  const SizedBox(height: Espace.l),
                  FilledButton.icon(
                    key: const Key('bouton-rembourser'),
                    onPressed: () => _rembourser(context, ref),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(context.t.ficheEncaisserRemboursement),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Espace.m),
        Row(
          children: [
            Expanded(child: _Stat(context.t.ficheAchats, '${fiche.nombreVentes}', Icons.shopping_bag_outlined)),
            const SizedBox(width: Espace.m),
            Expanded(child: _Stat(context.t.ficheTotalAchete, formatFcfa(fiche.totalAchats), Icons.receipt_long_outlined)),
          ],
        ),
        if (fiche.dettes.isNotEmpty) ...[
          const SizedBox(height: Espace.l),
          SectionTitre(context.t.ficheDettesARegler),
          for (final d in fiche.dettes) ...[
            _CarteDette(d, onTap: () => context.push('/ventes/${d.venteId}')),
            const SizedBox(height: Espace.s),
          ],
        ],
        if (fiche.remboursements.isNotEmpty) ...[
          const SizedBox(height: Espace.l),
          SectionTitre(context.t.ficheRemboursementsRecus),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < fiche.remboursements.length; i++)
                  _LigneRemboursement(fiche.remboursements[i], dernier: i == fiche.remboursements.length - 1),
              ],
            ),
          ),
        ],
        const SizedBox(height: Espace.l),
        SectionTitre(context.t.ficheHistoriqueAchats),
        achats.when(
          loading: () => const Padding(padding: EdgeInsets.all(Espace.l), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text(e is ApiException ? e.message : context.t.historiqueIndisponible),
          data: (page) => page.items.isEmpty
              ? Card(child: Padding(padding: const EdgeInsets.all(Espace.l), child: Text(context.t.ficheAucunAchat)))
              : Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < page.items.length; i++)
                        _LigneAchat(
                          page.items[i],
                          dernier: i == page.items.length - 1,
                          // Le détail d'une vente n'est ouvrable que par son auteur, le propriétaire et le comptable.
                          ouvrable: (session?.peut('ventes.voir_toutes') ?? false) || page.items[i].vendeur == session?.userNom,
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.libelle, this.valeur, this.icone);

  final String libelle;
  final String valeur;
  final IconData icone;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              IconeTeintee(icone, taille: 40),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(libelle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                    Text(valeur, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _CarteDette extends StatelessWidget {
  const _CarteDette(this.dette, {required this.onTap});

  final DetteOuverte dette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final avancement = dette.montantInitial == 0 ? 0.0 : dette.dejaPaye / dette.montantInitial;

    return Card(
      key: Key('dette-${dette.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(dette.numero, style: texte.titleSmall)),
                  Text(formatFcfa(dette.resteAPayer), style: texte.titleSmall?.copyWith(color: Couleurs.attention)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                dette.dejaPaye > 0 ? context.t.ficheDetteLignePayee(formatDateHeure(dette.date.toLocal()).split(' ').first, formatFcfa(dette.montantInitial), formatFcfa(dette.dejaPaye)) : context.t.ficheDetteLigne(formatDateHeure(dette.date.toLocal()).split(' ').first, formatFcfa(dette.montantInitial)),
                style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
              ),
              const SizedBox(height: Espace.s),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: avancement,
                  minHeight: 7,
                  backgroundColor: Couleurs.attention.withValues(alpha: 0.14),
                  valueColor: const AlwaysStoppedAnimation(Couleurs.succes),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneRemboursement extends StatelessWidget {
  const _LigneRemboursement(this.r, {required this.dernier});

  final RemboursementRecu r;
  final bool dernier;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
      decoration: BoxDecoration(border: dernier ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
      child: Row(
        children: [
          const IconeTeintee(Icons.south_west_rounded, couleur: Couleurs.succes, taille: 36),
          const SizedBox(width: Espace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.reference == null ? r.mode.libelle(context.t) : context.t.ventesRefRecu(r.mode.libelle(context.t), r.reference!), style: texte.titleSmall),
                Text(
                  [formatDateHeure(r.date), if (r.utilisateur != null) r.utilisateur!].join(' · '),
                  style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
                ),
              ],
            ),
          ),
          Text('+ ${formatFcfa(r.montant)}', style: texte.titleSmall?.copyWith(color: Couleurs.succes)),
        ],
      ),
    );
  }
}

class _LigneAchat extends StatelessWidget {
  const _LigneAchat(this.vente, {required this.dernier, required this.ouvrable});

  final Vente vente;
  final bool dernier;
  final bool ouvrable;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final (couleur, _) = switch (vente.statut) {
      StatutVente.soldee => (Couleurs.succes, 0),
      StatutVente.partielle => (Couleurs.attention, 0),
      StatutVente.impayee => (Couleurs.danger, 0),
      StatutVente.annulee => (Couleurs.texteDiscret, 0),
    };

    return InkWell(
      key: Key('achat-${vente.id}'),
      onTap: ouvrable ? () => context.push('/ventes/${vente.id}') : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
        decoration: BoxDecoration(border: dernier ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vente.numero, style: texte.titleSmall),
                  Text(
                    [formatDateHeure(vente.date.toLocal()).split(' ').first, if (vente.vendeur != null) vente.vendeur!].join(' · '),
                    style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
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
                    color: vente.annulee ? Couleurs.texteDiscret : null,
                    decoration: vente.annulee ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (vente.statut != StatutVente.soldee) Pastille(vente.statut.libelle(context.t), couleur: couleur),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
