/// Rôles qu'un propriétaire peut attribuer à un employé (le propriétaire lui-même n'est pas attribuable).
const rolesAttribuables = <(String, String)>[
  ('vendeur', 'Vendeur / Caissier'),
  ('magasinier', 'Magasinier'),
  ('comptable', 'Comptable'),
];

class Employe {
  const Employe({
    required this.id,
    required this.nom,
    required this.roleCode,
    required this.roleNom,
    required this.actif,
    this.email,
    this.telephone,
  });

  final int id;
  final String nom;
  final String? email;
  final String? telephone;
  final String roleCode;
  final String roleNom;
  final bool actif;

  bool get estProprietaire => roleCode == 'proprietaire';

  /// E-mail, à défaut téléphone.
  String get contact => email ?? telephone ?? '';

  factory Employe.fromJson(Map<String, dynamic> j) {
    final role = j['role'] as Map<String, dynamic>;
    return Employe(
      id: j['id'] as int,
      nom: j['nom'] as String,
      email: j['email'] as String?,
      telephone: j['telephone'] as String?,
      roleCode: role['code'] as String,
      roleNom: role['nom'] as String,
      actif: j['statut'] == 'actif',
    );
  }
}
