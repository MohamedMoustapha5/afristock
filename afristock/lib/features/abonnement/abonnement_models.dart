// Écran « Abonnement » : état de l'abonnement, plans proposés et façon de payer (renvoyés par GET /abonnement,
// ou joints au refus de connexion quand l'abonnement a expiré).

class EtatAbonnement {
  const EtatAbonnement({
    required this.statut,
    required this.plan,
    required this.planCode,
    required this.dateFin,
    required this.joursRestants,
    required this.actif,
  });

  /// `essai`, `actif`, `en_retard`, `suspendu`, `expire`, `resilie`.
  final String statut;
  final String plan;
  final String planCode;
  final DateTime dateFin;

  /// 0 = se termine aujourd'hui ; négatif = déjà terminé.
  final int joursRestants;

  /// L'abonnement donne encore accès à l'application.
  final bool actif;

  factory EtatAbonnement.fromJson(Map<String, dynamic> j) => EtatAbonnement(
        statut: j['statut'] as String,
        plan: j['plan'] as String,
        planCode: j['plan_code'] as String? ?? '',
        dateFin: DateTime.parse(j['date_fin'] as String),
        joursRestants: (j['jours_restants'] as num?)?.toInt() ?? 0,
        actif: j['actif'] as bool? ?? true,
      );
}

class PlanPropose {
  const PlanPropose({required this.code, required this.nom, required this.prixMensuel, this.maxUtilisateurs, this.maxProduits});

  final String code;
  final String nom;

  /// En FCFA ; 0 = prix pas encore fixé.
  final int prixMensuel;

  /// `null` = illimité.
  final int? maxUtilisateurs;
  final int? maxProduits;

  factory PlanPropose.fromJson(Map<String, dynamic> j) => PlanPropose(
        code: j['code'] as String,
        nom: j['nom'] as String,
        prixMensuel: (j['prix_mensuel'] as num?)?.toInt() ?? 0,
        maxUtilisateurs: (j['max_utilisateurs'] as num?)?.toInt(),
        maxProduits: (j['max_produits'] as num?)?.toInt(),
      );
}

/// Un numéro Mobile Money (MTN MoMo ou Orange Money) et le nom qui s'affiche à l'envoi.
class CompteMobileMoney {
  const CompteMobileMoney({required this.numero, this.titulaire});

  final String numero;
  final String? titulaire;

  static CompteMobileMoney? fromJson(Object? j) {
    if (j is! Map || (j['numero'] as String? ?? '').isEmpty) return null;
    return CompteMobileMoney(numero: j['numero'] as String, titulaire: j['titulaire'] as String?);
  }
}

class InfosPaiement {
  const InfosPaiement({
    required this.entreprise,
    required this.reference,
    this.momo,
    this.orange,
    this.whatsapp,
    this.instructions,
    this.saspayDisponible = false,
    this.saspayAutorise = false,
  });

  final String entreprise;

  /// Référence à indiquer en payant (AFS-00042) : l'équipe AfriStock retrouve ainsi l'entreprise.
  final String reference;
  final CompteMobileMoney? momo;
  final CompteMobileMoney? orange;
  final String? whatsapp;
  final String? instructions;
  final bool saspayDisponible;
  final bool saspayAutorise;

  /// Au moins un numéro où envoyer l'argent.
  bool get configure => momo != null || orange != null;

  factory InfosPaiement.fromJson(Map<String, dynamic> j) => InfosPaiement(
        entreprise: j['entreprise'] as String? ?? '',
        reference: j['reference'] as String,
        momo: CompteMobileMoney.fromJson(j['momo']),
        orange: CompteMobileMoney.fromJson(j['orange']),
        whatsapp: _texte(j['whatsapp']),
        instructions: _texte(j['instructions']),
        saspayDisponible: j['saspay_disponible'] as bool? ?? false,
        saspayAutorise: j['saspay_autorise'] as bool? ?? false,
      );
}

class InfosAbonnement {
  const InfosAbonnement({required this.abonnement, required this.plans, required this.paiement});

  final EtatAbonnement? abonnement;
  final List<PlanPropose> plans;
  final InfosPaiement paiement;

  factory InfosAbonnement.fromJson(Map<String, dynamic> j) => InfosAbonnement(
        abonnement: j['abonnement'] == null ? null : EtatAbonnement.fromJson(j['abonnement'] as Map<String, dynamic>),
        plans: [for (final p in j['plans'] as List? ?? const []) PlanPropose.fromJson(p as Map<String, dynamic>)],
        paiement: InfosPaiement.fromJson(j['paiement'] as Map<String, dynamic>),
      );
}

String? _texte(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;

class CheckoutAbonnement {
  const CheckoutAbonnement({required this.id, required this.url});

  final String id;
  final Uri url;

  factory CheckoutAbonnement.fromJson(Map<String, dynamic> json) => CheckoutAbonnement(
        id: json['id'] as String,
        url: Uri.parse(json['checkout_url'] as String),
      );
}

class RenouvellementAbonnement {
  const RenouvellementAbonnement({required this.infos, required this.jeton});

  final InfosAbonnement infos;
  final String jeton;
}
