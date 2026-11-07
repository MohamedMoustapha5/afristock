import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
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
    if (!_formKey.currentState!.validate()) return;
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
    return AuthScaffold(
      titre: context.t.boutonCreerEntreprise,
      sousTitre: context.t.inscriptionSousTitre,
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('entreprise'),
                controller: _entreprise,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.t.champNomEntreprise,
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return context.t.erreurNomEntreprise;
                  return _erreursChamps['entreprise_nom'];
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('nom'),
                controller: _nom,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.t.champVotreNom,
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return context.t.erreurVotreNom;
                  return _erreursChamps['nom'];
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('identifiant'),
                controller: _identifiant,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.t.champIdentifiant,
                  prefixIcon: Icon(Icons.alternate_email),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return context.t.erreurIdentifiant;
                  return _erreurIdentifiant;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('password'),
                controller: _password,
                obscureText: _masque,
                onFieldSubmitted: (_) => _valider(),
                decoration: InputDecoration(
                  labelText: context.t.champMotDePasse8,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_masque ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _masque = !_masque),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length < 8) {
                    return context.t.erreurMotDePasse8;
                  }
                  return _erreursChamps['password'];
                },
              ),
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-inscription'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(context.t.boutonEssaiGratuit),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _enCours ? null : () => context.go('/connexion'),
                child: Text(context.t.boutonDejaUnCompte),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
