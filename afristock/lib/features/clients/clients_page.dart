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
import 'clients_repository.dart';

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
    final clients = ref.watch(listeClientsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Clients')),
      floatingActionButton: peutGerer
          ? FloatingActionButton.extended(
              key: const Key('bouton-nouveau-client'),
              onPressed: () async {
                final c = await Navigator.of(context).push<Client>(MaterialPageRoute(builder: (_) => const ClientFormPage()));
                if (c != null) actualiserClients(ref);
              },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Client'),
            )
          : null,
      body: ContenuCentre(
        child: RefreshIndicator(
          onRefresh: () async {
            actualiserClients(ref);
            await ref.read(listeClientsProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, 96),
            children: [
              const _CarteARecevoir(),
              const SizedBox(height: Espace.l),
              TextField(
                key: const Key('recherche-client-liste'),
                controller: _recherche,
                onChanged: _surRecherche,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou téléphone',
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bordure)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bordure)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bleu, width: 2)),
                ),
              ),
              const SizedBox(height: Espace.m),
              Row(
                children: [
                  for (final (libelle, valeur) in const [('Tous', false), ('Qui doivent', true)])
                    Padding(
                      padding: const EdgeInsets.only(right: Espace.s),
                      child: ChoiceChip(
                        label: Text(libelle),
                        selected: debiteurs == valeur,
                        showCheckmark: false,
                        onSelected: (_) => ref.read(debiteursSeulsProvider.notifier).state = valeur,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Espace.m),
              clients.when(
                loading: () => const Padding(padding: EdgeInsets.all(Espace.xl), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => EtatErreur(
                  message: e is ApiException ? e.message : 'Chargement impossible.',
                  onRetry: () => ref.invalidate(listeClientsProvider),
                ),
                data: (page) => page.items.isEmpty
                    ? EtatVide(
                        icone: debiteurs ? Icons.verified_outlined : Icons.groups_outlined,
                        titre: debiteurs ? 'Aucun client ne vous doit d\'argent.' : 'Aucun client pour le moment.',
                        message: debiteurs
                            ? 'Toutes les dettes sont réglées.'
                            : (peutGerer ? 'Appuyez sur « Client » pour ajouter le premier.' : null),
                      )
                    : Column(
                        children: [
                          for (final c in page.items) ...[
                            _CarteClient(c),
                            const SizedBox(height: Espace.s),
                          ],
                          if (page.aSuite)
                            Padding(
                              padding: const EdgeInsets.all(Espace.m),
                              child: Text('Précisez la recherche pour voir les autres clients.',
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

/// Total des dettes de tous les clients.
class _CarteARecevoir extends ConsumerWidget {
  const _CarteARecevoir();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final resume = ref.watch(resumeDettesProvider);

    return Card(
      key: const Key('carte-a-recevoir'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: resume.when(
          loading: () => const SizedBox(height: 48, child: Center(child: CircularProgressIndicator())),
          error: (_, _) => Row(children: [
            const Expanded(child: Text('Total des dettes indisponible')),
            TextButton(onPressed: () => ref.invalidate(resumeDettesProvider), child: const Text('Réessayer')),
          ]),
          data: (r) {
            final doit = r.totalDu > 0;
            final couleur = doit ? Couleurs.attention : Couleurs.succes;
            return Row(
              children: [
                IconeTeintee(doit ? Icons.account_balance_wallet_outlined : Icons.verified_outlined, couleur: couleur),
                const SizedBox(width: Espace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('À recevoir', style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                      Text(formatFcfa(r.totalDu), key: const Key('total-a-recevoir'), style: texte.headlineSmall?.copyWith(color: doit ? Couleurs.texte : Couleurs.succes)),
                      Text(
                        doit
                            ? '${r.nombreDebiteurs} client${r.nombreDebiteurs > 1 ? 's' : ''} · ${r.nombreDettes} dette${r.nombreDettes > 1 ? 's' : ''}'
                            : 'Aucune dette en cours',
                        style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CarteClient extends StatelessWidget {
  const _CarteClient(this.client);

  final Client client;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final doit = client.doitDeLArgent;

    return Card(
      key: Key('client-carte-${client.id}'),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.grand),
        side: BorderSide(color: doit ? Couleurs.attention.withValues(alpha: 0.4) : Couleurs.bordure),
      ),
      child: InkWell(
        onTap: () => context.push('/clients/${client.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: (doit ? Couleurs.attention : Couleurs.bleu).withValues(alpha: 0.13),
                child: Text(
                  client.nom.characters.first.toUpperCase(),
                  style: TextStyle(color: doit ? Couleurs.attention : Couleurs.bleuProfond, fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(client.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall),
                    if (client.telephone != null)
                      Text(client.telephone!, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                  ],
                ),
              ),
              if (doit)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatFcfa(client.soldeDette), style: texte.titleSmall?.copyWith(color: Couleurs.attention)),
                    Text('à payer', style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                  ],
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
            ],
          ),
        ),
      ),
    );
  }
}
