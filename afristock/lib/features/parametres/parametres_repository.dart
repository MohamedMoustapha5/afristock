import 'dart:typed_data';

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
    this.delaiDetteJours = 30,
    this.logoUrl,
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

  /// Au-delà de ce nombre de jours, une dette impayée est « échue » (notification).
  final int delaiDetteJours;
  final String? logoUrl;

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
      delaiDetteJours: (p['delai_dette_jours'] as int?) ?? 30,
      logoUrl: e['logo_url'] as String?,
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
        'delai_dette_jours': delaiDetteJours,
      };
}

abstract class ParametresRepository {
  Future<Parametres> lire();

  Future<Parametres> enregistrer(Parametres p);

  /// Logo de l'entreprise (JPEG, PNG ou WebP) ; renvoie son adresse.
  Future<String?> envoyerLogo(Uint8List octets);

  Future<void> supprimerLogo();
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

  @override
  Future<String?> envoyerLogo(Uint8List octets) => appelApi(() async {
        final r = await _dio.post('/entreprise/logo', data: FormData.fromMap({'image': MultipartFile.fromBytes(octets, filename: 'logo.png')}));
        return (r.data as Map<String, dynamic>)['logo_url'] as String?;
      });

  @override
  Future<void> supprimerLogo() => appelApi(() => _dio.delete('/entreprise/logo'));
}

final parametresRepositoryProvider =
    Provider<ParametresRepository>((ref) => ApiParametresRepository(ref.watch(dioProvider)));

final parametresProvider = FutureProvider.autoDispose<Parametres>(
  (ref) => ref.watch(parametresRepositoryProvider).lire(),
);
