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

/// Ouvre la feuille d'entrée de stock (approvisionnement, STK-03). Retourne `true` si enregistré.
Future<bool> ouvrirEntreeStock(BuildContext context, Produit produit) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EntreeSheet(produit),
    ) ??
    false;

/// Ouvre l'écran d'ajustement / inventaire / casse (STK-05). Retourne `true` si enregistré.
Future<bool> ouvrirAjustement(BuildContext context, Produit produit) async =>
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => _AjustementPage(produit))) ?? false;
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

/// Les quatre types de la maquette : inventaire et correction fixent le stock constaté ; casse et perte retirent une quantité.
enum _Type { inventaire, casse, perte, correction }

class _AjustementPage extends ConsumerStatefulWidget {
  const _AjustementPage(this.produit);

  final Produit produit;

  @override
  ConsumerState<_AjustementPage> createState() => _AjustementPageState();
}

class _AjustementPageState extends ConsumerState<_AjustementPage> {
  final _formKey = GlobalKey<FormState>();
  late final _valeur = TextEditingController(text: formatQuantite(widget.produit.stockActuel));
  final _motif = TextEditingController();
  _Type _type = _Type.inventaire;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  bool get _constate => _type == _Type.inventaire || _type == _Type.correction;

  @override
  void dispose() {
    _valeur.dispose();
    _motif.dispose();
    super.dispose();
  }

  void _changerType(_Type t) {
    setState(() {
      _type = t;
      _erreursChamps = {};
      // Inventaire : on part du stock actuel ; casse / perte : on part d'une unité perdue.
      _valeur.text = _constate ? formatQuantite(widget.produit.stockActuel) : '1';
    });
  }

  void _pas(double delta) {
    final n = parseNombre(_valeur.text) ?? 0;
    final v = (n + delta).clamp(0, 1e9).toDouble();
    setState(() => _valeur.text = formatQuantite(v));
  }

  /// Écart avec le stock : constaté − actuel (inventaire), ou − quantité perdue.
  double? get _ecart {
    final n = parseNombre(_valeur.text);
    if (n == null) return null;
    return _constate ? n - widget.produit.stockActuel : -n;
  }

  Future<void> _valider() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    final nombre = parseNombre(_valeur.text)!;
    // Le serveur ne connaît que « ajustement » et « casse » : perte et correction sont notées dans le motif.
    final prefixe = switch (_type) {
      _Type.perte => '${context.t.ajusterPerte} : ',
      _Type.correction => '${context.t.ajusterCorrection} : ',
      _ => '',
    };
    try {
      await ref.read(stockRepositoryProvider).ajuster(
            produitId: widget.produit.id,
            type: _constate ? 'ajustement' : 'casse',
            motif: '$prefixe${_motif.text.trim()}',
            quantite: _constate ? null : nombre,
            stockConstate: _constate ? nombre : null,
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
    final texte = Theme.of(context).textTheme;
    final ecart = _ecart;
    final libelles = {
      _Type.inventaire: context.t.ajusterInventaire,
      _Type.casse: context.t.ajusterCasse,
      _Type.perte: context.t.ajusterPerte,
      _Type.correction: context.t.ajusterCorrection,
    };

    Widget bouton(Key cle, IconData icone, VoidCallback onTap) => SizedBox(
          width: 64,
          height: 64,
          child: OutlinedButton(
            key: cle,
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 64),
              padding: EdgeInsets.zero,
              foregroundColor: Couleurs.nuit,
              side: const BorderSide(color: Couleurs.bordureChamp),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen)),
            ),
            child: Icon(icone, size: 26),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ContenuCentre(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.s),
              child: Row(children: [
                TextButton(
                  key: const Key('ajustement-retour'),
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), foregroundColor: Couleurs.bleu),
                  child: Text(context.t.communRetour),
                ),
                Expanded(child: Text(context.t.ajusterTitre, textAlign: TextAlign.center, style: texte.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Couleurs.nuit))),
                const SizedBox(width: 56),
              ]),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.l), children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Espace.m),
                      child: Row(children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(color: const Color(0xFFEAF1FD), borderRadius: BorderRadius.circular(14)),
                        ),
                        const SizedBox(width: Espace.m),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            if (p.reference != null) Text(context.t.produitRef(p.reference!), style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(context.t.ajusterStockActuel, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                          Text(formatQuantite(p.stockActuel), key: const Key('ajustement-stock-actuel'), style: texte.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        ]),
                      ]),
                    ),
                  ),
                  const SizedBox(height: Espace.l),
                  Text(context.t.ajusterTypeTitre, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                  const SizedBox(height: Espace.s),
                  Wrap(spacing: Espace.s, runSpacing: Espace.s, children: [
                    for (final t in _Type.values)
                      ChoiceChip(key: Key('type-ajustement-${t.name}'), label: Text(libelles[t]!), selected: _type == t, onSelected: (_) => _changerType(t)),
                  ]),
                  const SizedBox(height: Espace.m),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Espace.l),
                      child: Column(children: [
                        Text(_constate ? context.t.ajusterQuantiteConstatee : context.t.ajusterQuantitePerdue, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                        const SizedBox(height: Espace.m),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          bouton(const Key('ajustement-moins'), Icons.remove_rounded, () => _pas(-1)),
                          SizedBox(
                            width: 110,
                            child: TextFormField(
                              key: const Key('champ-valeur-ajustement'),
                              controller: _valeur,
                              textAlign: TextAlign.center,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: Couleurs.nuit),
                              decoration: const InputDecoration(border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, errorStyle: TextStyle(fontSize: 11)),
                              validator: (v) {
                                final n = parseNombre(v ?? '');
                                if (n == null) return context.t.erreurNombre;
                                if (_constate && n < 0) return context.t.erreurStockNegatif;
                                if (!_constate && n <= 0) return context.t.erreurQuantitePositive;
                                if (_constate && n == p.stockActuel) return context.t.erreurIdentiqueStock;
                                if (!_constate && n > p.stockActuel) {
                                  return context.t.erreurResteSeulement('${formatQuantite(p.stockActuel)} ${libelleUnite(context, p.unite)}');
                                }
                                return _erreursChamps['quantite'];
                              },
                            ),
                          ),
                          bouton(const Key('ajustement-plus'), Icons.add_rounded, () => _pas(1)),
                        ]),
                        if (ecart != null) ...[
                          const SizedBox(height: Espace.m),
                          Pastille(
                            key: const Key('ecart-ajustement'),
                            context.t.ajusterEcart('${ecart > 0 ? '+' : ''}${formatQuantite(ecart)}'),
                            couleur: ecart < 0 ? Couleurs.danger : (ecart > 0 ? Couleurs.succes : Couleurs.texteSecondaire),
                            fond: ecart < 0 ? Couleurs.dangerClair : (ecart > 0 ? Couleurs.succesClair : const Color(0xFFEDF1F7)),
                          ),
                        ],
                      ]),
                    ),
                  ),
                  const SizedBox(height: Espace.l),
                  ChampAvecEtiquette(
                    etiquette: context.t.ajusterMotif,
                    child: TextFormField(
                      key: const Key('champ-motif-ajustement'),
                      controller: _motif,
                      decoration: InputDecoration(hintText: context.t.ajusterMotifExemple),
                      validator: (v) => (v == null || v.trim().length < 3) ? context.t.venteMotifCourt : _erreursChamps['motif'],
                    ),
                  ),
                  const SizedBox(height: Espace.m),
                  Text(context.t.ajusterTraceInfo, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                  if (_erreur != null) ...[const SizedBox(height: Espace.m), MessageErreur(_erreur!)],
                ]),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Espace.l),
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Couleurs.bordure))),
              child: FilledButton(
                key: const Key('bouton-valider-ajustement'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(context.t.ajusterEnregistrer),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
