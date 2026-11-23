import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'abonnement_models.dart';
import 'abonnement_repository.dart';

/// Ouvre un lien hors de l'application (WhatsApp). Remplacé dans les tests.
final ouvrirLienProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// « Mon abonnement » : état, plans proposés et comment payer (MoMo / Orange Money, référence, preuve par WhatsApp).
/// Le paiement se fait hors de l'application ; l'équipe AfriStock prolonge l'abonnement dès réception.
///
/// Avec [infosExpire], la page s'ouvre depuis la connexion refusée (abonnement expiré) : il n'y a pas de session,
/// les informations viennent de la réponse de refus et rien n'est rechargé.
class AbonnementPage extends ConsumerWidget {
  const AbonnementPage({super.key, this.infosExpire});

  final InfosAbonnement? infosExpire;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget corps;
    if (infosExpire != null) {
      corps = _Contenu(infos: infosExpire!, expire: true);
    } else {
      corps = ref.watch(infosAbonnementProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EtatErreur(
              message: e is ApiException ? e.message : context.t.erreurReseau,
              onRetry: () => ref.invalidate(infosAbonnementProvider),
            ),
            data: (infos) => RefreshIndicator(
              onRefresh: () => ref.refresh(infosAbonnementProvider.future),
              child: _Contenu(infos: infos, expire: false),
            ),
          );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t.abonnementTitre)),
      body: ContenuCentre(child: corps),
    );
  }
}

class _Contenu extends ConsumerStatefulWidget {
  const _Contenu({required this.infos, required this.expire});

  final InfosAbonnement infos;
  final bool expire;

  @override
  ConsumerState<_Contenu> createState() => _ContenuState();
}

class _ContenuState extends ConsumerState<_Contenu> {
  String? _planChoisi;

  @override
  void initState() {
    super.initState();
    final plans = widget.infos.plans;
    final actuel = widget.infos.abonnement?.planCode;
    // Par défaut : le plan payant en cours (renouvellement), sinon le premier proposé.
    _planChoisi = plans.any((p) => p.code == actuel) ? actuel : (plans.isEmpty ? null : plans.first.code);
  }

  PlanPropose? get _plan => widget.infos.plans.where((p) => p.code == _planChoisi).firstOrNull;

  Future<void> _copier(String valeur) async {
    await Clipboard.setData(ClipboardData(text: valeur));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.t.abonnementCopie(valeur))));
  }

  Future<void> _envoyerPreuve(String numero) async {
    final paiement = widget.infos.paiement;
    final message = context.t.abonnementMessageWhatsapp(paiement.entreprise, paiement.reference, _plan?.nom ?? '—');
    final chiffres = numero.replaceAll(RegExp(r'\D'), '');
    final ouvert = await ref.read(ouvrirLienProvider)(Uri.https('wa.me', '/$chiffres', {'text': message}));
    if (!ouvert && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.abonnementWhatsappImpossible(numero))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final infos = widget.infos;
    final paiement = infos.paiement;
    final plan = _plan;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.xxl),
      children: [
        if (widget.expire) ...[
          _Bandeau(
            key: const Key('abonnement-expire'),
            icone: Icons.lock_clock_outlined,
            couleur: Couleurs.danger,
            fond: Couleurs.dangerClair,
            titre: t.abonnementExpireTitre,
            message: t.abonnementExpireMessage,
          ),
          const SizedBox(height: Espace.m),
        ],
        if (infos.abonnement != null) ...[_CarteEtat(infos.abonnement!), const SizedBox(height: Espace.l)],

        if (infos.plans.isNotEmpty) ...[
          SectionTitre(t.abonnementPlansTitre),
          for (final p in infos.plans) ...[
            _CartePlan(
              plan: p,
              choisi: p.code == _planChoisi,
              actuel: p.code == infos.abonnement?.planCode,
              onTap: () => setState(() => _planChoisi = p.code),
            ),
            const SizedBox(height: Espace.s),
          ],
          const SizedBox(height: Espace.m),
        ],

        SectionTitre(t.abonnementPayerTitre),
        if (!paiement.configure)
          _Bandeau(
            key: const Key('abonnement-sans-moyen'),
            icone: Icons.info_outline_rounded,
            couleur: Couleurs.attention,
            fond: Couleurs.attentionClair,
            titre: t.abonnementPasDeMoyenTitre,
            message: t.abonnementPasDeMoyen,
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Espace.l),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Etape(
                  numero: 1,
                  texte: plan != null && plan.prixMensuel > 0
                      ? t.abonnementEtape1Montant(formatFcfa(plan.prixMensuel), plan.nom)
                      : t.abonnementEtape1,
                ),
                if (paiement.momo != null)
                  _LigneCopiable(
                    key: const Key('copier-momo'),
                    libelle: 'MTN MoMo',
                    valeur: paiement.momo!.numero,
                    detail: paiement.momo!.titulaire == null ? null : t.abonnementTitulaire(paiement.momo!.titulaire!),
                    couleur: const Color(0xFFB58900),
                    onCopier: _copier,
                  ),
                if (paiement.orange != null)
                  _LigneCopiable(
                    key: const Key('copier-orange'),
                    libelle: 'Orange Money',
                    valeur: paiement.orange!.numero,
                    detail: paiement.orange!.titulaire == null ? null : t.abonnementTitulaire(paiement.orange!.titulaire!),
                    couleur: const Color(0xFFE35205),
                    onCopier: _copier,
                  ),
                const SizedBox(height: Espace.m),
                _Etape(numero: 2, texte: t.abonnementEtape2),
                _LigneCopiable(
                  key: const Key('copier-reference'),
                  libelle: t.abonnementReference,
                  valeur: paiement.reference,
                  couleur: Couleurs.bleu,
                  onCopier: _copier,
                ),
                const SizedBox(height: Espace.m),
                _Etape(numero: 3, texte: paiement.whatsapp != null ? t.abonnementEtape3 : t.abonnementEtape3SansWhatsapp),
                if (paiement.whatsapp != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 36, top: Espace.xs),
                    child: OutlinedButton.icon(
                      key: const Key('bouton-whatsapp'),
                      onPressed: () => _envoyerPreuve(paiement.whatsapp!),
                      icon: const Icon(Icons.chat_outlined),
                      label: Text(t.abonnementEnvoyerWhatsapp),
                    ),
                  ),
                const SizedBox(height: Espace.m),
                _Etape(numero: 4, texte: t.abonnementEtape4),
                if (paiement.instructions != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 36, top: Espace.xs),
                    child: Text(
                      paiement.instructions!,
                      key: const Key('abonnement-instructions'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                    ),
                  ),
              ]),
            ),
          ),

        if (widget.expire) ...[
          const SizedBox(height: Espace.l),
          OutlinedButton(
            key: const Key('abonnement-retour-connexion'),
            onPressed: () => context.go('/connexion'),
            child: Text(t.abonnementRetourConnexion),
          ),
        ],
      ],
    );
  }
}

/// Libellé du statut tel que l'entreprise le comprend.
String libelleStatutAbonnement(BuildContext context, EtatAbonnement etat) {
  final t = context.t;
  if (!etat.actif) return t.abonnementStatutExpire;
  return switch (etat.statut) {
    'essai' => t.reglagesEssaiGratuit,
    'en_retard' => t.abonnementStatutEnRetard,
    _ => t.homeActif,
  };
}

class _CarteEtat extends StatelessWidget {
  const _CarteEtat(this.etat);

  final EtatAbonnement etat;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final texte = Theme.of(context).textTheme;
    final (couleur, fond) = !etat.actif
        ? (Couleurs.danger, Couleurs.dangerClair)
        : etat.statut == 'en_retard' || etat.joursRestants <= 7
            ? (Couleurs.attention, Couleurs.attentionClair)
            : (Couleurs.succes, Couleurs.succesClair);
    final echeance = !etat.actif
        ? t.abonnementTermineLe(formatDate(etat.dateFin))
        : etat.joursRestants <= 0
            ? t.homeSeTermineAujourdhui
            : '${t.abonnementValableJusquau(formatDate(etat.dateFin))} · ${t.homeEncoreJours(etat.joursRestants)}';

    return Card(
      key: const Key('abonnement-etat'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Row(children: [
          IconeTeintee(Icons.workspace_premium_outlined, couleur: couleur, fond: fond),
          const SizedBox(width: Espace.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(etat.plan, style: texte.titleMedium),
              const SizedBox(height: 2),
              Text(echeance, key: const Key('abonnement-echeance'), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            ]),
          ),
          const SizedBox(width: Espace.s),
          Pastille(libelleStatutAbonnement(context, etat), couleur: couleur, fond: fond),
        ]),
      ),
    );
  }
}

class _CartePlan extends StatelessWidget {
  const _CartePlan({required this.plan, required this.choisi, required this.actuel, required this.onTap});

  final PlanPropose plan;
  final bool choisi;
  final bool actuel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final texte = Theme.of(context).textTheme;
    final limites = [
      plan.maxUtilisateurs == null ? t.abonnementUtilisateursIllimites : t.abonnementUtilisateurs(plan.maxUtilisateurs!),
      plan.maxProduits == null ? t.abonnementProduitsIllimites : t.abonnementProduits(formatNombre(plan.maxProduits!)),
    ].join(' · ');

    return Card(
      key: Key('plan-${plan.code}'),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.moyen),
        side: BorderSide(color: choisi ? Couleurs.bleu : Couleurs.bordure, width: choisi ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(children: [
            Icon(choisi ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: choisi ? Couleurs.bleu : Couleurs.texteDiscret),
            const SizedBox(width: Espace.m),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(plan.nom, style: texte.titleSmall)),
                  if (actuel) ...[
                    const SizedBox(width: Espace.s),
                    Pastille(t.abonnementPlanActuel, couleur: Couleurs.bleu, fond: Couleurs.bleuClair),
                  ],
                ]),
                const SizedBox(height: 2),
                Text(limites, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
              ]),
            ),
            const SizedBox(width: Espace.s),
            Text(
              plan.prixMensuel > 0 ? t.abonnementParMois(formatFcfa(plan.prixMensuel)) : t.abonnementPrixSurDemande,
              key: Key('prix-${plan.code}'),
              textAlign: TextAlign.end,
              style: texte.titleSmall?.copyWith(color: Couleurs.bleu),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Etape extends StatelessWidget {
  const _Etape({required this.numero, required this.texte});

  final int numero;
  final String texte;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Couleurs.bleu, shape: BoxShape.circle),
          child: Text('$numero', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(texte, style: Theme.of(context).textTheme.bodyMedium))),
      ]);
}

/// Un numéro ou une référence à recopier, avec un bouton « Copier ».
class _LigneCopiable extends StatelessWidget {
  const _LigneCopiable({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.couleur,
    required this.onCopier,
    this.detail,
  });

  final String libelle;
  final String valeur;
  final String? detail;
  final Color couleur;
  final Future<void> Function(String) onCopier;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(left: 36, top: Espace.s),
      padding: const EdgeInsets.fromLTRB(Espace.m, Espace.s, Espace.xs, Espace.s),
      decoration: BoxDecoration(
        color: Couleurs.fond,
        borderRadius: BorderRadius.circular(Rayon.petit),
        border: Border(left: BorderSide(color: couleur, width: 3)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(libelle, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            SelectableText(valeur, style: texte.titleMedium?.copyWith(letterSpacing: 0.5)),
            if (detail != null) Text(detail!, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
          ]),
        ),
        TextButton.icon(
          onPressed: () => onCopier(valeur),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(context.t.abonnementCopier),
        ),
      ]),
    );
  }
}

/// Encadré coloré : abonnement expiré, moyens de paiement absents, fin proche (accueil).
class _Bandeau extends StatelessWidget {
  const _Bandeau({super.key, required this.icone, required this.couleur, required this.fond, required this.titre, required this.message});

  final IconData icone;
  final Color couleur;
  final Color fond;
  final String titre;
  final String message;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Espace.m),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(Rayon.moyen)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, color: couleur),
        const SizedBox(width: Espace.m),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: texte.titleSmall?.copyWith(color: couleur)),
            const SizedBox(height: 2),
            Text(message, style: texte.bodyMedium?.copyWith(color: Couleurs.texte)),
          ]),
        ),
      ]),
    );
  }
}

/// Accueil : prévient le gérant quand l'abonnement se termine dans 7 jours ou moins.
class BandeauFinAbonnement extends StatelessWidget {
  const BandeauFinAbonnement({super.key, required this.jours});

  final int jours;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Material(
      key: const Key('bandeau-abonnement'),
      color: Couleurs.attentionClair,
      borderRadius: BorderRadius.circular(Rayon.moyen),
      child: InkWell(
        borderRadius: BorderRadius.circular(Rayon.moyen),
        onTap: () => context.push('/abonnement'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Espace.m, Espace.s, Espace.xs, Espace.s),
          child: Row(children: [
            const Icon(Icons.schedule_rounded, color: Couleurs.attention),
            const SizedBox(width: Espace.m),
            Expanded(child: Text(context.t.accueilAbonnementFin(jours), style: texte.bodyMedium?.copyWith(color: Couleurs.attention, fontWeight: FontWeight.w600))),
            TextButton(onPressed: () => context.push('/abonnement'), child: Text(context.t.accueilRenouveler)),
          ]),
        ),
      ),
    );
  }
}
