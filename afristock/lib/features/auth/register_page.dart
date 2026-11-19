import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/selecteur_langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'auth_controller.dart';
import 'widgets/auth_scaffold.dart';
import '../../core/langue.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _entreprise = TextEditingController();
  final _nom = TextEditingController();
  final _identifiant = TextEditingController();
  final _password = TextEditingController();
  bool _masque = true;
  String _type = 'boutique';
  bool _conditions = false;
  bool _conditionsRefusees = false;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    _entreprise.dispose();
    _nom.dispose();
    _identifiant.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Erreur renvoyée par l'API pour l'e-mail ou le téléphone (même champ à l'écran).
  String? get _erreurIdentifiant =>
      _erreursChamps['email'] ?? _erreursChamps['telephone'];

  Future<void> _valider() async {
    setState(() => _erreursChamps = {});
    final valide = _formKey.currentState!.validate();
    if (!_conditions) setState(() => _conditionsRefusees = true);
    if (!valide || !_conditions) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).register(
            entrepriseNom: _entreprise.text,
            nom: _nom.text,
            identifiant: _identifiant.text,
            password: _password.text,
            typeActivite: _type,
          );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreursChamps = e.fieldErrors;
        // Sans erreur précise par champ, on affiche le message général.
        _erreur = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final types = [
      ('boutique', context.t.activiteBoutique),
      ('boulangerie', context.t.activiteBoulangerie),
      ('quincaillerie', context.t.activiteQuincaillerie),
      ('autre', context.t.activiteAutre),
    ];

    return Scaffold(
      backgroundColor: Couleurs.fond,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContenuCentre(
            largeur: 460,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Espace.xl, Espace.s, Espace.xl, Espace.xxl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      TextButton(
                        key: const Key('inscription-retour'),
                        onPressed: _enCours ? null : () => context.go('/connexion'),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), foregroundColor: Couleurs.bleu),
                        child: Text(context.t.communRetour),
                      ),
                      const Spacer(),
                      const SelecteurLangue(),
                    ]),
                    const SizedBox(height: Espace.s),
                    Text(context.t.inscriptionTitre, style: texte.headlineSmall?.copyWith(fontSize: 26, fontWeight: FontWeight.w700, color: Couleurs.nuit)),
                    const SizedBox(height: Espace.xs),
                    Text(context.t.inscriptionSousTitre, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                    const SizedBox(height: Espace.l),
                    ChampAvecEtiquette(
                      etiquette: context.t.champNomEntreprise,
                      child: TextFormField(
                        key: const Key('entreprise'),
                        controller: _entreprise,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(hintText: context.t.inscriptionNomExemple),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return context.t.erreurNomEntreprise;
                          return _erreursChamps['entreprise_nom'];
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    ChampAvecEtiquette(
                      etiquette: context.t.inscriptionTypeActivite,
                      child: Wrap(spacing: Espace.s, runSpacing: Espace.s, children: [
                        for (final (code, libelle) in types)
                          ChoiceChip(key: Key('activite-$code'), label: Text(libelle), selected: _type == code, onSelected: (_) => setState(() => _type = code)),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    ChampAvecEtiquette(
                      etiquette: context.t.inscriptionTelephone,
                      child: TextFormField(
                        key: const Key('identifiant'),
                        controller: _identifiant,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(hintText: '+237 6 XX XX XX XX'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return context.t.erreurIdentifiant;
                          return _erreurIdentifiant;
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    ChampAvecEtiquette(
                      etiquette: context.t.champVotreNom,
                      child: TextFormField(
                        key: const Key('nom'),
                        controller: _nom,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(hintText: context.t.inscriptionNomPrenom),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return context.t.erreurVotreNom;
                          return _erreursChamps['nom'];
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    ChampAvecEtiquette(
                      etiquette: context.t.champMotDePasse,
                      child: TextFormField(
                        key: const Key('password'),
                        controller: _password,
                        obscureText: _masque,
                        onFieldSubmitted: (_) => _valider(),
                        decoration: InputDecoration(
                          hintText: context.t.inscriptionMotDePasseAide,
                          suffixIcon: IconButton(
                            icon: Icon(_masque ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _masque = !_masque),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.length < 8) return context.t.erreurMotDePasse8;
                          return _erreursChamps['password'];
                        },
                      ),
                    ),
                    const SizedBox(height: Espace.m),
                    InkWell(
                      key: const Key('case-conditions'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() {
                        _conditions = !_conditions;
                        _conditionsRefusees = false;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _conditions,
                              onChanged: (v) => setState(() {
                                _conditions = v ?? false;
                                _conditionsRefusees = false;
                              }),
                              side: BorderSide(color: _conditionsRefusees ? Couleurs.danger : Couleurs.texteSecondaire, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                            ),
                          ),
                          const SizedBox(width: Espace.m),
                          Expanded(
                            child: Text(context.t.inscriptionConditions,
                                style: texte.bodyMedium?.copyWith(color: _conditionsRefusees ? Couleurs.danger : Couleurs.texteSecondaire)),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: Espace.l),
                    if (_erreur != null) MessageErreur(_erreur!),
                    FilledButton(
                      key: const Key('bouton-inscription'),
                      onPressed: _enCours ? null : _valider,
                      child: _enCours
                          ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(context.t.boutonCreerEntreprise),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}