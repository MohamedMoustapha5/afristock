import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'parametres_repository.dart';

/// Profil de l'entreprise, TVA et réglages de facture (PAR-01 à PAR-03).
class ParametresPage extends ConsumerWidget {
  const ParametresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parametres = ref.watch(parametresProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("Paramètres de l'entreprise")),
      body: parametres.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(e is ApiException ? e.message : 'Chargement impossible.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => ref.invalidate(parametresProvider), child: const Text('Réessayer')),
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
  bool _enCours = false;
  bool _enregistre = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    for (final c in [_nom, _adresse, _telephone, _niu, _tva, _prefixe, _mentions, _seuil]) {
      c.dispose();
    }
    super.dispose();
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
            const SectionTitre('Entreprise'),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('champ-nom-entreprise'),
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: "Nom de l'entreprise"),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatoire' : _erreursChamps['nom'],
            ),
            const SizedBox(height: 14),
            TextFormField(controller: _adresse, decoration: const InputDecoration(labelText: 'Adresse')),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telephone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Téléphone'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _niu,
              decoration: const InputDecoration(labelText: 'NIU (numéro de contribuable)'),
            ),
            const SizedBox(height: 28),
            const SectionTitre('Facturation et taxes'),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('champ-tva'),
              controller: _tva,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Taux de TVA', suffixText: '%', helperText: '19,25 % au Cameroun'),
              validator: (v) {
                final n = parseNombre(v ?? '');
                if (n == null || n < 0 || n > 100) return 'Un taux entre 0 et 100';
                return _erreursChamps['taux_tva'];
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('champ-prefixe'),
              controller: _prefixe,
              decoration: const InputDecoration(
                labelText: 'Préfixe des factures',
                helperText: 'Ex. FAC donnera FAC-0001. Lettres, chiffres, tirets.',
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty || t.length > 10) return '1 à 10 caractères';
                if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(t)) return 'Lettres, chiffres, tirets uniquement';
                return _erreursChamps['prefixe_facture'];
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _mentions,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Mentions légales de la facture',
                helperText: 'Ex. « Merci de votre confiance ».',
              ),
            ),
            const SizedBox(height: 28),
            const SectionTitre('Stock'),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('champ-seuil-defaut'),
              controller: _seuil,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Seuil d'alerte par défaut",
                helperText: 'Appliqué aux nouveaux produits sans seuil.',
              ),
              validator: (v) {
                final n = parseNombre(v ?? '');
                return (n == null || n < 0) ? 'Nombre positif' : _erreursChamps['seuil_alerte_defaut'];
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
                child: Text('Paramètres enregistrés.', style: TextStyle(color: Colors.green.shade800)),
              ),
            FilledButton(
              key: const Key('bouton-enregistrer-parametres'),
              onPressed: _enCours ? null : _enregistrer,
              child: _enCours
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
