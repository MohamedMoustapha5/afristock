import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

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

/// Fiche d'un client (maquette) : coordonnées, solde de dette, relance et remboursement, puis achats / dettes / paiements.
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
        leading: null,
        automaticallyImplyLeading: false,
        leadingWidth: 0,
        titleSpacing: Espace.l,
        title: Row(children: [
          TextButton(
            key: const Key('fiche-retour'),
            onPressed: () => Navigator.of(context).maybePop(),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), foregroundColor: Couleurs.bleu),
            child: Text(context.t.communRetour),
          ),
          const Spacer(),
          if (peutModifier && fiche.hasValue)
            TextButton(
              key: const Key('bouton-modifier-client'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ClientFormPage(client: fiche.value!.client)),
              ),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), foregroundColor: Couleurs.bleu),
              child: Text(context.t.communModifier),
            ),
        ]),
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

/// Fournit le texte de relance à la feuille de partage (WhatsApp, SMS…). Remplaçable dans les tests.
final partageTexteProvider = Provider<Future<void> Function(String texte)>(
  (ref) => (texte) => SharePlus.instance.share(ShareParams(text: texte)),
);

class _Contenu extends ConsumerStatefulWidget {
  const _Contenu({required this.fiche, required this.peutRembourser});

  final FicheClient fiche;
  final bool peutRembourser;

  @override
  ConsumerState<_Contenu> createState() => _ContenuState();
}

class _ContenuState extends ConsumerState<_Contenu> {
  int _onglet = 0; // 0 achats, 1 dettes, 2 paiements

  FicheClient get fiche => widget.fiche;

  Future<void> _rembourser() async {
    final r = await ouvrirRemboursement(context, fiche.client);
    if (r == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.soldeClient == 0
          ? context.t.remboursementEnregistreSolde(formatFcfa(r.montant))
          : context.t.remboursementEnregistreReste(formatFcfa(r.montant), formatFcfa(r.soldeClient))),
    ));
  }

  Future<void> _relancer() async {
    final session = ref.read(authControllerProvider).valueOrNull;
    final c = fiche.client;
    await ref.read(partageTexteProvider)(context.t.ficheRelanceMessage(c.nom, formatFcfa(c.soldeDette), session?.entrepriseNom ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final c = fiche.client;
    final doit = c.doitDeLArgent;
    final achats = ref.watch(achatsClientProvider(c.id));
    final session = ref.watch(authControllerProvider).valueOrNull;

    final total = fiche.dettes.fold<int>(0, (s, d) => s + d.montantInitial);
    final rembourse = fiche.dettes.fold<int>(0, (s, d) => s + d.dejaPaye);
    final avancement = total == 0 ? 0.0 : rembourse / total;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: const Color(0xFFDCE9FD),
            child: Text(c.nom.characters.first.toUpperCase(), style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.w700, fontSize: 30)),
          ),
        ),
        const SizedBox(height: Espace.m),
        Text(c.nom, textAlign: TextAlign.center, style: texte.headlineSmall?.copyWith(color: Couleurs.nuit)),
        if (c.telephone != null || c.adresse != null)
          Text(
            [if (c.telephone != null) c.telephone!, if (c.adresse != null) c.adresse!].join(' · '),
            textAlign: TextAlign.center,
            style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire),
          ),
        const SizedBox(height: Espace.l),
        Container(
          padding: const EdgeInsets.all(Espace.l),
          decoration: BoxDecoration(color: Couleurs.nuit, borderRadius: BorderRadius.circular(Rayon.grand + 4)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.t.ficheSoldeDette, style: const TextStyle(color: Color(0xFFBFD3F2), fontSize: 13.5)),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: formatNombre(c.soldeDette), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white)),
                const TextSpan(text: ' FCFA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFBFD3F2))),
              ]),
              key: const Key('solde-client'),
            ),
            if (!doit) ...[
              const SizedBox(height: Espace.s),
              Align(alignment: Alignment.centerLeft, child: Pastille(context.t.ficheAJour, couleur: Couleurs.succes, fond: Couleurs.succesClair)),
            ],
            if (total > 0) ...[
              const SizedBox(height: Espace.m),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: avancement,
                  minHeight: 7,
                  backgroundColor: const Color(0xFF223B63),
                  valueColor: const AlwaysStoppedAnimation(Couleurs.bleuMarque),
                ),
              ),
              const SizedBox(height: Espace.s),
              Text(context.t.ficheDejaRembourse(formatNombre(rembourse), formatNombre(total)),
                  style: const TextStyle(color: Color(0xFFBFD3F2), fontSize: 13.5)),
            ],
          ]),
        ),
        if (doit) ...[
          const SizedBox(height: Espace.m),
          Row(children: [
            Expanded(
              child: OutlinedButton(key: const Key('bouton-relancer'), onPressed: _relancer, child: Text(context.t.ficheRelancer)),
            ),
            if (widget.peutRembourser) ...[
              const SizedBox(width: Espace.m),
              Expanded(
                child: FilledButton(key: const Key('bouton-rembourser'), onPressed: _rembourser, child: Text(context.t.ficheRembourser)),
              ),
            ],
          ]),
        ],
        const SizedBox(height: Espace.m),
        Wrap(spacing: Espace.s, children: [
          for (final (i, libelle) in [(0, context.t.ficheOngletAchats), (1, context.t.ficheOngletDettes), (2, context.t.ficheOngletPaiements)])
            ChoiceChip(key: Key('onglet-client-$i'), label: Text(libelle), selected: _onglet == i, onSelected: (_) => setState(() => _onglet = i)),
        ]),
        const SizedBox(height: Espace.m),
        if (_onglet == 0)
          achats.when(
            loading: () => const Padding(padding: EdgeInsets.all(Espace.l), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text(e is ApiException ? e.message : context.t.historiqueIndisponible),
            data: (page) => page.items.isEmpty
                ? Card(child: Padding(padding: const EdgeInsets.all(Espace.l), child: Text(context.t.ficheAucunAchat)))
                : Column(children: [
                    for (final v in page.items) ...[
                      _LigneAchat(
                        v,
                        // Le détail d'une vente n'est ouvrable que par son auteur, le propriétaire et le comptable.
                        ouvrable: (session?.peut('ventes.voir_toutes') ?? false) || v.vendeur == session?.userNom,
                      ),
                      const SizedBox(height: Espace.s),
                    ],
                  ]),
          ),
        if (_onglet == 1)
          fiche.dettes.isEmpty
              ? Card(child: Padding(padding: const EdgeInsets.all(Espace.l), child: Text(context.t.ficheAJour)))
              : Column(children: [
                  for (final d in fiche.dettes) ...[
                    _CarteDette(d, onTap: () => context.push('/ventes/${d.venteId}')),
                    const SizedBox(height: Espace.s),
                  ],
                ]),
        if (_onglet == 2)
          fiche.remboursements.isEmpty
              ? Card(child: Padding(padding: const EdgeInsets.all(Espace.l), child: Text(context.t.ficheAucunPaiement)))
              : Card(
                  child: Column(children: [
                    for (var i = 0; i < fiche.remboursements.length; i++)
                      _LigneRemboursement(fiche.remboursements[i], dernier: i == fiche.remboursements.length - 1),
                  ]),
                ),
      ],
    );
  }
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
  const _LigneAchat(this.vente, {required this.ouvrable});

  final Vente vente;
  final bool ouvrable;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final (libelle, couleur, fond) = switch (vente.statut) {
      StatutVente.soldee => (context.t.ficheSoldee, Couleurs.succes, Couleurs.succesClair),
      StatutVente.partielle => (vente.statut.libelle(context.t), Couleurs.attention, Couleurs.attentionClair),
      StatutVente.impayee => (vente.statut.libelle(context.t), Couleurs.danger, Couleurs.dangerClair),
      StatutVente.annulee => (vente.statut.libelle(context.t), Couleurs.texteSecondaire, const Color(0xFFEDF1F7)),
    };

    return Card(
      key: Key('achat-${vente.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ouvrable ? () => context.push('/ventes/${vente.id}') : null,
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vente.statut == StatutVente.impayee ? context.t.ficheAchatCredit : context.t.ficheAchat,
                        style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      '${formatDateHeure(vente.date.toLocal()).split(' ').first} · ${vente.numero}',
                      style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatNombre(vente.total)} F',
                    style: texte.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: vente.annulee ? Couleurs.texteDiscret : null,
                      decoration: vente.annulee ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Pastille(libelle, couleur: couleur, fond: fond),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}