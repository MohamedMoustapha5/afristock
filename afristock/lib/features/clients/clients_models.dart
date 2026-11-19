import '../ventes/ventes_models.dart';

/// Une dette ouverte d'un client : issue d'une vente à crédit ou payée en partie.
class DetteOuverte {
  const DetteOuverte({
    required this.id,
    required this.venteId,
    required this.numero,
    required this.date,
    required this.montantInitial,
    required this.resteAPayer,
  });

  final int id;
  final int venteId;
  final String numero;
  final DateTime date;
  final int montantInitial;
  final int resteAPayer;

  int get dejaPaye => montantInitial - resteAPayer;

  factory DetteOuverte.fromJson(Map<String, dynamic> j) => DetteOuverte(
        id: j['id'] as int,
        venteId: j['vente_id'] as int,
        numero: j['numero'] as String,
        date: DateTime.parse(j['date'] as String),
        montantInitial: j['montant_initial'] as int,
        resteAPayer: j['reste_a_payer'] as int,
      );
}

/// Un paiement du client (une opération, même si elle solde plusieurs dettes).
class RemboursementRecu {
  const RemboursementRecu({
    required this.operationUuid,
    required this.montant,
    required this.mode,
    required this.date,
    this.reference,
    this.utilisateur,
  });

  final String operationUuid;
  final int montant;
  final ModePaiement mode;
  final DateTime date;
  final String? reference;
  final String? utilisateur;

  factory RemboursementRecu.fromJson(Map<String, dynamic> j) => RemboursementRecu(
        operationUuid: j['operation_uuid'] as String,
        montant: j['montant'] as int,
        mode: ModePaiement.depuisCode(j['mode'] as String),
        date: DateTime.parse(j['date'] as String),
        reference: j['reference'] as String?,
        utilisateur: j['utilisateur'] as String?,
      );
}

/// Fiche complète d'un client (CLI-01 à CLI-03).
class FicheClient {
  const FicheClient({
    required this.client,
    required this.nombreVentes,
    required this.totalAchats,
    this.derniereVente,
    this.dettes = const [],
    this.remboursements = const [],
  });

  final Client client;
  final int nombreVentes;
  final int totalAchats;
  final DateTime? derniereVente;
  final List<DetteOuverte> dettes;
  final List<RemboursementRecu> remboursements;

  factory FicheClient.fromJson(Map<String, dynamic> j) {
    final derniere = j['derniere_vente'] as String?;
    return FicheClient(
      client: Client.fromJson(j),
      nombreVentes: j['nombre_ventes'] as int,
      totalAchats: j['total_achats'] as int,
      derniereVente: derniere == null ? null : DateTime.parse(derniere),
      dettes: [for (final d in j['dettes'] as List) DetteOuverte.fromJson(d as Map<String, dynamic>)],
      remboursements: [for (final r in j['remboursements'] as List) RemboursementRecu.fromJson(r as Map<String, dynamic>)],
    );
  }
}

/// Comment un paiement a été réparti sur les dettes.
class RepartitionDette {
  const RepartitionDette({required this.numero, required this.montant, required this.resteAPayer, required this.soldee});

  final String numero;
  final int montant;
  final int resteAPayer;
  final bool soldee;
}

class ResultatRemboursement {
  const ResultatRemboursement({required this.montant, required this.repartition, required this.soldeClient});

  final int montant;
  final List<RepartitionDette> repartition;
  final int soldeClient;

  factory ResultatRemboursement.fromJson(Map<String, dynamic> j) => ResultatRemboursement(
        montant: j['montant'] as int,
        soldeClient: (j['client'] as Map<String, dynamic>)['solde_dette'] as int,
        repartition: [
          for (final r in j['repartition'] as List)
            RepartitionDette(
              numero: r['numero'] as String,
              montant: r['montant'] as int,
              resteAPayer: r['reste_a_payer'] as int,
              soldee: r['soldee'] as bool,
            ),
        ],
      );
}

/// Total à recevoir de tous les clients.
class ResumeDettes {
  const ResumeDettes({required this.totalDu, required this.nombreDebiteurs, required this.nombreDettes, this.nombreEchues = 0});

  final int totalDu;
  final int nombreDebiteurs;
  final int nombreDettes;
  final int nombreEchues;

  factory ResumeDettes.fromJson(Map<String, dynamic> j) => ResumeDettes(
        totalDu: j['total_du'] as int,
        nombreDebiteurs: j['nombre_debiteurs'] as int,
        nombreDettes: j['nombre_dettes'] as int,
        nombreEchues: (j['nombre_echues'] as int?) ?? 0,
      );
}
