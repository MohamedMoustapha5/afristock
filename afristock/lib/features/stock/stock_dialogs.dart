import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'models.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';
import '../../core/langue.dart';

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
      titre: context.t.entreeTitre,
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.t.produitStockActuelDe(p.nom, '${formatQuantite(p.stockActuel)} ${libelleUnite(context, p.unite)}')),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('champ-quantite'),
                controller: _quantite,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: context.t.entreeQuantiteRecue, suffixText: libelleUnite(context, p.unite)),
                validator: (v) {
                  final n = parseNombre(v ?? '');
                  if (n == null || n <= 0) return context.t.erreurQuantitePositive;
                  return _erreursChamps['quantite'];
                },
              ),
              if (p.prixAchat != null) ...[
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('champ-prix-achat-entree'),
                  controller: _prixAchat,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.t.entreePrixAchatUnitaire, suffixText: 'FCFA'),
                  validator: (v) =>
                      (v != null && v.trim().isNotEmpty && parseMontant(v) == null) ? context.t.montantEntierFcfa : null,
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-motif'),
                controller: _motif,
                decoration: InputDecoration(labelText: context.t.entreeNote),
              ),
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-valider-entree'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(context.t.entreeEnregistrer),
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
      titre: context.t.ajusterTitre,
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.t.produitStockActuelDe(p.nom, '${formatQuantite(p.stockActuel)} ${libelleUnite(context, p.unite)}')),
              SizedBox(height: 12),
              SegmentedButton<_Mode>(
                key: Key('choix-mode-ajustement'),
                segments: [
                  ButtonSegment(value: _Mode.inventaire, label: Text(context.t.ajusterInventaire), icon: Icon(Icons.fact_check_outlined)),
                  ButtonSegment(value: _Mode.casse, label: Text(context.t.ajusterCasse), icon: Icon(Icons.broken_image_outlined)),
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
                  labelText: inventaire ? context.t.ajusterStockCompte : context.t.ajusterQuantitePerdue,
                  suffixText: libelleUnite(context, p.unite),
                ),
                validator: (v) {
                  final n = parseNombre(v ?? '');
                  if (n == null) return context.t.erreurNombre;
                  if (inventaire && n < 0) return context.t.erreurStockNegatif;
                  if (!inventaire && n <= 0) return context.t.erreurQuantitePositive;
                  if (inventaire && n == p.stockActuel) return context.t.erreurIdentiqueStock;
                  if (!inventaire && n > p.stockActuel) {
                    return context.t.erreurResteSeulement('${formatQuantite(p.stockActuel)} ${libelleUnite(context, p.unite)}');
                  }
                  return _erreursChamps['quantite'];
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-motif-ajustement'),
                controller: _motif,
                decoration: InputDecoration(labelText: context.t.ajusterMotif),
                validator: (v) =>
                    (v == null || v.trim().length < 3) ? context.t.venteMotifCourt : _erreursChamps['motif'],
              ),
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-valider-ajustement'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(context.t.ajusterEnregistrer),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
