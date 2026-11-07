import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../stock/models.dart';
import '../stock/stock_repository.dart';
import '../stock/widgets/etat_badge.dart';
import 'panier.dart';
import '../../core/langue.dart';

/// Produits proposés à la caisse, filtrés par la recherche (30 premiers résultats).
final caisseProduitsProvider = FutureProvider.autoDispose.family<Resultats<Produit>, String>(
  (ref, q) => ref.watch(stockRepositoryProvider).produits(q: q),
);

/// Étape 1 d'une vente : choisir les produits (VEN-01). Un toucher ajoute un article.
class CaissePage extends ConsumerStatefulWidget {
  const CaissePage({super.key});

  @override
  ConsumerState<CaissePage> createState() => _CaissePageState();
}

class _CaissePageState extends ConsumerState<CaissePage> {
  final _recherche = TextEditingController();
  Timer? _delai;
  String _q = '';

  @override
  void dispose() {
    _delai?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  void _surRecherche(String texte) {
    _delai?.cancel();
    _delai = Timer(const Duration(milliseconds: 300), () => setState(() => _q = texte.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final produits = ref.watch(caisseProduitsProvider(_q));
    final panier = ref.watch(panierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.caisseTitre),
        actions: [
          if (!panier.vide)
            TextButton(
              key: const Key('bouton-vider-panier'),
              onPressed: () => ref.read(panierProvider.notifier).vider(),
              child: Text(context.t.caisseVider),
            ),
        ],
      ),
      body: ContenuCentre(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.s),
              child: TextField(
                key: const Key('recherche-caisse'),
                controller: _recherche,
                onChanged: _surRecherche,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.t.caisseRecherche,
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bordure)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bordure)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Couleurs.bleu, width: 2)),
                ),
              ),
            ),
            Expanded(
              child: produits.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EtatErreur(
                  message: e is ApiException ? e.message : context.t.communChargementImpossible,
                  onRetry: () => ref.invalidate(caisseProduitsProvider(_q)),
                ),
                data: (page) => page.items.isEmpty
                    ? EtatVide(
                        icone: Icons.search_off_rounded,
                        titre: _q.isEmpty ? context.t.caisseAucunProduit : context.t.produitsAucunCorrespond,
                        message: _q.isEmpty ? context.t.caisseCreerProduits : context.t.caisseAutreNom,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, 110),
                        itemCount: page.items.length + (page.aSuite ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: Espace.s),
                        itemBuilder: (context, i) => i >= page.items.length
                            ? Padding(
                                padding: EdgeInsets.all(Espace.m),
                                child: Center(child: Text(context.t.caissePrecisezProduits)),
                              )
                            : _LigneProduit(page.items[i]),
                      ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: panier.vide
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.m),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Couleurs.bordure))),
                child: ContenuCentre(
                  hauteurAuContenu: true,
                  child: FilledButton(
                    key: const Key('bouton-voir-panier'),
                    onPressed: () => context.push('/ventes/encaisser'),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                          child: Text('${panier.nombreArticles}', key: const Key('panier-nombre')),
                        ),
                        const SizedBox(width: Espace.m),
                        Expanded(child: Text(context.t.caisseVoirPanier)),
                        Text(formatFcfa(panier.total), key: const Key('panier-total')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _LigneProduit extends ConsumerWidget {
  const _LigneProduit(this.produit);

  final Produit produit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final panier = ref.watch(panierProvider);
    final ligne = panier.lignes.where((l) => l.produit.id == produit.id).firstOrNull;
    final rupture = produit.stockActuel <= 0;
    final c = EtatBadge.couleur(produit.etat);

    void ajouter() => ref.read(panierProvider.notifier).ajouter(produit);

    // La zone d'information est cliquable ; les boutons +/− sont à côté, jamais imbriqués dans elle :
    // des contrôles imbriqués seraient cachés aux lecteurs d'écran.
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.grand),
        side: BorderSide(color: ligne != null ? Couleurs.bleu : Couleurs.bordure, width: ligne != null ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: Key('caisse-produit-${produit.id}'),
              onTap: rupture ? null : ajouter,
              child: Opacity(
                opacity: rupture ? 0.55 : 1,
                child: Padding(
                  padding: const EdgeInsets.all(Espace.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(produit.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall),
                      const SizedBox(height: 2),
                      Text(formatFcfa(produit.prixVente),
                          style: texte.bodyMedium?.copyWith(color: Couleurs.bleuProfond, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        rupture ? context.t.caisseRuptureStock : context.t.caisseStockDe('${formatQuantite(produit.stockActuel)} ${libelleUnite(context, produit.unite)}'),
                        style: texte.bodySmall?.copyWith(color: produit.etat == EtatStock.ok ? Couleurs.texteDiscret : c),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: Espace.m),
            child: ligne == null
                ? IconButton.filledTonal(
                    key: Key('ajouter-${produit.id}'),
                    tooltip: rupture ? context.t.caisseRuptureStock : context.t.caisseAjouterPanier,
                    onPressed: rupture ? null : ajouter,
                    icon: Icon(rupture ? Icons.block_rounded : Icons.add_rounded),
                  )
                : _Quantite(produit: produit, quantite: ligne.quantite),
          ),
        ],
      ),
    );
  }
}

/// Sélecteur de quantité − / valeur / + (la valeur est modifiable au clavier : 2,5 kg).
class _Quantite extends ConsumerWidget {
  const _Quantite({required this.produit, required this.quantite});

  final Produit produit;
  final double quantite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(panierProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          key: Key('moins-${produit.id}'),
          onPressed: () => notifier.definirQuantite(produit.id, quantite - 1),
          icon: const Icon(Icons.remove_rounded),
        ),
        InkWell(
          onTap: () async {
            final v = await demanderQuantite(context, produit, quantite);
            if (v != null) notifier.definirQuantite(produit.id, v);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espace.m, vertical: Espace.s),
            child: Text(formatQuantite(quantite), key: Key('quantite-${produit.id}'), style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        IconButton.filled(
          key: Key('plus-${produit.id}'),
          onPressed: quantite >= produit.stockActuel ? null : () => notifier.definirQuantite(produit.id, quantite + 1),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

/// Saisie d'une quantité décimale (ex. 2,5 kg). Retourne `null` si annulé ; 0 retire la ligne.
Future<double?> demanderQuantite(BuildContext context, Produit produit, double actuelle) =>
    showDialog<double>(context: context, builder: (_) => _DialogueQuantite(produit: produit, actuelle: actuelle));

/// Le dialogue possède son champ de texte : il est détruit avec lui, après la fin de l'animation de fermeture
/// (le détruire plus tôt provoquait « controller utilisé après destruction »).
class _DialogueQuantite extends StatefulWidget {
  const _DialogueQuantite({required this.produit, required this.actuelle});

  final Produit produit;
  final double actuelle;

  @override
  State<_DialogueQuantite> createState() => _DialogueQuantiteState();
}

class _DialogueQuantiteState extends State<_DialogueQuantite> {
  late final _controleur = TextEditingController(text: formatQuantite(widget.actuelle));
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final produit = widget.produit;
    return AlertDialog(
      title: Text(produit.nom),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('champ-quantite-vente'),
          controller: _controleur,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: context.t.caisseQuantite, suffixText: produit.unite, helperText: context.t.caisseDisponible(formatQuantite(produit.stockActuel))),
          validator: (v) {
            final n = parseNombre(v ?? '');
            if (n == null || n < 0) return context.t.erreurNombre;
            if (n > produit.stockActuel) return context.t.caisseResteSeulement(formatQuantite(produit.stockActuel));
            return null;
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.communAnnuler)),
        FilledButton(
          key: const Key('valider-quantite'),
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          onPressed: () {
            if (_formKey.currentState!.validate()) Navigator.pop(context, parseNombre(_controleur.text));
          },
          child: Text(context.t.communValider),
        ),
      ],
    );
  }
}
