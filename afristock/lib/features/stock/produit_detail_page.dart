import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'models.dart';
import 'produit_form_page.dart';
import 'stock_dialogs.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';
import 'widgets/etat_badge.dart';

class ProduitDetailPage extends ConsumerWidget {
  const ProduitDetailPage({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final produit = ref.watch(produitProvider(id));
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutGerer = session?.peut('produits.gerer') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(produit.valueOrNull?.nom ?? 'Produit', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (peutGerer && produit.hasValue)
            IconButton(
              key: const Key('bouton-modifier-produit'),
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ProduitFormPage(produit: produit.value),
                ));
              },
            ),
          const SizedBox(width: Espace.xs),
        ],
      ),
      body: produit.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EtatErreur(
          message: e is ApiException ? e.message : 'Chargement impossible.',
          onRetry: () => ref.invalidate(produitProvider(id)),
        ),
        data: (p) => ContenuCentre(
          child: _Contenu(
            produit: p,
            peutStock: session?.peut('stock.gerer') ?? false,
            peutGerer: peutGerer,
            peutHistorique: (session?.peut('stock.gerer') ?? false) || (session?.peut('rapports.voir') ?? false),
          ),
        ),
      ),
    );
  }
}

class _Contenu extends ConsumerWidget {
  const _Contenu({
    required this.produit,
    required this.peutStock,
    required this.peutGerer,
    required this.peutHistorique,
  });

  final Produit produit;
  final bool peutStock;
  final bool peutGerer;
  final bool peutHistorique;

  Future<void> _archiverOuRestaurer(BuildContext context, WidgetRef ref) async {
    final archiver = produit.actif;
    final confirme = archiver
        ? await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Archiver ce produit ?'),
              content: const Text(
                  'Il n\'apparaîtra plus dans les listes ni dans les ventes. Son historique est conservé et vous pourrez le restaurer.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
                FilledButton(
                  key: const Key('confirmer-archivage'),
                  style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Archiver'),
                ),
              ],
            ),
          )
        : true;
    if (confirme != true) return;

    try {
      final repo = ref.read(stockRepositoryProvider);
      archiver ? await repo.archiver(produit.id) : await repo.restaurer(produit.id);
      actualiserStock(ref, produitId: produit.id);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
      children: [
        if (!produit.actif)
          Container(
            margin: const EdgeInsets.only(bottom: Espace.m),
            padding: const EdgeInsets.all(Espace.m),
            decoration: BoxDecoration(color: const Color(0xFFEDF0F5), borderRadius: BorderRadius.circular(Rayon.moyen)),
            child: const Row(children: [
              Icon(Icons.archive_outlined, color: Couleurs.texteSecondaire),
              SizedBox(width: Espace.s),
              Text('Produit archivé'),
            ]),
          ),
        _CarteStock(produit),
        const SizedBox(height: Espace.m),
        Card(
          child: Column(
            children: [
              _Info('Prix de vente', formatFcfa(produit.prixVente), accent: true),
              if (produit.prixAchat != null) _Info("Prix d'achat", formatFcfa(produit.prixAchat!)),
              if (produit.reference != null) _Info('Référence', produit.reference!),
              if (produit.categorieNom != null) _Info('Catégorie', produit.categorieNom!, dernier: true),
            ],
          ),
        ),
        if (peutStock && produit.actif) ...[
          const SizedBox(height: Espace.l),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('bouton-entree-stock'),
                  onPressed: () => ouvrirEntreeStock(context, produit),
                  icon: const Icon(Icons.add_box_outlined),
                  label: const Text('Entrée'),
                ),
              ),
              const SizedBox(width: Espace.m),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('bouton-ajuster-stock'),
                  onPressed: () => ouvrirAjustement(context, produit),
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Ajuster'),
                ),
              ),
            ],
          ),
        ],
        if (peutHistorique) ...[
          const SizedBox(height: Espace.xl),
          const SectionTitre('Historique des mouvements'),
          _Historique(produit.id),
        ],
        if (peutGerer) ...[
          const SizedBox(height: Espace.xl),
          Center(
            child: TextButton.icon(
              key: const Key('bouton-archiver'),
              style: TextButton.styleFrom(foregroundColor: produit.actif ? Couleurs.danger : Couleurs.bleuProfond),
              onPressed: () => _archiverOuRestaurer(context, ref),
              icon: Icon(produit.actif ? Icons.archive_outlined : Icons.unarchive_outlined),
              label: Text(produit.actif ? 'Archiver le produit' : 'Restaurer le produit'),
            ),
          ),
        ],
      ],
    );
  }
}

/// Stock actuel en grand, avec une jauge par rapport au seuil d'alerte.
class _CarteStock extends StatelessWidget {
  const _CarteStock(this.produit);

  final Produit produit;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final c = EtatBadge.couleur(produit.etat);
    // La jauge est pleine à 3 × le seuil : un stock « confortable » remplit la barre.
    final repere = produit.seuilAlerte > 0 ? produit.seuilAlerte * 3 : null;
    final niveau = repere == null ? null : (produit.stockActuel / repere).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espace.xl),
        child: Column(
          children: [
            Text('Stock actuel', style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: Espace.xs),
            Text(
              '${formatQuantite(produit.stockActuel)} ${produit.unite}',
              key: const Key('stock-actuel'),
              style: texte.headlineMedium?.copyWith(color: produit.etat == EtatStock.ok ? Couleurs.texte : c),
            ),
            const SizedBox(height: Espace.s),
            if (produit.etat == EtatStock.ok)
              const Pastille('Stock suffisant', couleur: Couleurs.succes, icone: Icons.check_rounded)
            else
              EtatBadge(produit.etat),
            if (niveau != null) ...[
              const SizedBox(height: Espace.l),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: niveau,
                  minHeight: 9,
                  backgroundColor: c.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(c),
                ),
              ),
              const SizedBox(height: Espace.s),
              Text(
                "Alerte à ${formatQuantite(produit.seuilAlerte)} ${produit.unite}",
                style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.libelle, this.valeur, {this.accent = false, this.dernier = false});

  final String libelle;
  final String valeur;
  final bool accent;
  final bool dernier;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: 13),
      decoration: BoxDecoration(
        border: dernier ? null : const Border(bottom: BorderSide(color: Couleurs.bordure)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
          Flexible(
            child: Text(
              valeur,
              textAlign: TextAlign.end,
              style: texte.titleSmall?.copyWith(color: accent ? Couleurs.bleuProfond : Couleurs.texte),
            ),
          ),
        ],
      ),
    );
  }
}

class _Historique extends ConsumerWidget {
  const _Historique(this.produitId);

  final int produitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mouvements = ref.watch(mouvementsProvider(produitId));

    return mouvements.when(
      loading: () => const Padding(padding: EdgeInsets.all(Espace.l), child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Text(e is ApiException ? e.message : 'Historique indisponible.'),
      data: (page) => page.items.isEmpty
          ? const Card(
              child: Padding(
                padding: EdgeInsets.all(Espace.l),
                child: Text('Aucun mouvement.', style: TextStyle(color: Couleurs.texteSecondaire)),
              ),
            )
          : Card(
              child: Column(
                children: [
                  for (var i = 0; i < page.items.length; i++)
                    _LigneMouvement(page.items[i], dernier: i == page.items.length - 1),
                ],
              ),
            ),
    );
  }
}

class _LigneMouvement extends StatelessWidget {
  const _LigneMouvement(this.m, {required this.dernier});

  final Mouvement m;
  final bool dernier;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final entree = m.quantite > 0;
    final c = entree ? Couleurs.succes : Couleurs.danger;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
      decoration: BoxDecoration(
        border: dernier ? null : const Border(bottom: BorderSide(color: Couleurs.bordure)),
      ),
      child: Row(
        children: [
          IconeTeintee(entree ? Icons.south_west_rounded : Icons.north_east_rounded, couleur: c, taille: 36),
          const SizedBox(width: Espace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${m.type.libelle} · ${entree ? '+' : ''}${formatQuantite(m.quantite)}', style: texte.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    formatDateHeure(m.date),
                    if (m.utilisateur != null) m.utilisateur!,
                    if (m.motif != null && m.motif!.isNotEmpty) m.motif!,
                  ].join(' · '),
                  style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret),
                ),
              ],
            ),
          ),
          const SizedBox(width: Espace.s),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Pas de flèche « → » : Poppins n'a pas ce glyphe (carré vide sans police de secours).
              Text(formatQuantite(m.stockApres), style: texte.titleSmall),
              Text('en stock', style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
            ],
          ),
        ],
      ),
    );
  }
}
