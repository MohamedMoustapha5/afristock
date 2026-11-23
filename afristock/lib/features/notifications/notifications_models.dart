// Notifications (NOT-01) : le serveur envoie un type et des données ; le texte est écrit ici, dans la langue de l'utilisateur.

enum TypeNotification {
  rupture('rupture'),
  stockBas('stock_bas'),
  detteEchue('dette_echue'),
  abonnementFin('abonnement_fin'),
  inconnu('');

  const TypeNotification(this.code);

  final String code;

  static TypeNotification depuisCode(String code) =>
      TypeNotification.values.firstWhere((t) => t.code == code, orElse: () => inconnu);
}

class NotificationItem {
  const NotificationItem({required this.id, required this.type, required this.donnees, required this.lue, required this.date});

  final int id;
  final TypeNotification type;
  final Map<String, dynamic> donnees;
  final bool lue;
  final DateTime date;

  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: j['id'] as int,
        type: TypeNotification.depuisCode(j['type'] as String),
        donnees: Map<String, dynamic>.from(j['donnees'] as Map),
        lue: j['lue'] as bool,
        date: DateTime.parse(j['date'] as String),
      );

  NotificationItem marquee() => NotificationItem(id: id, type: type, donnees: donnees, lue: true, date: date);

  String get produit => '${donnees['produit'] ?? ''}';
  String get client => '${donnees['client'] ?? ''}';
  int? get produitId => donnees['produit_id'] as int?;
  int? get clientId => donnees['client_id'] as int?;
  double get stock => (donnees['stock'] as num? ?? 0).toDouble();
  String get unite => '${donnees['unite'] ?? ''}';
  int get montant => (donnees['montant'] as num? ?? 0).toInt();
  int get jours => (donnees['jours'] as num? ?? 0).toInt();
  String get numero => '${donnees['numero'] ?? ''}';
  String get plan => '${donnees['plan'] ?? ''}';
  DateTime? get dateFin => DateTime.tryParse('${donnees['date_fin'] ?? ''}');
}

class PageNotifications {
  const PageNotifications(this.items, {required this.nonLues});

  final List<NotificationItem> items;
  final int nonLues;
}
