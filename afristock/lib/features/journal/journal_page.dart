import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'journal_models.dart';
import 'journal_repository.dart';

/// Journal d'activité (UTI-05), réservé au propriétaire : les actions de l'équipe, les plus récentes d'abord.
class JournalPage extends ConsumerStatefulWidget {
  const JournalPage({super.key});

  @override
  ConsumerState<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends ConsumerState<JournalPage> {
  final List<EntreeJournal> _entrees = [];
  PageJournal? _derniere;
  bool _charge = false;
  Object? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger({bool depuisLeDebut = false}) async {
    if (_charge) return;
    setState(() {
      _charge = true;
      _erreur = null;
    });
    try {
      final suivante = depuisLeDebut ? 1 : (_derniere?.page ?? 0) + 1;
      final page = await ref.read(journalRepositoryProvider).page(suivante);
      if (!mounted) return;
      setState(() {
        if (depuisLeDebut) _entrees.clear();
        _entrees.addAll(page.entrees);
        _derniere = page;
      });
    } catch (e) {
      if (mounted) setState(() => _erreur = e);
    } finally {
      if (mounted) setState(() => _charge = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget corps;
    if (_derniere == null && _erreur != null) {
      corps = EtatErreur(
        message: _erreur is ApiException ? (_erreur! as ApiException).message : context.t.communChargementImpossible,
        onRetry: _charger,
      );
    } else if (_derniere == null) {
      corps = const Center(child: CircularProgressIndicator());
    } else if (_entrees.isEmpty) {
      corps = Center(child: Text(context.t.journalVide, key: const Key('journal-vide')));
    } else {
      corps = RefreshIndicator(
        onRefresh: () => _charger(depuisLeDebut: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < _entrees.length; i++) ...[
                  if (i > 0) const Divider(indent: Espace.l, endIndent: Espace.l),
                  _LigneJournal(_entrees[i]),
                ],
              ]),
            ),
            if (_derniere!.aSuite) ...[
              const SizedBox(height: Espace.m),
              OutlinedButton(
                key: const Key('journal-voir-plus'),
                onPressed: _charge ? null : _charger,
                child: _charge
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(context.t.journalChargerPlus),
              ),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t.journalTitre)),
      body: ContenuCentre(child: corps),
    );
  }
}

class _LigneJournal extends StatelessWidget {
  const _LigneJournal(this.entree);

  final EntreeJournal entree;

  /// Libellé lisible de l'action ; un code inconnu (version plus récente de l'API) reste affiché tel quel.
  static String libelle(BuildContext context, String code) {
    final t = context.t;
    return switch (code) {
      'inscription' => t.journalAction_inscription,
      'connexion' => t.journalAction_connexion,
      'mot_de_passe_reinitialise' => t.journalAction_mot_de_passe_reinitialise,
      'vente_creee' => t.journalAction_vente_creee,
      'vente_annulee' => t.journalAction_vente_annulee,
      'remboursement_enregistre' => t.journalAction_remboursement_enregistre,
      'client_cree' => t.journalAction_client_cree,
      'client_modifie' => t.journalAction_client_modifie,
      'produit_cree' => t.journalAction_produit_cree,
      'produit_modifie' => t.journalAction_produit_modifie,
      'produit_archive' => t.journalAction_produit_archive,
      'produit_photo' => t.journalAction_produit_photo,
      'logo_modifie' => t.journalAction_logo_modifie,
      'parametres_modifies' => t.journalAction_parametres_modifies,
      'employe_cree' => t.journalAction_employe_cree,
      'employe_modifie' => t.journalAction_employe_modifie,
      'entreprise_suspendue' => t.journalAction_entreprise_suspendue,
      'entreprise_reactivee' => t.journalAction_entreprise_reactivee,
      'abonnement_modifie' => t.journalAction_abonnement_modifie,
      _ => t.journalAction_autre(code),
    };
  }

  /// Précision utile pour les ventes (numéro, montant, motif d'annulation) ; rien pour les autres actions.
  String? _precision(BuildContext context) {
    final d = entree.details;
    final numero = d['numero'];
    final total = d['total'];
    final motif = d['motif'];
    final morceaux = <String>[
      if (numero != null && total is num) context.t.journalVenteDetail('$numero', formatFcfa(total)) else if (numero != null) '$numero',
      if (motif is String && motif.isNotEmpty) context.t.journalMotif(motif),
    ];
    return morceaux.isEmpty ? null : morceaux.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final auteur = entree.parAdministrateur ? context.t.journalParAdmin : (entree.utilisateur ?? context.t.journalSysteme);
    final precision = _precision(context);
    return Padding(
      key: Key('journal-${entree.id}'),
      padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(libelle(context, entree.action), style: texte.titleSmall?.copyWith(fontSize: 15)),
        if (precision != null) Text(precision, style: texte.bodyMedium),
        const SizedBox(height: 2),
        Text('$auteur · ${formatDateHeure(entree.date)}', style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
      ]),
    );
  }
}
