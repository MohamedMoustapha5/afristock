import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'models.dart';
import 'stock_providers.dart';
import 'widgets/etat_badge.dart';
import '../../core/langue.dart';

class ProduitsPage extends ConsumerStatefulWidget {
  const ProduitsPage({super.key});

  @override
  ConsumerState<ProduitsPage> createState() => _ProduitsPageState();
}

class _ProduitsPageState extends ConsumerState<ProduitsPage> {
  final _recherche = TextEditingController();
  final _defilement = ScrollController();
  Timer? _delai;

  @override
  void initState() {
    super.initState();
    _defilement.addListener(() {
      if (_defilement.position.pixels > _defilement.position.maxScrollExtent - 300) {
        ref.read(produitsProvider.notifier).chargerPlus();
      }
    });
  }

  @override
  void dispose() {
    _delai?.cancel();
    _recherche.dispose();
    _defilement.dispose();
    super.dispose();
  }

  void _modifierFiltre(FiltreProduits Function(FiltreProduits) f) {
    final notifier = ref.read(filtreProduitsProvider.notifier);
    notifier.definir(f(ref.read(filtreProduitsProvider)));
  }

  /// Évite un appel à l'API à chaque lettre tapée.
  void _surRecherche(String texte) {
    _delai?.cancel();
    _delai = Timer(const Duration(milliseconds: 350), () => _modifierFiltre((f) => f.copie(q: texte.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutGerer = session?.peut('produits.gerer') ?? false;
    final filtre = ref.watch(filtreProduitsProvider);
    final produits = ref.watch(produitsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Categorie>[];
    final categorieActive = categories.where((c) => c.id == filtre.categorieId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(filtre.archives ? context.t.produitsTitreArchives : context.t.navProduits),
        actions: [
          if (peutGerer)
            IconButton(
              key: const Key('bouton-categories'),
              tooltip: context.t.produitsCategories,
              icon: const Icon(Icons.category_outlined),
              onPressed: () => context.push('/categories'),
            ),
          if (peutGerer)
            IconButton(
              tooltip: filtre.archives ? context.t.produitsVoirActifs : context.t.produitsVoirArchives,
              icon: Icon(filtre.archives ? Icons.inventory_2_outlined : Icons.archive_outlined),
              onPressed: () => _modifierFiltre((f) => f.copie(archives: !f.archives)),
            ),
          const SizedBox(width: Espace.xs),
        ],
      ),
      floatingActionButton: peutGerer && !filtre.archives
          ? FloatingActionButton.extended(
              key: const Key('bouton-nouveau-produit'),
              onPressed: () => context.push('/produits/nouveau'),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.t.produitsBoutonProduit),
            )
          : null,
      body: ContenuCentre(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.s),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('recherche-produit'),
                      controller: _recherche,
                      onChanged: _surRecherche,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: context.t.produitsRecherche,
                        prefixIcon: const Icon(Icons.search_rounded),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: const BorderSide(color: Couleurs.bordure),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: const BorderSide(color: Couleurs.bordure),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide(color: Couleurs.bleu, width: 2),
                        ),
                      ),
                    ),
                  ),
                  _FiltreCategorie(
                    choisie: filtre.categorieId,
                    onChoix: (id) => _modifierFiltre((f) => f.copie(categorieId: id)),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: Espace.m),
              child: Row(
                children: [
                  for (final (libelle, etat) in [
                    (context.t.filtreTous, null),
                    (context.t.filtreASurveiller, 'alerte'),
                    (context.t.filtreEnRupture, 'rupture'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Espace.xs),
                      child: ChoiceChip(
                        label: Text(libelle),
                        selected: filtre.etat == etat,
                        showCheckmark: false,
                        onSelected: (_) => _modifierFiltre((f) => f.copie(etat: etat)),
                      ),
                    ),
                  // Catégorie active : pastille que l'on peut retirer d'un geste.
                  if (categorieActive != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Espace.xs),
                      child: InputChip(
                        key: const Key('categorie-active'),
                        avatar: const Icon(Icons.category_outlined, size: 16, color: Couleurs.bleuProfond),
                        label: Text(categorieActive.nom),
                        backgroundColor: Couleurs.bleuClair,
                        side: BorderSide(color: Couleurs.bleu.withValues(alpha: 0.4)),
                        onDeleted: () => _modifierFiltre((f) => f.copie(categorieId: null)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Espace.s),
            Expanded(
              child: produits.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EtatErreur(
                  message: e is ApiException ? e.message : context.t.communChargementImpossible,
                  onRetry: () => ref.invalidate(produitsProvider),
                ),
                data: (liste) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(produitsProvider);
                    await ref.read(produitsProvider.future);
                  },
                  child: liste.items.isEmpty
                      ? ListView(children: [_Vide(filtre: filtre, peutGerer: peutGerer)])
                      : ListView.separated(
                          controller: _defilement,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, 96),
                          itemCount: liste.items.length + (liste.aSuite ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(height: Espace.s),
                          itemBuilder: (context, i) => i >= liste.items.length
                              ? const Padding(
                                  padding: EdgeInsets.all(Espace.l),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              : _CarteProduit(liste.items[i]),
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

/// Pastille « Catégorie » : ouvre un menu avec les catégories de l'entreprise (STK-06).
class _FiltreCategorie extends ConsumerWidget {
  const _FiltreCategorie({required this.choisie, required this.onChoix});

  final int? choisie;
  final void Function(int?) onChoix;

  static const _toutes = -1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Categorie>[];
    if (categories.isEmpty) return const SizedBox.shrink();

    final active = categories.any((c) => c.id == choisie);

    // Bouton carré à droite de la recherche : toujours visible, même sur un petit écran.
    return Padding(
      padding: const EdgeInsets.only(left: Espace.s),
      child: PopupMenuButton<int>(
        key: const Key('filtre-categorie'),
        tooltip: context.t.produitsFiltrerCategorie,
        onSelected: (id) => onChoix(id == _toutes ? null : id),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen)),
        itemBuilder: (_) => [
          PopupMenuItem(value: _toutes, child: Text(context.t.produitsToutesCategories)),
          for (final c in categories) PopupMenuItem(value: c.id, child: Text(c.nom)),
        ],
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: active ? Couleurs.bleuClair : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: active ? Couleurs.bleu.withValues(alpha: 0.5) : Couleurs.bordure),
          ),
          child: Icon(Icons.tune_rounded, color: active ? Couleurs.bleuProfond : Couleurs.texteSecondaire),
        ),
      ),
    );
  }
}

class _CarteProduit extends StatelessWidget {
  const _CarteProduit(this.produit);

  final Produit produit;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final c = EtatBadge.couleur(produit.etat);
    final alerte = produit.etat != EtatStock.ok;

    return Card(
      key: Key('produit-${produit.id}'),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.grand),
        side: BorderSide(color: alerte ? c.withValues(alpha: 0.35) : Couleurs.bordure),
      ),
      child: InkWell(
        onTap: () => context.push('/produits/${produit.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              _Initiale(produit.nom, alerte ? c : Couleurs.bleu),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(produit.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (produit.reference != null) produit.reference!,
                        if (produit.categorieNom != null) produit.categorieNom!,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
                    ),
                    const SizedBox(height: 4),
                    Text(formatFcfa(produit.prixVente),
                        style: texte.bodyMedium?.copyWith(color: Couleurs.bleuProfond, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: Espace.s),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatQuantite(produit.stockActuel)} ${libelleUnite(context, produit.unite)}',
                    style: texte.titleSmall?.copyWith(color: alerte ? c : Couleurs.texte),
                  ),
                  const SizedBox(height: 4),
                  EtatBadge(produit.etat),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastille avec la première lettre du produit, teintée selon son état.
class _Initiale extends StatelessWidget {
  const _Initiale(this.nom, this.couleur);

  final String nom;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: couleur.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
        child: Text(
          nom.isEmpty ? '?' : nom.characters.first.toUpperCase(),
          style: TextStyle(color: couleur, fontSize: 19, fontWeight: FontWeight.w700),
        ),
      );
}

class _Vide extends StatelessWidget {
  const _Vide({required this.filtre, required this.peutGerer});

  final FiltreProduits filtre;
  final bool peutGerer;

  @override
  Widget build(BuildContext context) {
    final filtre_ = filtre.q.isNotEmpty || filtre.etat != null || filtre.archives || filtre.categorieId != null;
    return EtatVide(
      icone: filtre_ ? Icons.search_off_rounded : Icons.inventory_2_outlined,
      titre: filtre_ ? context.t.produitsAucunCorrespond : context.t.produitsAucunPourLeMoment,
      message: filtre_
          ? context.t.produitsEssayerAutre
          : peutGerer
              ? context.t.produitsAjouterPremier
              : null,
    );
  }
}
