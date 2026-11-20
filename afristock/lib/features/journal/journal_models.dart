/// Une ligne du journal d'activité (UTI-05) : qui a fait quoi, et quand.
class EntreeJournal {
  const EntreeJournal({
    required this.id,
    required this.action,
    required this.date,
    this.entite,
    this.utilisateur,
    this.details = const {},
  });

  final int id;
  final String action;
  final DateTime date;
  final String? entite;
  final String? utilisateur;

  /// Données complémentaires propres à l'action (numéro de vente, motif…). Vide si l'API n'en fournit pas.
  final Map<String, dynamic> details;

  /// Action menée par l'équipe AfriStock depuis la console d'administration.
  bool get parAdministrateur => details['par_administrateur'] == true;

  factory EntreeJournal.fromJson(Map<String, dynamic> j) => EntreeJournal(
        id: j['id'] as int,
        action: j['action'] as String,
        entite: j['entite'] as String?,
        utilisateur: j['utilisateur'] as String?,
        // Les détails sont parfois une liste (ex. noms des champs modifiés) : on ne garde que les paires clé-valeur.
        details: j['details'] is Map ? Map<String, dynamic>.from(j['details'] as Map) : const {},
        date: DateTime.parse(j['date'] as String),
      );
}

class PageJournal {
  const PageJournal(this.entrees, {required this.page, required this.derniere});

  final List<EntreeJournal> entrees;
  final int page;
  final int derniere;

  bool get aSuite => page < derniere;
}
