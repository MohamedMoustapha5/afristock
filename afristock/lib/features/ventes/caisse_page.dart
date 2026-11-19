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
import 'client_picker.dart';
import '../stock/stock_providers.dart';
import '../../core/images.dart';
import 'panier.dart';
import '../../core/langue.dart';

/// Produits proposés à la caisse, filtrés par la recherche (30 premiers résultats).
final caisseProduitsProvider = FutureProvider.autoDispose.family<Resultats<Produit>, ({String q, int? categorieId})>(
  (ref, f) => ref.watch(stockRepositoryProvider).produits(q: f.q, categorieId: f.categorieId),
);

/// Mode de paiement préchoisi dans le bandeau du bas : « especes », « mobile » ou « credit ».
final modeRapideProvider = StateProvider<String>((ref) => 'especes');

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
  int? _categorieId;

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
    final produits = ref.watch(caisseProduitsProvider((q: _q, categorieId: _categorieId)));
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Categorie>[];
    final panier = ref.watch(panierProvider);
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const SizedBox.shrink(),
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
              padding: const EdgeInsets.fromLTRB(Espace.l, 0, Espace.l, Espace.m),
              child: Row(children: [
                Expanded(child: Text(context.t.caisseTitre, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit))),
                InkWell(
                  key: const Key('caisse-client'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    final r = await choisirClient(context);
                    if (r != null) ref.read(panierProvider.notifier).choisirClient(r.client);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFFDCE9FD), borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      context.t.caisseClient(panier.client?.nom ?? context.t.caisseComptoir),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E40AF)),
                    ),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Espace.l, 0, Espace.l, Espace.m),
              child: TextField(
                key: const Key('recherche-caisse'),
                controller: _recherche,
                onChanged: _surRecherche,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(hintText: context.t.caisseRecherche),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Espace.l),
                children: [
                  _PuceFiltre(cle: const Key('categorie-toutes'), libelle: context.t.filtreTous, actif: _categorieId == null, onTap: () => setState(() => _categorieId = null)),
                  for (final c in categories)
                    _PuceFiltre(cle: Key('categorie-${c.id}'), libelle: c.nom, actif: _categorieId == c.id, onTap: () => setState(() => _categorieId = c.id)),
                ],
              ),
            ),
            Expanded(
              child: produits.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EtatErreur(
                  message: e is ApiException ? e.message : context.t.communChargementImpossible,
                  onRetry: () => ref.invalidate(caisseProduitsProvider((q: _q, categorieId: _categorieId))),
                ),
                data: (page) => page.items.isEmpty
                    ? EtatVide(
                        icone: Icons.search_off_rounded,
                        titre: _q.isEmpty ? context.t.caisseAucunProduit : context.t.produitsAucunCorrespond,
                        message: _q.isEmpty ? context.t.caisseCreerProduits : context.t.caisseAutreNom,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.l),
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
      bottomNavigationBar: panier.vide ? null : _BandeauPanier(panier: panier),
    );
  }
}

/// Puce de filtre (catégorie) : navy quand elle est active, blanche sinon.
class _PuceFiltre extends StatelessWidget {
  const _PuceFiltre({required this.cle, required this.libelle, required this.actif, required this.onTap});

  final Key cle;
  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: Espace.s),
        child: ChoiceChip(key: cle, label: Text(libelle), selected: actif, onSelected: (_) => onTap()),
      );
}

/// Bandeau du bas : articles, remise, total, mode de paiement rapide et bouton « Encaisser ».
class _BandeauPanier extends ConsumerWidget {
  const _BandeauPanier({required this.panier});

  final Panier panier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final mode = ref.watch(modeRapideProvider);
    final gris = texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x1A0B2A5B), blurRadius: 18, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: ContenuCentre(
          hauteurAuContenu: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.l, Espace.l, Espace.m),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(context.t.caisseNArticles(panier.nombreArticles), key: const Key('panier-nombre'), style: gris),
                Text(context.t.caisseRemiseMontant(formatFcfa(panier.remise)), style: gris),
              ]),
              const SizedBox(height: Espace.xs),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text(context.t.caisseTotal, style: texte.titleMedium),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: formatNombre(panier.total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Couleurs.nuit)),
                    const TextSpan(text: ' FCFA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Couleurs.texteSecondaire)),
                  ]),
                  key: const Key('panier-total'),
                ),
              ]),
              const SizedBox(height: Espace.m),
              Wrap(spacing: Espace.s, children: [
                for (final (code, libelle) in [
                  ('especes', context.t.modeEspeces),
                  ('mobile', context.t.caisseMobileMoney),
                  ('credit', context.t.caisseCredit),
                ])
                  ChoiceChip(
                    key: Key('mode-rapide-$code'),
                    label: Text(libelle),
                    selected: mode == code,
                    onSelected: (_) => ref.read(modeRapideProvider.notifier).state = code,
                  ),
              ]),
              const SizedBox(height: Espace.m),
              FilledButton(
                key: const Key('bouton-voir-panier'),
                onPressed: () => context.push('/ventes/encaisser', extra: mode),
                child: Text(context.t.caisseEncaisser),
              ),
            ]),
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

    void ajouter() => ref.read(panierProvider.notifier).ajouter(produit);

    const tuile = SizedBox(
      width: 54,
      height: 54,
      child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFFEAF1FD), borderRadius: BorderRadius.all(Radius.circular(14)))),
    );

    // La zone d'information est cliquable ; les boutons +/− sont à côté, jamais imbriqués dans elle :
    // des contrôles imbriqués seraient cachés aux lecteurs d'écran.
    return Card(
      clipBehavior: Clip.antiAlias,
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
                  child: Row(children: [
                    ImageApi(adresse: produit.photoUrl, taille: 54, rayon: 14, repli: tuile),
                    const SizedBox(width: Espace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(produit.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text(formatFcfa(produit.prixVente), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                          if (rupture)
                            Text(context.t.caisseRuptureStock, style: texte.bodySmall?.copyWith(color: Couleurs.danger, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: Espace.m),
            child: ligne == null
                ? _BoutonRond(
                    cle: Key('ajouter-${produit.id}'),
                    icone: rupture ? Icons.block_rounded : Icons.add_rounded,
                    plein: true,
                    infobulle: rupture ? context.t.caisseRuptureStock : context.t.caisseAjouterPanier,
                    onPressed: rupture ? null : ajouter,
                  )
                : _Quantite(produit: produit, quantite: ligne.quantite),
          ),
        ],
      ),
    );
  }
}

/// Petit bouton carré arrondi : plein (bleu) pour « + », contour pour « − ».
class _BoutonRond extends StatelessWidget {
  const _BoutonRond({required this.cle, required this.icone, required this.plein, required this.onPressed, this.infobulle});

  final Key cle;
  final IconData icone;
  final bool plein;
  final VoidCallback? onPressed;
  final String? infobulle;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 42,
        height: 42,
        child: IconButton(
          key: cle,
          tooltip: infobulle,
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icone, size: 22),
          style: IconButton.styleFrom(
            backgroundColor: plein ? Couleurs.bleu : Colors.white,
            foregroundColor: plein ? Colors.white : Couleurs.nuit,
            disabledBackgroundColor: plein ? const Color(0xFFC9D3E0) : Colors.white,
            side: plein ? null : const BorderSide(color: Couleurs.bordureChamp),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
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
        _BoutonRond(
          cle: Key('moins-${produit.id}'),
          icone: Icons.remove_rounded,
          plein: false,
          onPressed: () => notifier.definirQuantite(produit.id, quantite - 1),
        ),
        InkWell(
          onTap: () async {
            final v = await demanderQuantite(context, produit, quantite);
            if (v != null) notifier.definirQuantite(produit.id, v);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espace.m, vertical: Espace.s),
            child: Text(formatQuantite(quantite), key: Key('quantite-${produit.id}'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
        _BoutonRond(
          cle: Key('plus-${produit.id}'),
          icone: Icons.add_rounded,
          plein: true,
          onPressed: quantite >= produit.stockActuel ? null : () => notifier.definirQuantite(produit.id, quantite + 1),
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
