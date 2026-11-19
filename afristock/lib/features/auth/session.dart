/// Informations de l'utilisateur connecté, telles que renvoyées par `/auth/me`.
class Session {
  const Session({
    required this.userNom,
    required this.roleCode,
    required this.roleNom,
    required this.permissions,
    required this.entrepriseNom,
    this.abonnementStatut,
    this.abonnementPlan,
    this.abonnementFin,
    this.userId,
    this.entrepriseId,
    this.entrepriseAdresse,
    this.logoUrl,
  });

  final String userNom;
  final String roleCode;
  final String roleNom;
  final List<String> permissions;
  final String entrepriseNom;
  final String? abonnementStatut;
  final String? abonnementPlan;
  final DateTime? abonnementFin;

  /// Identifiants serveur : rattachent les opérations hors-ligne à leur auteur (jamais envoyées par un autre compte).
  final int? userId;
  final int? entrepriseId;
  final String? entrepriseAdresse;

  /// Adresse (protégée) du logo de l'entreprise, s'il y en a un.
  final String? logoUrl;

  /// Clé du stockage local de cet utilisateur.
  String get proprietaire => '${entrepriseId ?? 0}:${userId ?? 0}';

  /// Le propriétaire possède la permission joker `*`.
  bool peut(String permission) =>
      permissions.contains('*') || permissions.contains(permission);

  /// Jours restants avant la fin de l'abonnement (ou de l'essai).
  int? joursRestants([DateTime? maintenant]) {
    if (abonnementFin == null) return null;
    final today = maintenant ?? DateTime.now();
    final jour = DateTime(today.year, today.month, today.day);
    return abonnementFin!.difference(jour).inDays;
  }

  factory Session.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final role = user['role'] as Map<String, dynamic>;
    final abonnement = json['abonnement'] as Map<String, dynamic>?;
    final fin = abonnement?['date_fin'] as String?;

    return Session(
      userNom: user['nom'] as String,
      roleCode: role['code'] as String,
      roleNom: role['nom'] as String,
      permissions: List<String>.from(role['permissions'] as List),
      entrepriseNom: (json['entreprise'] as Map<String, dynamic>)['nom'] as String,
      abonnementStatut: abonnement?['statut'] as String?,
      abonnementPlan: abonnement?['plan'] as String?,
      abonnementFin: fin == null ? null : DateTime.parse(fin),
      userId: user['id'] as int?,
      entrepriseId: (json['entreprise'] as Map<String, dynamic>)['id'] as int?,
      entrepriseAdresse: (json['entreprise'] as Map<String, dynamic>)['adresse'] as String?,
      logoUrl: (json['entreprise'] as Map<String, dynamic>)['logo_url'] as String?,
    );
  }
}

/// Réponse de connexion / d'inscription : jeton + session.
class AuthResult {
  const AuthResult(this.token, this.session);

  final String token;
  final Session session;
}
