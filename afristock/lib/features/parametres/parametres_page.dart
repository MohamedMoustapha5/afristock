import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'parametres_repository.dart';
import '../../core/langue.dart';

/// Profil de l'entreprise, TVA et réglages de facture (PAR-01 à PAR-03).
class ParametresPage extends ConsumerWidget {
  const ParametresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parametres = ref.watch(parametresProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.t.parametresTitre)),
      body: parametres.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(e is ApiException ? e.message : context.t.communChargementImpossible, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => ref.invalidate(parametresProvider), child: Text(context.t.communReessayer)),
            ]),
          ),
        ),
        data: (p) => _Formulaire(p),
      ),
    );
  }
}

class _Formulaire extends ConsumerStatefulWidget {
  const _Formulaire(this.initial);

  final Parametres initial;

  @override
  ConsumerState<_Formulaire> createState() => _FormulaireState();
}

class _FormulaireState extends ConsumerState<_Formulaire> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.initial.nom);
  late final _adresse = TextEditingController(text: widget.initial.adresse);
  late final _telephone = TextEditingController(text: widget.initial.telephone);
  late final _niu = TextEditingController(text: widget.initial.niu);
  late final _tva = TextEditingController(text: formatQuantite(widget.initial.tauxTva));
  late final _prefixe = TextEditingController(text: widget.initial.prefixeFacture);
  late final _mentions = TextEditingController(text: widget.initial.mentionsLegales);
  late final _seuil = TextEditingController(text: formatQuantite(widget.initial.seuilAlerteDefaut));
  late final _delai = TextEditingController(text: widget.initial.delaiDetteJours.toString());
  bool _logoEnCours = false;
  bool _enCours = false;
  bool _enregistre = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    for (final c in [_nom, _adresse, _telephone, _niu, _tva, _prefixe, _mentions, _seuil, _delai]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Logo : envoyé tout de suite (indépendamment du bouton Enregistrer), puis l'écran se met à jour.
  Future<void> _changerLogo({required bool retirer}) async {
    setState(() {
      _logoEnCours = true;
      _erreur = null;
    });
    try {
      final repo = ref.read(parametresRepositoryProvider);
      if (retirer) {
        await repo.supprimerLogo();
      } else {
        final octets = await ref.read(selecteurImageProvider)();
        if (octets == null) return;
        await repo.envoyerLogo(octets);
      }
      ref.invalidate(parametresProvider);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join(' '));
    } finally {
      if (mounted) setState(() => _logoEnCours = false);
    }
  }

  String? _texte(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _enregistrer() async {
    setState(() {
      _erreursChamps = {};
      _enregistre = false;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    try {
      await ref.read(parametresRepositoryProvider).enregistrer(Parametres(
            nom: _nom.text.trim(),
            adresse: _texte(_adresse),
            telephone: _texte(_telephone),
            niu: _texte(_niu),
            tauxTva: parseNombre(_tva.text)!,
            prefixeFacture: _prefixe.text.trim(),
            mentionsLegales: _texte(_mentions),
            seuilAlerteDefaut: parseNombre(_seuil.text)!,
            delaiDetteJours: int.parse(_delai.text.trim()),
          ));
      ref.invalidate(parametresProvider);
      // Le nom de l'entreprise s'affiche dans l'en-tête de l'accueil.
      await ref.read(authControllerProvider.notifier).actualiserSession();
      if (mounted) setState(() => _enregistre = true);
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
    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionTitre(context.t.parametresSectionEntreprise),
            const SizedBox(height: 12),
            _BlocLogo(
              adresse: ref.watch(parametresProvider).valueOrNull?.logoUrl ?? widget.initial.logoUrl,
              enCours: _logoEnCours,
              onChoisir: () => _changerLogo(retirer: false),
              onRetirer: () => _changerLogo(retirer: true),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('champ-nom-entreprise'),
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: context.t.champNomEntreprise),
              validator: (v) => (v == null || v.trim().isEmpty) ? context.t.communObligatoire : _erreursChamps['nom'],
            ),
            const SizedBox(height: 14),
            TextFormField(controller: _adresse, decoration: InputDecoration(labelText: context.t.clientAdresseSimple)),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telephone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: context.t.parametresTelephone),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _niu,
              decoration: InputDecoration(labelText: context.t.parametresNiu),
            ),
            const SizedBox(height: 28),
            SectionTitre(context.t.parametresSectionFacturation),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('champ-tva'),
              controller: _tva,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: context.t.parametresTauxTva, suffixText: '%', helperText: context.t.parametresTvaAide),
              validator: (v) {
                final n = parseNombre(v ?? '');
                if (n == null || n < 0 || n > 100) return context.t.parametresTauxEntre;
                return _erreursChamps['taux_tva'];
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('champ-prefixe'),
              controller: _prefixe,
              decoration: InputDecoration(
                labelText: context.t.parametresPrefixe,
                helperText: context.t.parametresPrefixeAide,
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty || t.length > 10) return context.t.parametresPrefixeLongueur;
                if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(t)) return context.t.parametresPrefixeCaracteres;
                return _erreursChamps['prefixe_facture'];
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _mentions,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.t.parametresMentions,
                helperText: context.t.parametresMentionsAide,
              ),
            ),
            const SizedBox(height: 28),
            SectionTitre(context.t.produitSectionStock),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('champ-seuil-defaut'),
              controller: _seuil,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: context.t.produitSeuilDefaut,
                helperText: context.t.parametresSeuilAide,
              ),
              validator: (v) {
                final n = parseNombre(v ?? '');
                return (n == null || n < 0) ? context.t.erreurNombrePositif : _erreursChamps['seuil_alerte_defaut'];
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('champ-delai-dette'),
              controller: _delai,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.t.parametresDelaiDette, suffixText: context.t.parametresJours, helperText: context.t.parametresDelaiAide),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return (n == null || n < 1 || n > 365) ? context.t.parametresDelaiEntre : _erreursChamps['delai_dette_jours'];
              },
            ),
            const SizedBox(height: 24),
            if (_erreur != null) MessageErreur(_erreur!),
            if (_enregistre)
              Container(
                key: const Key('message-enregistre'),
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
                child: Text(context.t.parametresEnregistres, style: TextStyle(color: Colors.green.shade800)),
              ),
            FilledButton(
              key: const Key('bouton-enregistrer-parametres'),
              onPressed: _enCours ? null : _enregistrer,
              child: _enCours
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(context.t.communEnregistrer),
            ),
          ],
        ),
      ),
    );
  }
}


/// Logo de l'entreprise : aperçu, choix, retrait. Il figure sur les factures PDF.
class _BlocLogo extends StatelessWidget {
  const _BlocLogo({required this.adresse, required this.enCours, required this.onChoisir, required this.onRetirer});

  final String? adresse;
  final bool enCours;
  final VoidCallback onChoisir;
  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    const vide = SizedBox(
      width: 84,
      height: 84,
      child: DecoratedBox(
        decoration: BoxDecoration(color: Couleurs.bleuClair, borderRadius: BorderRadius.all(Radius.circular(Rayon.moyen))),
        child: Icon(Icons.storefront_outlined, color: Couleurs.bleuProfond, size: 32),
      ),
    );

    return Row(children: [
      ImageApi(key: const Key('apercu-logo'), adresse: adresse, taille: 84, ajuste: BoxFit.contain, repli: vide),
      const SizedBox(width: Espace.l),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t.logoTitre, style: Theme.of(context).textTheme.titleSmall),
          Text(context.t.logoAide, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
          const SizedBox(height: Espace.s),
          if (enCours)
            const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2.4))
          else
            Wrap(spacing: Espace.s, children: [
              OutlinedButton(
                key: const Key('choisir-logo'),
                onPressed: onChoisir,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                child: Text(adresse == null ? context.t.logoChoisir : context.t.logoChanger),
              ),
              if (adresse != null) TextButton(key: const Key('retirer-logo'), onPressed: onRetirer, child: Text(context.t.logoRetirer)),
            ]),
        ]),
      ),
    ]);
  }
}