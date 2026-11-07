import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../stock/models.dart';
import 'ventes_models.dart';

abstract class VentesRepository {
  /// [uuid] identifie la vente : la renvoyer (coupure réseau) ne l'enregistre pas deux fois.
  Future<Vente> creer({
    required String uuid,
    required List<LignePanier> lignes,
    required List<PaiementSaisi> paiements,
    int remise = 0,
    int? clientId,
  });

  Future<Resultats<Vente>> ventes({DateTime? du, DateTime? au, String? statut, int page = 1});

  Future<Vente> vente(int id);

  Future<Vente> annuler(int id, String motif);

  /// Facture / reçu au format PDF.
  Future<Uint8List> pdf(int id);

  Future<Encaissements> encaissements({DateTime? du, DateTime? au});

  Future<List<Client>> clients({String? q});

  Future<Client> creerClient({required String nom, String? telephone});
}

String _jour(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class ApiVentesRepository implements VentesRepository {
  ApiVentesRepository(this._dio);

  final Dio _dio;

  Vente _vente(Response r) => Vente.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);

  @override
  Future<Vente> creer({
    required String uuid,
    required List<LignePanier> lignes,
    required List<PaiementSaisi> paiements,
    int remise = 0,
    int? clientId,
  }) =>
      appelApi(() async => _vente(await _dio.post('/ventes', data: {
            'uuid': uuid,
            'client_id': clientId,
            'remise': remise,
            'lignes': [
              for (final l in lignes)
                {'produit_id': l.produit.id, 'quantite': l.quantite, if (l.remise > 0) 'remise': l.remise},
            ],
            'paiements': [
              for (final p in paiements)
                {
                  'mode': p.mode.code,
                  'montant': p.montant,
                  if (p.reference != null && p.reference!.isNotEmpty) 'reference': p.reference,
                },
            ],
          })));

  @override
  Future<Resultats<Vente>> ventes({DateTime? du, DateTime? au, String? statut, int page = 1}) =>
      appelApi(() async {
        final r = await _dio.get('/ventes', queryParameters: {
          if (du != null) 'du': _jour(du),
          if (au != null) 'au': _jour(au),
          'statut': ?statut,
          'page': page,
          'per_page': 30,
        });
        final json = r.data as Map<String, dynamic>;
        final meta = json['meta'] as Map<String, dynamic>;
        return Resultats(
          [for (final v in json['data'] as List) Vente.fromJson(v as Map<String, dynamic>)],
          page: meta['current_page'] as int,
          derniere: meta['last_page'] as int,
        );
      });

  @override
  Future<Vente> vente(int id) => appelApi(() async => _vente(await _dio.get('/ventes/$id')));

  @override
  Future<Vente> annuler(int id, String motif) =>
      appelApi(() async => _vente(await _dio.post('/ventes/$id/annuler', data: {'motif': motif})));

  @override
  Future<Uint8List> pdf(int id) => appelApi(() async {
        final r = await _dio.get<List<int>>('/ventes/$id/pdf', options: Options(responseType: ResponseType.bytes));
        return Uint8List.fromList(r.data!);
      });

  @override
  Future<Encaissements> encaissements({DateTime? du, DateTime? au}) => appelApi(() async {
        final r = await _dio.get('/ventes/encaissements', queryParameters: {
          if (du != null) 'du': _jour(du),
          if (au != null) 'au': _jour(au),
        });
        return Encaissements.fromJson(r.data as Map<String, dynamic>);
      });

  @override
  Future<List<Client>> clients({String? q}) => appelApi(() async {
        final r = await _dio.get('/clients', queryParameters: {if (q != null && q.isNotEmpty) 'q': q});
        return [for (final c in (r.data as Map)['data'] as List) Client.fromJson(c as Map<String, dynamic>)];
      });

  @override
  Future<Client> creerClient({required String nom, String? telephone}) => appelApi(() async {
        final r = await _dio.post('/clients', data: {'nom': nom, 'telephone': telephone});
        return Client.fromJson((r.data as Map)['data'] as Map<String, dynamic>);
      });
}

final ventesRepositoryProvider =
    Provider<VentesRepository>((ref) => ApiVentesRepository(ref.watch(dioProvider)));

/// Ventes de la période choisie ; `null` = toutes.
enum PeriodeVentes { aujourdhui, toutes, annulees }

final periodeVentesProvider = StateProvider<PeriodeVentes>((ref) => PeriodeVentes.aujourdhui);

final ventesProvider = FutureProvider.autoDispose<Resultats<Vente>>((ref) {
  final periode = ref.watch(periodeVentesProvider);
  final aujourdhui = DateTime.now();
  return ref.watch(ventesRepositoryProvider).ventes(
        du: periode == PeriodeVentes.aujourdhui ? aujourdhui : null,
        au: periode == PeriodeVentes.aujourdhui ? aujourdhui : null,
        statut: periode == PeriodeVentes.annulees ? 'annulee' : null,
      );
});

final venteProvider = FutureProvider.autoDispose.family<Vente, int>(
  (ref, id) => ref.watch(ventesRepositoryProvider).vente(id),
);

final encaissementsJourProvider = FutureProvider.autoDispose<Encaissements>((ref) {
  final aujourdhui = DateTime.now();
  return ref.watch(ventesRepositoryProvider).encaissements(du: aujourdhui, au: aujourdhui);
});
