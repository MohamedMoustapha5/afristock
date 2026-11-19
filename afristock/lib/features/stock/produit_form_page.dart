import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/images.dart';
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
  Uint8List? _photoChoisie;   // nouvelle photo, envoyée après l'enregistrement du produit
  bool _photoRetiree = false;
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

  Future<void> _choisirPhoto({bool camera = false}) async {
    final octets = await ref.read(selecteurImageProvider)(camera: camera);
    if (octets == null || !mounted) return;
    setState(() {
      _photoChoisie = octets;
      _photoRetiree = false;
    });
  }

  /// Photo envoyée ou retirée une fois le produit enregistré (il faut son identifiant). Un échec n'annule pas le produit.
  Future<String?> _appliquerPhoto(int produitId) async {
    final repo = ref.read(stockRepositoryProvider);
    try {
      if (_photoChoisie != null) {
        await repo.envoyerPhoto(produitId, _photoChoisie!);
      } else if (_photoRetiree) {
        await repo.supprimerPhoto(produitId);
      }
      return null;
    } on ApiException catch (e) {
      return e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join(' ');
    }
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
      final echecPhoto = await _appliquerPhoto(produit.id);
      actualiserStock(ref, produitId: produit.id);
      if (!mounted) return;
      if (echecPhoto != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.photoNonEnvoyee(echecPhoto))));
      }
      Navigator.of(context).pop(produit);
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
    final texte = Theme.of(context).textTheme;

    Widget champ(String etiquette, Widget f) => ChampAvecEtiquette(etiquette: etiquette, child: f);

    return Scaffold(
      body: SafeArea(
        child: ContenuCentre(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.s),
                child: Row(children: [
                  Expanded(child: Text(_modification ? context.t.produitModifier : context.t.produitNouveau, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit))),
                  TextButton(
                    key: const Key('produit-annuler'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(foregroundColor: Couleurs.bleu),
                    child: Text(context.t.communAnnuler),
                  ),
                ]),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.l),
                    children: [
                      _BlocPhoto(
                        octets: _photoChoisie,
                        adresse: _photoRetiree ? null : widget.produit?.photoUrl,
                        onChoisir: () => _choisirPhoto(),
                        onRetirer: () => setState(() {
                          _photoChoisie = null;
                          _photoRetiree = true;
                        }),
                      ),
                      const SizedBox(height: Espace.l),
                      champ(
                        context.t.produitChampNom,
                        TextFormField(
                          key: const Key('champ-nom'),
                          controller: _nom,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(hintText: context.t.produitNomExemple),
                          validator: (v) => (v == null || v.trim().isEmpty) ? context.t.communObligatoire : _erreursChamps['nom'],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: champ(
                            context.t.produitChampReference,
                            TextFormField(
                              key: const Key('champ-reference'),
                              controller: _reference,
                              decoration: InputDecoration(hintText: context.t.produitReferenceAuto),
                              validator: (_) => _erreursChamps['reference'],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: champ(
                            context.t.produitChampUnite,
                            DropdownButtonFormField<String>(
                              key: const Key('champ-unite'),
                              isExpanded: true,
                              initialValue: _unite,
                              items: [for (final u in unites) DropdownMenuItem(value: u, child: Text(_majuscule(libelleUnite(context, u)), overflow: TextOverflow.ellipsis))],
                              onChanged: (v) => setState(() => _unite = v ?? _unite),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      champ(
                        context.t.categorieBouton,
                        DropdownButtonFormField<int?>(
                          key: const Key('champ-categorie'),
                          isExpanded: true,
                          initialValue: categories.any((c) => c.id == _categorieId) ? _categorieId : null,
                          hint: Text(context.t.produitChoisirCategorie, style: const TextStyle(color: Color(0xFF7C8799))),
                          items: [
                            if (_categorieId != null) DropdownMenuItem<int?>(value: null, child: Text(context.t.communAucune)),
                            for (final c in categories) DropdownMenuItem<int?>(value: c.id, child: Text(c.nom)),
                          ],
                          onChanged: (v) => setState(() => _categorieId = v),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: champ(
                            '${context.t.produitPrixAchat} (FCFA)',
                            TextFormField(
                              key: const Key('champ-prix-achat'),
                              controller: _prixAchat,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(hintText: '0'),
                              validator: (v) => _montant(v, obligatoire: false, cle: 'prix_achat'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: champ(
                            '${context.t.produitPrixVente} (FCFA)',
                            TextFormField(
                              key: const Key('champ-prix-vente'),
                              controller: _prixVente,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(hintText: '0'),
                              validator: (v) => _montant(v, obligatoire: true, cle: 'prix_vente'),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!_modification) ...[
                          Expanded(
                            child: champ(
                              context.t.produitStockDepart,
                              TextFormField(
                                key: const Key('champ-stock-initial'),
                                controller: _stockInitial,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(hintText: '0'),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) return null;
                                  final n = parseNombre(v);
                                  return (n == null || n < 0) ? context.t.erreurNombrePositif : _erreursChamps['stock_initial'];
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: champ(
                            context.t.produitSeuilChamp,
                            TextFormField(
                              key: const Key('champ-seuil'),
                              controller: _seuil,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(hintText: '5'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final n = parseNombre(v);
                                return (n == null || n < 0) ? context.t.erreurNombrePositif : _erreursChamps['seuil_alerte'];
                              },
                            ),
                          ),
                        ),
                        if (_modification) const Expanded(child: SizedBox.shrink()),
                      ]),
                      const SizedBox(height: Espace.s),
                      Text(context.t.produitSeuilAide, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                      if (_erreur != null) ...[const SizedBox(height: Espace.m), MessageErreur(_erreur!)],
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.m),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Couleurs.bordure))),
                child: FilledButton(
                  key: const Key('bouton-enregistrer-produit'),
                  onPressed: _enCours ? null : _enregistrer,
                  child: _enCours
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(_modification ? context.t.communEnregistrer : context.t.produitEnregistrerBouton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _majuscule(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// Photo du produit : zone en pointillés « Ajouter une photo » ; une fois choisie, aperçu avec changer / retirer.
class _BlocPhoto extends StatelessWidget {
  const _BlocPhoto({required this.octets, required this.adresse, required this.onChoisir, required this.onRetirer});

  final Uint8List? octets;
  final String? adresse;
  final VoidCallback onChoisir;
  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    final a = octets != null || adresse != null;
    final texte = Theme.of(context).textTheme;

    if (!a) {
      return InkWell(
        key: const Key('choisir-photo'),
        borderRadius: BorderRadius.circular(Rayon.grand),
        onTap: onChoisir,
        child: CustomPaint(
          painter: _PointillesPainter(),
          child: SizedBox(
            height: 110,
            width: double.infinity,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(context.t.photoAjouter, style: texte.titleSmall?.copyWith(color: Couleurs.bleu, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(context.t.photoFacultatif, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            ]),
          ),
        ),
      );
    }

    return Row(children: [
      SizedBox(
        width: 96,
        height: 96,
        child: octets != null
            ? ClipRRect(borderRadius: BorderRadius.circular(Rayon.moyen), child: Image.memory(octets!, key: const Key('apercu-photo'), width: 96, height: 96, fit: BoxFit.cover))
            : ImageApi(adresse: adresse, taille: 96, repli: const SizedBox.shrink()),
      ),
      const SizedBox(width: Espace.l),
      Expanded(
        child: Wrap(spacing: Espace.s, runSpacing: Espace.xs, children: [
          OutlinedButton.icon(
            key: const Key('choisir-photo'),
            onPressed: onChoisir,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: Text(context.t.photoChanger),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          ),
          TextButton(key: const Key('retirer-photo'), onPressed: onRetirer, child: Text(context.t.photoRetirer)),
        ]),
      ),
    ]);
  }
}

/// Cadre arrondi en pointillés bleu pâle.
class _PointillesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(Rayon.grand));
    final chemin = Path()..addRRect(rect);
    final paint = Paint()
      ..color = const Color(0xFF9DB8E6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final m in chemin.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PointillesPainter old) => false;
}
