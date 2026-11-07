import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'models.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';
import '../../core/langue.dart';

const _unites = ['pièce', 'kg', 'g', 'litre', 'sac', 'carton', 'paquet', 'bouteille', 'mètre'];

/// Création (`produit == null`) ou modification d'un produit (STK-01).
/// Le stock n'est pas modifiable ici : il ne bouge que par mouvements.
class ProduitFormPage extends ConsumerStatefulWidget {
  const ProduitFormPage({super.key, this.produit});

  final Produit? produit;

  @override
  ConsumerState<ProduitFormPage> createState() => _ProduitFormPageState();
}

class _ProduitFormPageState extends ConsumerState<ProduitFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.produit?.nom);
  late final _reference = TextEditingController(text: widget.produit?.reference);
  late final _prixAchat = TextEditingController(text: widget.produit?.prixAchat?.toString() ?? '');
  late final _prixVente = TextEditingController(text: widget.produit?.prixVente.toString());
  late final _seuil = TextEditingController(
      text: widget.produit == null ? '' : formatQuantite(widget.produit!.seuilAlerte));
  final _stockInitial = TextEditingController();
  late String _unite = widget.produit?.unite ?? 'pièce';
  int? _categorieId;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  bool get _modification => widget.produit != null;

  @override
  void initState() {
    super.initState();
    _categorieId = widget.produit?.categorieId;
  }

  @override
  void dispose() {
    for (final c in [_nom, _reference, _prixAchat, _prixVente, _seuil, _stockInitial]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final draft = ProduitDraft(
      nom: _nom.text.trim(),
      reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(),
      categorieId: _categorieId,
      unite: _unite,
      prixAchat: parseMontant(_prixAchat.text) ?? 0,
      prixVente: parseMontant(_prixVente.text)!,
      seuilAlerte: parseNombre(_seuil.text),
      stockInitial: parseNombre(_stockInitial.text) ?? 0,
    );

    try {
      final repo = ref.read(stockRepositoryProvider);
      final produit = _modification
          ? await repo.modifierProduit(widget.produit!.id, draft)
          : await repo.creerProduit(draft);
      actualiserStock(ref, produitId: produit.id);
      if (mounted) Navigator.of(context).pop(produit);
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

  String? _montant(String? v, {required bool obligatoire, String? cle}) {
    if (v == null || v.trim().isEmpty) return obligatoire ? context.t.communObligatoire : null;
    if (parseMontant(v) == null) return context.t.montantEntierFcfa;
    return cle == null ? null : _erreursChamps[cle];
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Categorie>[];
    final unites = {..._unites, _unite}.toList();

    return Scaffold(
      appBar: AppBar(title: Text(_modification ? context.t.produitModifier : context.t.produitNouveau)),
      body: SafeArea(
        child: ContenuCentre(
         child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
            children: [
              SectionTitre(context.t.produitSectionInfos),
              TextFormField(
                key: const Key('champ-nom'),
                controller: _nom,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: context.t.produitChampNom),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? context.t.communObligatoire : _erreursChamps['nom'],
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-reference'),
                controller: _reference,
                decoration: InputDecoration(labelText: context.t.produitChampReference),
                validator: (_) => _erreursChamps['reference'],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int?>(
                key: const Key('champ-categorie'),
                initialValue: categories.any((c) => c.id == _categorieId) ? _categorieId : null,
                decoration: InputDecoration(labelText: context.t.categorieBouton),
                items: [
                  DropdownMenuItem<int?>(value: null, child: Text(context.t.communAucune)),
                  for (final c in categories) DropdownMenuItem<int?>(value: c.id, child: Text(c.nom)),
                ],
                onChanged: (v) => setState(() => _categorieId = v),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('champ-unite'),
                initialValue: _unite,
                decoration: InputDecoration(labelText: context.t.produitChampUnite),
                items: [for (final u in unites) DropdownMenuItem(value: u, child: Text(libelleUnite(context, u)))],
                onChanged: (v) => setState(() => _unite = v ?? _unite),
              ),
              const SizedBox(height: Espace.l),
              SectionTitre(context.t.produitSectionPrix),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('champ-prix-achat'),
                      controller: _prixAchat,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: context.t.produitPrixAchat, suffixText: 'FCFA'),
                      validator: (v) => _montant(v, obligatoire: false, cle: 'prix_achat'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('champ-prix-vente'),
                      controller: _prixVente,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: context.t.produitPrixVente, suffixText: 'FCFA'),
                      validator: (v) => _montant(v, obligatoire: true, cle: 'prix_vente'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Espace.l),
              SectionTitre(context.t.produitSectionStock),
              TextFormField(
                key: const Key('champ-seuil'),
                controller: _seuil,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: context.t.produitSeuilChamp,
                  helperText: context.t.produitSeuilAide,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = parseNombre(v);
                  return (n == null || n < 0) ? context.t.erreurNombrePositif : _erreursChamps['seuil_alerte'];
                },
              ),
              if (!_modification) ...[
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('champ-stock-initial'),
                  controller: _stockInitial,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: context.t.produitStockDepart),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = parseNombre(v);
                    return (n == null || n < 0) ? context.t.erreurNombrePositif : _erreursChamps['stock_initial'];
                  },
                ),
              ],
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-enregistrer-produit'),
                onPressed: _enCours ? null : _enregistrer,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_modification ? context.t.communEnregistrer : context.t.produitCreer),
              ),
            ],
          ),
         ),
        ),
      ),
    );
  }
}
