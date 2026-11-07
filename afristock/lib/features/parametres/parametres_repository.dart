import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

/// Profil de l'entreprise et réglages de facturation (PAR-01 à PAR-03).
class Parametres {
  const Parametres({
    required this.nom,
    required this.tauxTva,
    required this.prefixeFacture,
    required this.seuilAlerteDefaut,
    this.adresse,
    this.telephone,
    this.niu,
    this.mentionsLegales,
    this.devise = 'XAF',
  });

  final String nom;
  final String? adresse;
  final String? telephone;
  final String? niu;
  final String devise;
  final double tauxTva;
  final String prefixeFacture;
  final String? mentionsLegales;
  final double seuilAlerteDefaut;

  factory Parametres.fromJson(Map<String, dynamic> j) {
    final e = j['entreprise'] as Map<String, dynamic>;
    final p = j['parametres'] as Map<String, dynamic>;
    return Parametres(
      nom: e['nom'] as String,
      adresse: e['adresse'] as String?,
      telephone: e['telephone'] as String?,
      niu: e['niu'] as String?,
      devise: (e['devise'] as String?) ?? 'XAF',
      tauxTva: (p['taux_tva'] as num).toDouble(),
      prefixeFacture: p['prefixe_facture'] as String,
      mentionsLegales: p['mentions_legales'] as String?,
      seuilAlerteDefaut: (p['seuil_alerte_defaut'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'adresse': adresse,
        'telephone': telephone,
        'niu': niu,
        'taux_tva': tauxTva,
        'prefixe_facture': prefixeFacture,
        'mentions_legales': mentionsLegales,
        'seuil_alerte_defaut': seuilAlerteDefaut,
      };
}

abstract class ParametresRepository {
  Future<Parametres> lire();

  Future<Parametres> enregistrer(Parametres p);
}

class ApiParametresRepository implements ParametresRepository {
  ApiParametresRepository(this._dio);

  final Dio _dio;

  @override
  Future<Parametres> lire() =>
      appelApi(() async => Parametres.fromJson((await _dio.get('/parametres')).data as Map<String, dynamic>));

  @override
  Future<Parametres> enregistrer(Parametres p) => appelApi(
      () async => Parametres.fromJson((await _dio.put('/parametres', data: p.toJson())).data as Map<String, dynamic>));
}

final parametresRepositoryProvider =
    Provider<ParametresRepository>((ref) => ApiParametresRepository(ref.watch(dioProvider)));

final parametresProvider = FutureProvider.autoDispose<Parametres>(
  (ref) => ref.watch(parametresRepositoryProvider).lire(),
);
