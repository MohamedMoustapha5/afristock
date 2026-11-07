import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../clients/clients_repository.dart';
import 'ventes_models.dart';
import '../../core/langue.dart';

/// Résultat du sélecteur : le client choisi (ou créé).
class ChoixClient {
  const ChoixClient(this.client);

  final Client client;
}

Future<ChoixClient?> choisirClient(BuildContext context) => showModalBottomSheet<ChoixClient>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ClientSheet(),
    );

class _ClientSheet extends ConsumerStatefulWidget {
  const _ClientSheet();

  @override
  ConsumerState<_ClientSheet> createState() => _ClientSheetState();
}

class _ClientSheetState extends ConsumerState<_ClientSheet> {
  final _recherche = TextEditingController();
  Timer? _delai;
  String _q = '';
  List<Client>? _clients;
  String? _erreur;
  bool _creation = false;
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _delai?.cancel();
    for (final c in [_recherche, _nom, _telephone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final page = await ref.read(clientsRepositoryProvider).clients(q: _q);
      if (mounted) setState(() => _clients = page.items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  void _surRecherche(String t) {
    _delai?.cancel();
    _delai = Timer(const Duration(milliseconds: 300), () {
      _q = t.trim();
      _charger();
    });
  }

  Future<void> _creer() async {
    if (_nom.text.trim().isEmpty) {
      setState(() => _erreur = context.t.clientPickerNomManquant);
      return;
    }
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      final c = await ref.read(clientsRepositoryProvider).creer(
            nom: _nom.text.trim(),
            telephone: _telephone.text.trim().isEmpty ? null : _telephone.text.trim(),
          );
      if (mounted) Navigator.pop(context, ChoixClient(c));
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(Espace.xl, 0, Espace.xl, MediaQuery.viewInsetsOf(context).bottom + Espace.l),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_creation ? context.t.clientNouveau : context.t.clientChoisir, style: texte.titleLarge),
            const SizedBox(height: Espace.m),
            if (_creation) ...[
              TextField(
                key: const Key('champ-nom-client'),
                controller: _nom,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: context.t.communNom),
              ),
              const SizedBox(height: Espace.m),
              TextField(
                key: const Key('champ-telephone-client'),
                controller: _telephone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: context.t.clientTelephoneFacultatif),
              ),
              const SizedBox(height: Espace.m),
              if (_erreur != null) Padding(padding: const EdgeInsets.only(bottom: Espace.s), child: Text(_erreur!, style: const TextStyle(color: Couleurs.danger))),
              FilledButton(
                key: const Key('valider-client'),
                onPressed: _enCours ? null : _creer,
                child: Text(context.t.clientCreerEtChoisir),
              ),
              TextButton(onPressed: () => setState(() => _creation = false), child: Text(context.t.clientRetourListe)),
            ] else ...[
              TextField(
                key: const Key('recherche-client'),
                controller: _recherche,
                onChanged: _surRecherche,
                decoration: InputDecoration(hintText: context.t.clientRechercher, prefixIcon: Icon(Icons.search_rounded), isDense: true),
              ),
              const SizedBox(height: Espace.s),
              Flexible(
                child: _clients == null
                    ? Padding(
                        padding: const EdgeInsets.all(Espace.xl),
                        child: Center(child: _erreur != null ? Text(_erreur!) : const CircularProgressIndicator()),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          for (final c in _clients!)
                            ListTile(
                              key: Key('client-${c.id}'),
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: Couleurs.bleuClair,
                                child: Text(c.nom.characters.first.toUpperCase(), style: const TextStyle(color: Couleurs.bleuProfond, fontWeight: FontWeight.w700)),
                              ),
                              title: Text(c.nom),
                              subtitle: Text(c.soldeDette > 0 ? context.t.clientDoit(formatFcfa(c.soldeDette)) : (c.telephone ?? '')),
                              onTap: () => Navigator.pop(context, ChoixClient(c)),
                            ),
                          if (_clients!.isEmpty)
                            Padding(padding: const EdgeInsets.all(Espace.l), child: Center(child: Text(context.t.clientAucunTrouve))),
                        ],
                      ),
              ),
              const SizedBox(height: Espace.s),
              OutlinedButton.icon(
                key: const Key('nouveau-client'),
                onPressed: () => setState(() {
                  _creation = true;
                  _nom.text = _q;
                }),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(context.t.clientNouveau),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
