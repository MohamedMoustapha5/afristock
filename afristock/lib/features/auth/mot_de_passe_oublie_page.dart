import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import 'auth_repository.dart';
import 'widgets/auth_scaffold.dart';

/// Mot de passe oublié (UTI-02) : 1) l'identifiant, le serveur envoie un code à six chiffres par e-mail ;
/// 2) le code et le nouveau mot de passe.
class MotDePasseOubliePage extends ConsumerStatefulWidget {
  const MotDePasseOubliePage({super.key});

  @override
  ConsumerState<MotDePasseOubliePage> createState() => _MotDePasseOubliePageState();
}

class _MotDePasseOubliePageState extends ConsumerState<MotDePasseOubliePage> {
  final _formIdentifiant = GlobalKey<FormState>();
  final _formReinit = GlobalKey<FormState>();
  final _identifiant = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  bool _codeEnvoye = false;
  bool _masque = true;
  bool _enCours = false;
  String? _erreur;
  String? _info;
  Map<String, String> _erreursChamps = {};

  @override
  void dispose() {
    _identifiant.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _demanderCode() async {
    // À la seconde étape (« Renvoyer un code ») le formulaire de l'identifiant n'est plus affiché : l'identifiant est déjà validé.
    if (_formIdentifiant.currentState?.validate() == false) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      final message = await ref.read(authRepositoryProvider).demanderCode(_identifiant.text);
      if (mounted) {
        setState(() {
          _codeEnvoye = true;
          _info = message;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join('\n'));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _reinitialiser() async {
    _erreursChamps = {};
    if (!_formReinit.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      await ref.read(authRepositoryProvider).reinitialiserMotDePasse(
            identifiant: _identifiant.text,
            code: _code.text,
            password: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.mdpOublieSucces)));
      context.go('/connexion');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreursChamps = e.fieldErrors;
        _erreur = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formReinit.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      titre: _codeEnvoye ? context.t.mdpOublieTitreNouveau : context.t.mdpOublieTitre,
      sousTitre: _codeEnvoye ? context.t.mdpOublieSousTitreNouveau : context.t.mdpOublieSousTitre,
      enfants: [if (_codeEnvoye) _etapeCode(context) else _etapeIdentifiant(context)],
    );
  }

  Widget _etapeIdentifiant(BuildContext context) => Form(
        key: _formIdentifiant,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('mdp-identifiant'),
              controller: _identifiant,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _demanderCode(),
              decoration: InputDecoration(labelText: context.t.champIdentifiant, prefixIcon: const Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? context.t.erreurIdentifiant : null,
            ),
            const SizedBox(height: 12),
            _Note(context.t.mdpOublieSansEmail),
            const SizedBox(height: 20),
            if (_erreur != null) MessageErreur(_erreur!),
            FilledButton(
              key: const Key('mdp-envoyer-code'),
              onPressed: _enCours ? null : _demanderCode,
              child: _enCours ? const _Attente() : Text(context.t.mdpOublieEnvoyerCode),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const Key('mdp-retour'),
              onPressed: _enCours ? null : () => context.go('/connexion'),
              child: Text(context.t.mdpOublieRetour),
            ),
          ],
        ),
      );

  Widget _etapeCode(BuildContext context) => Form(
        key: _formReinit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_info != null) ...[_Note(_info!), const SizedBox(height: 16)],
            TextFormField(
              key: const Key('mdp-code'),
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: context.t.mdpOublieChampCode, prefixIcon: const Icon(Icons.pin_outlined), counterText: ''),
              validator: (v) => (v == null || v.trim().length != 6) ? context.t.mdpOublieErreurCode : _erreursChamps['code'],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('mdp-nouveau'),
              controller: _password,
              obscureText: _masque,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: context.t.mdpOublieChampNouveau,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_masque ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _masque = !_masque),
                ),
              ),
              validator: (v) => (v == null || v.length < 8) ? context.t.erreurMotDePasse8 : _erreursChamps['password'],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('mdp-confirmation'),
              controller: _confirmation,
              obscureText: _masque,
              onFieldSubmitted: (_) => _reinitialiser(),
              decoration: InputDecoration(labelText: context.t.mdpOublieChampConfirmation, prefixIcon: const Icon(Icons.lock_reset_rounded)),
              validator: (v) => v != _password.text ? context.t.mdpOublieErreurConfirmation : null,
            ),
            const SizedBox(height: 20),
            if (_erreur != null) MessageErreur(_erreur!),
            FilledButton(
              key: const Key('mdp-reinitialiser'),
              onPressed: _enCours ? null : _reinitialiser,
              child: _enCours ? const _Attente() : Text(context.t.mdpOublieReinitialiser),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const Key('mdp-renvoyer'),
              onPressed: _enCours ? null : _demanderCode,
              child: Text(context.t.mdpOublieRenvoyer),
            ),
            TextButton(
              onPressed: _enCours ? null : () => setState(() {
                    _codeEnvoye = false;
                    _erreur = null;
                  }),
              child: Text(context.t.mdpOublieChangerIdentifiant),
            ),
          ],
        ),
      );
}

class _Attente extends StatelessWidget {
  const _Attente();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5));
}

class _Note extends StatelessWidget {
  const _Note(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Espace.m),
        decoration: BoxDecoration(color: Couleurs.bleuClair, borderRadius: BorderRadius.circular(Rayon.moyen)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: Couleurs.bleuProfond),
          const SizedBox(width: Espace.s),
          Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.bleuProfond))),
        ]),
      );
}
