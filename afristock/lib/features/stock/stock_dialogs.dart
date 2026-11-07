import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'models.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';

/// Ouvre la feuille d'entrée de stock (approvisionnement, STK-03). Retourne `true` si enregistré.
Future<bool> ouvrirEntreeStock(BuildContext context, Produit produit) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EntreeSheet(produit),
    ) ??
    false;

/// Ouvre la feuille d'ajustement / inventaire / casse (STK-05). Retourne `true` si enregistré.
Future<bool> ouvrirAjustement(BuildContext context, Produit produit) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AjustementSheet(produit),
    ) ??
    false;

/// Enveloppe commune : remonte avec le clavier, titre et bandeau d'erreur.
class _Feuille extends StatelessWidget {
  const _Feuille({required this.titre, required this.enfants});

  final String titre;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(titre, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              ...enfants,
            ],
          ),
        ),
      );
}

class _EntreeSheet extends ConsumerStatefulWidget {
  const _EntreeSheet(this.produit);

  final Produit produit;

  @override
  ConsumerState<_EntreeSheet> createState() => _EntreeSheetState();
}

class _EntreeSheetState extends ConsumerState<_EntreeSheet> {
  final _formKey = GlobalKey<FormState>();
  final _quantite = TextEditingController();
  late final _prixAchat = TextEditingController(text: widget.produit.prixAchat?.toString() ?? '');
  final _motif = TextEditingController();
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    _quantite.dispose();
    _prixAchat.dispose();
    _motif.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      await ref.read(stockRepositoryProvider).entree(
            produitId: widget.produit.id,
            quantite: parseNombre(_quantite.text)!,
            prixAchat: parseMontant(_prixAchat.text),
            motif: _motif.text.trim(),
          );
      actualiserStock(ref, produitId: widget.produit.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreursChamps = e.fieldErrors;
        _erreur = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produit;
    return _Feuille(
      titre: 'Entrée de stock',
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${p.nom} — stock actuel : ${formatQuantite(p.stockActuel)} ${p.unite}'),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('champ-quantite'),
                controller: _quantite,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Quantité reçue', suffixText: p.unite),
                validator: (v) {
                  final n = parseNombre(v ?? '');
                  if (n == null || n <= 0) return 'Saisissez une quantité supérieure à 0';
                  return _erreursChamps['quantite'];
                },
              ),
              if (p.prixAchat != null) ...[
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('champ-prix-achat-entree'),
                  controller: _prixAchat,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Prix d'achat unitaire", suffixText: 'FCFA'),
                  validator: (v) =>
                      (v != null && v.trim().isNotEmpty && parseMontant(v) == null) ? 'Montant entier en FCFA' : null,
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-motif'),
                controller: _motif,
                decoration: const InputDecoration(labelText: 'Note (fournisseur, bon de livraison…)'),
              ),
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-valider-entree'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Text("Enregistrer l'entrée"),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Mode { inventaire, casse }

class _AjustementSheet extends ConsumerStatefulWidget {
  const _AjustementSheet(this.produit);

  final Produit produit;

  @override
  ConsumerState<_AjustementSheet> createState() => _AjustementSheetState();
}

class _AjustementSheetState extends ConsumerState<_AjustementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _valeur = TextEditingController();
  final _motif = TextEditingController();
  _Mode _mode = _Mode.inventaire;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    _valeur.dispose();
    _motif.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    final nombre = parseNombre(_valeur.text)!;
    try {
      await ref.read(stockRepositoryProvider).ajuster(
            produitId: widget.produit.id,
            type: _mode == _Mode.casse ? 'casse' : 'ajustement',
            motif: _motif.text.trim(),
            quantite: _mode == _Mode.casse ? nombre : null,
            stockConstate: _mode == _Mode.inventaire ? nombre : null,
          );
      actualiserStock(ref, produitId: widget.produit.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreursChamps = e.fieldErrors;
        _erreur = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produit;
    final inventaire = _mode == _Mode.inventaire;

    return _Feuille(
      titre: 'Ajuster le stock',
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${p.nom} — stock actuel : ${formatQuantite(p.stockActuel)} ${p.unite}'),
              const SizedBox(height: 12),
              SegmentedButton<_Mode>(
                key: const Key('choix-mode-ajustement'),
                segments: const [
                  ButtonSegment(value: _Mode.inventaire, label: Text('Inventaire'), icon: Icon(Icons.fact_check_outlined)),
                  ButtonSegment(value: _Mode.casse, label: Text('Casse / perte'), icon: Icon(Icons.broken_image_outlined)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() {
                  _mode = s.first;
                  _valeur.clear();
                  _erreursChamps = {};
                }),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('champ-valeur-ajustement'),
                controller: _valeur,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: inventaire ? 'Stock réellement compté' : 'Quantité perdue ou cassée',
                  suffixText: p.unite,
                ),
                validator: (v) {
                  final n = parseNombre(v ?? '');
                  if (n == null) return 'Saisissez un nombre';
                  if (inventaire && n < 0) return 'Le stock ne peut pas être négatif';
                  if (!inventaire && n <= 0) return 'Saisissez une quantité supérieure à 0';
                  if (inventaire && n == p.stockActuel) return 'Identique au stock actuel : rien à ajuster';
                  if (!inventaire && n > p.stockActuel) {
                    return 'Il n\'en reste que ${formatQuantite(p.stockActuel)} ${p.unite}';
                  }
                  return _erreursChamps['quantite'];
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-motif-ajustement'),
                controller: _motif,
                decoration: const InputDecoration(labelText: 'Motif (obligatoire)'),
                validator: (v) =>
                    (v == null || v.trim().length < 3) ? 'Expliquez le motif (3 caractères minimum)' : _erreursChamps['motif'],
              ),
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-valider-ajustement'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Text("Enregistrer l'ajustement"),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
