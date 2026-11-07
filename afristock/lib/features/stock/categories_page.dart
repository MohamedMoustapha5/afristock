import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'models.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';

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
        title: Text('Supprimer « ${c.nom} » ?'),
        content: Text(c.produitsCount > 0
            ? 'Les ${c.produitsCount} produits de cette catégorie seront conservés, sans catégorie.'
            : 'Cette catégorie est vide.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(
            key: const Key('confirmer-suppression-categorie'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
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
      appBar: AppBar(title: const Text('Catégories')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('bouton-nouvelle-categorie'),
        onPressed: () => _saisir(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Catégorie'),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e is ApiException ? e.message : 'Chargement impossible.')),
        data: (liste) => liste.isEmpty
            ? const Center(child: Text('Aucune catégorie.\nAppuyez sur « Catégorie » pour en créer une.', textAlign: TextAlign.center))
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: liste.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final c = liste[i];
                  return ListTile(
                    key: Key('categorie-${c.id}'),
                    title: Text(c.nom),
                    subtitle: Text('${c.produitsCount} produit${c.produitsCount > 1 ? 's' : ''}'),
                    onTap: () => _saisir(context, ref, existante: c),
                    trailing: IconButton(
                      tooltip: 'Supprimer',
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
        title: Text(widget.nomInitial == null ? 'Nouvelle catégorie' : 'Renommer la catégorie'),
        content: Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('champ-nom-categorie'),
            controller: _controleur,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nom'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
            onFieldSubmitted: (_) => _valider(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(key: const Key('valider-categorie'), onPressed: _valider, child: const Text('Enregistrer')),
        ],
      );

  void _valider() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _controleur.text.trim());
  }
}
