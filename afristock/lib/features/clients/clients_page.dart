import 'dart:async';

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
import '../dashboard/dashboard_repository.dart';
import 'clients_repository.dart';
import '../../core/langue.dart';

/// Onglet « Clients » : qui doit combien (CLI-01, CLI-03).
class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  final _recherche = TextEditingController();
  Timer? _delai;

  @override
  void dispose() {
    _delai?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  void _surRecherche(String texte) {
    _delai?.cancel();
    _delai = Timer(const Duration(milliseconds: 350), () => ref.read(rechercheClientsProvider.notifier).state = texte.trim());
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutGerer = session?.peut('clients.gerer') ?? false;
    final debiteurs = ref.watch(debiteursSeulsProvider);
    final enRetard = ref.watch(enRetardSeulsProvider);
    final clients = ref.watch(listeClientsProvider);
    final total = ref.watch(dashboardProvider).valueOrNull?.clients;
    final texte = Theme.of(context).textTheme;

    void choisir(bool d, bool r) {
      ref.read(debiteursSeulsProvider.notifier).state = d;
      ref.read(enRetardSeulsProvider.notifier).state = r;
    }

    return Scaffold(
      floatingActionButton: peutGerer
          ? FloatingActionButton.extended(
            heroTag: null, // plusieurs boutons dans les onglets : pas d'étiquette d'animation commune
              key: const Key('bouton-nouveau-client'),
              onPressed: () async {
                final c = await Navigator.of(context).push<Client>(MaterialPageRoute(builder: (_) => const ClientFormPage()));
                if (c != null) actualiserClients(ref);
              },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(context.t.clientBouton),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: ContenuCentre(
          child: RefreshIndicator(
            onRefresh: () async {
              actualiserClients(ref);
              await ref.read(listeClientsProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, 96),
              children: [
                Row(children: [
                  Expanded(child: Text(context.t.clientsTitre, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit))),
                  if (total != null)
                    Container(
                      key: const Key('nombre-clients'),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFFDCE9FD), borderRadius: BorderRadius.circular(20)),
                      child: Text(context.t.homeNClients(total), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E40AF))),
                    ),
                ]),
                const SizedBox(height: Espace.m),
                const _CarteARecevoir(),
                const SizedBox(height: Espace.m),
                TextField(
                  key: const Key('recherche-client-liste'),
                  controller: _recherche,
                  onChanged: _surRecherche,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(hintText: context.t.clientRechercher),
                ),
                const SizedBox(height: Espace.m),
                Wrap(
                  spacing: Espace.s,
                  children: [
                    ChoiceChip(label: Text(context.t.filtreTous), selected: !debiteurs, onSelected: (_) => choisir(false, false)),
                    ChoiceChip(label: Text(context.t.clientsFiltreDebiteurs), selected: debiteurs && !enRetard, onSelected: (_) => choisir(true, false)),
                    ChoiceChip(key: const Key('filtre-en-retard'), label: Text(context.t.statutEnRetard), selected: enRetard, onSelected: (_) => choisir(true, true)),
                  ],
                ),
                const SizedBox(height: Espace.m),
                clients.when(
                  loading: () => const Padding(padding: EdgeInsets.all(Espace.xl), child: Center(child: CircularProgressIndicator())),
                  error: (e, _) => EtatErreur(
                    message: e is ApiException ? e.message : context.t.communChargementImpossible,
                    onRetry: () => ref.invalidate(listeClientsProvider),
                  ),
                  data: (page) {
                    final items = enRetard ? page.items.where((c) => c.statutDette == 'en_retard').toList() : page.items;
                    return items.isEmpty
                        ? EtatVide(
                            icone: debiteurs ? Icons.verified_outlined : Icons.groups_outlined,
                            titre: debiteurs ? context.t.clientsPersonneNeDoit : context.t.clientsAucun,
                            message: debiteurs
                                ? context.t.clientsDettesReglees
                                : (peutGerer ? context.t.clientsAjouterPremier : null),
                          )
                        : Column(
                            children: [
                              for (final c in items) ...[
                                _CarteClient(c),
                                const SizedBox(height: Espace.s),
                              ],
                              if (page.aSuite)
                                Padding(
                                  padding: const EdgeInsets.all(Espace.m),
                                  child: Text(context.t.clientsPrecisez,
                                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                                ),
                            ],
                          );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Total des dettes de tous les clients (carte bleu nuit de la maquette).
class _CarteARecevoir extends ConsumerWidget {
  const _CarteARecevoir();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = ref.watch(resumeDettesProvider);

    return Container(
      key: const Key('carte-a-recevoir'),
      padding: const EdgeInsets.all(Espace.l),
      decoration: BoxDecoration(color: Couleurs.nuit, borderRadius: BorderRadius.circular(Rayon.grand)),
      child: resume.when(
        loading: () => const SizedBox(height: 72, child: Center(child: CircularProgressIndicator(color: Colors.white))),
        error: (_, _) => Row(children: [
          Expanded(child: Text(context.t.clientsTotalIndispo, style: const TextStyle(color: Colors.white))),
          TextButton(onPressed: () => ref.invalidate(resumeDettesProvider), child: Text(context.t.communReessayer)),
        ]),
        data: (r) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t.homeDettesEnCours, style: const TextStyle(color: Color(0xFFBFD3F2), fontSize: 13.5)),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: formatNombre(r.totalDu), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white)),
                const TextSpan(text: ' FCFA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFBFD3F2))),
              ]),
              key: const Key('total-a-recevoir'),
            ),
            const SizedBox(height: 2),
            Text(
              r.totalDu > 0 ? context.t.clientsResumeEcheances(r.nombreDebiteurs, r.nombreEchues) : context.t.clientsAucuneDette,
              style: const TextStyle(color: Color(0xFFBFD3F2), fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// « hier », « 3 j », « 1 sem. »… depuis la date du dernier achat.
String quandRelatif(BuildContext context, DateTime date) {
  final jours = DateTime.now().difference(date).inDays;
  if (jours <= 0) return context.t.quandAujourdhui;
  if (jours == 1) return context.t.quandHier;
  if (jours < 7) return context.t.quandJours(jours);
  if (jours < 30) return context.t.quandSemaines(jours ~/ 7);
  return context.t.quandMois(jours ~/ 30);
}

/// Pastille d'état de la dette d'un client.
class PastilleStatutDette extends StatelessWidget {
  const PastilleStatutDette(this.statut, {super.key});

  final String? statut;

  @override
  Widget build(BuildContext context) {
    final (texte, couleur, fond) = switch (statut) {
      'en_retard' => (context.t.statutEnRetard, Couleurs.danger, Couleurs.dangerClair),
      'echeance_proche' => (context.t.statutEcheanceProche, Couleurs.attention, Couleurs.attentionClair),
      'en_cours' => (context.t.statutEnCours, const Color(0xFF1E40AF), const Color(0xFFDCE9FD)),
      _ => (context.t.statutAJour, Couleurs.succes, Couleurs.succesClair),
    };
    return Pastille(texte, couleur: couleur, fond: fond);
  }
}

class _CarteClient extends StatelessWidget {
  const _CarteClient(this.client);

  final Client client;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;

    return Card(
      key: Key('client-carte-${client.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/clients/${client.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFDCE9FD),
                child: Text(
                  client.nom.characters.first.toUpperCase(),
                  style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(client.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      client.derniereVente != null
                          ? context.t.clientDernierAchat(quandRelatif(context, client.derniereVente!))
                          : (client.telephone ?? context.t.clientAucunAchat),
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
                  Text('${formatNombre(client.soldeDette)} F', style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  PastilleStatutDette(client.statutDette ?? (client.doitDeLArgent ? 'en_cours' : 'a_jour')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
