import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'models.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';
import '../../core/langue.dart';

/// Gestion des catégories de produits (STK-02).
class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  Future<void> _saisir(BuildContext context, WidgetRef ref, {Categorie? existante}) async {
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => _SaisieNom(nomInitial: existante?.nom),
    );
    if (nom == null) return;

    try {
      final repo = ref.read(stockRepositoryProvider);
      existante == null ? await repo.creerCategorie(nom) : await repo.renommerCategorie(existante.id, nom);
      ref.invalidate(categoriesProvider);
      ref.invalidate(produitsProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.fieldErrors['nom'] ?? e.message)));
      }
    }
  }

  Future<void> _supprimer(BuildContext context, WidgetRef ref, Categorie c) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t.categorieSupprimerTitre(c.nom)),
        content: Text(c.produitsCount > 0
            ? context.t.categorieProduitsConserves(c.produitsCount)
            : context.t.categorieVide),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t.communAnnuler)),
          FilledButton(
            key: const Key('confirmer-suppression-categorie'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t.communSupprimer),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await ref.read(stockRepositoryProvider).supprimerCategorie(c.id);
      ref.invalidate(categoriesProvider);
      ref.invalidate(produitsProvider);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.t.produitsCategories)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // plusieurs boutons dans les onglets : pas d'étiquette d'animation commune
        key: const Key('bouton-nouvelle-categorie'),
        onPressed: () => _saisir(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.t.categorieBouton),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e is ApiException ? e.message : context.t.communChargementImpossible)),
        data: (liste) => liste.isEmpty
            ? Center(child: Text(context.t.categoriesAucune, textAlign: TextAlign.center))
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: liste.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final c = liste[i];
                  return ListTile(
                    key: Key('categorie-${c.id}'),
                    title: Text(c.nom),
                    subtitle: Text(context.t.produitsCompte(c.produitsCount)),
                    onTap: () => _saisir(context, ref, existante: c),
                    trailing: IconButton(
                      tooltip: context.t.communSupprimer,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _supprimer(context, ref, c),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _SaisieNom extends StatefulWidget {
  const _SaisieNom({this.nomInitial});

  final String? nomInitial;

  @override
  State<_SaisieNom> createState() => _SaisieNomState();
}

class _SaisieNomState extends State<_SaisieNom> {
  late final _controleur = TextEditingController(text: widget.nomInitial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.nomInitial == null ? context.t.categorieNouvelle : context.t.categorieRenommer),
        content: Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('champ-nom-categorie'),
            controller: _controleur,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: context.t.communNom),
            validator: (v) => (v == null || v.trim().isEmpty) ? context.t.communObligatoire : null,
            onFieldSubmitted: (_) => _valider(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.communAnnuler)),
          FilledButton(key: const Key('valider-categorie'), onPressed: _valider, child: Text(context.t.communEnregistrer)),
        ],
      );

  void _valider() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _controleur.text.trim());
  }
}
