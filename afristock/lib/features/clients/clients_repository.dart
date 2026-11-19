import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../hors_ligne/catalogue_local.dart';
import '../hors_ligne/repositories_hors_ligne.dart';
import '../stock/models.dart';
import '../ventes/ventes_models.dart';
import 'clients_models.dart';

abstract class ClientsRepository {
  Future<Resultats<Client>> clients({String? q, bool debiteurs = false, int page = 1});

  Future<Client> creer({required String nom, String? telephone, String? adresse});

  Future<Client> modifier(int id, {required String nom, String? telephone, String? adresse});

  Future<FicheClient> fiche(int id);

  /// Tous les achats du client (CLI-02), quel que soit le vendeur.
  Future<Resultats<Vente>> ventes(int clientId, {int page = 1});

  /// Le client verse [montant] : réparti sur ses dettes, de la plus ancienne à la plus récente (CLI-04).
  /// [uuid] identifie l'opération : la renvoyer après une coupure réseau ne l'applique pas deux fois.
  Future<ResultatRemboursement> rembourser({
    required int clientId,
    required String uuid,
    required int montant,
    required ModePaiement mode,
    String? reference,
  });

  Future<ResumeDettes> resume();
}

class ApiClientsRepository implements ClientsRepository {
  ApiClientsRepository(this._dio);

  final Dio _dio;

  Client _client(Response r) => Client.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);

  @override
  Future<Resultats<Client>> clients({String? q, bool debiteurs = false, int page = 1}) => appelApi(() async {
        final r = await _dio.get('/clients', queryParameters: {
          if (q != null && q.isNotEmpty) 'q': q,
          if (debiteurs) 'debiteurs': 1,
          'page': page,
          'per_page': 50,
        });
        final json = r.data as Map<String, dynamic>;
        final meta = json['meta'] as Map<String, dynamic>;
        return Resultats(
          [for (final c in json['data'] as List) Client.fromJson(c as Map<String, dynamic>)],
          page: meta['current_page'] as int,
          derniere: meta['last_page'] as int,
        );
      });

  /// Tous les clients (50 par page) : copie gardée sur l'appareil pour vendre à crédit sans connexion.
  Future<List<Client>> tousLesClients() => appelApi(() async {
        final tous = <Client>[];
        var page = 1;
        while (true) {
          final p = await clients(page: page);
          tous.addAll(p.items);
          if (!p.aSuite) return tous;
          page++;
        }
      });

  @override
  Future<Client> creer({required String nom, String? telephone, String? adresse}) =>
      appelApi(() async => _client(await _dio.post('/clients', data: {'nom': nom, 'telephone': telephone, 'adresse': adresse})));

  @override
  Future<Client> modifier(int id, {required String nom, String? telephone, String? adresse}) =>
      appelApi(() async => _client(await _dio.put('/clients/$id', data: {'nom': nom, 'telephone': telephone, 'adresse': adresse})));

  @override
  Future<FicheClient> fiche(int id) => appelApi(() async {
        final r = await _dio.get('/clients/$id');
        return FicheClient.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<Resultats<Vente>> ventes(int clientId, {int page = 1}) => appelApi(() async {
        final r = await _dio.get('/clients/$clientId/ventes', queryParameters: {'page': page, 'per_page': 30});
        final json = r.data as Map<String, dynamic>;
        final meta = json['meta'] as Map<String, dynamic>;
        return Resultats(
          [for (final v in json['data'] as List) Vente.fromJson(v as Map<String, dynamic>)],
          page: meta['current_page'] as int,
          derniere: meta['last_page'] as int,
        );
      });

  @override
  Future<ResultatRemboursement> rembourser({
    required int clientId,
    required String uuid,
    required int montant,
    required ModePaiement mode,
    String? reference,
  }) =>
      appelApi(() async {
        final r = await _dio.post('/clients/$clientId/remboursements', data: {
          'uuid': uuid,
          'montant': montant,
          'mode': mode.code,
          if (reference != null && reference.isNotEmpty) 'reference': reference,
        });
        return ResultatRemboursement.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<ResumeDettes> resume() =>
      appelApi(() async => ResumeDettes.fromJson((await _dio.get('/dettes/resume')).data as Map<String, dynamic>));
}

/// Accès direct au serveur, sans copie locale : utilisé par la synchronisation.
final clientsApiProvider = Provider<ApiClientsRepository>((ref) => ApiClientsRepository(ref.watch(dioProvider)));

final clientsRepositoryProvider = Provider<ClientsRepository>(
  (ref) => ClientsRepositoryHorsLigne(ref.watch(clientsApiProvider), ref.watch(catalogueLocalProvider)),
);

/// Texte saisi dans la recherche de la liste des clients.
final rechercheClientsProvider = StateProvider<String>((ref) => '');

/// `true` : seulement les clients qui doivent de l'argent.
final debiteursSeulsProvider = StateProvider<bool>((ref) => false);

/// `true` : parmi les débiteurs, seulement ceux dont une échéance est dépassée.
final enRetardSeulsProvider = StateProvider<bool>((ref) => false);

final listeClientsProvider = FutureProvider.autoDispose<Resultats<Client>>((ref) {
  final q = ref.watch(rechercheClientsProvider);
  final debiteurs = ref.watch(debiteursSeulsProvider);
  return ref.watch(clientsRepositoryProvider).clients(q: q, debiteurs: debiteurs);
});

final ficheClientProvider = FutureProvider.autoDispose.family<FicheClient, int>(
  (ref, id) => ref.watch(clientsRepositoryProvider).fiche(id),
);

final achatsClientProvider = FutureProvider.autoDispose.family<Resultats<Vente>, int>(
  (ref, id) => ref.watch(clientsRepositoryProvider).ventes(id),
);

final resumeDettesProvider = FutureProvider.autoDispose<ResumeDettes>(
  (ref) => ref.watch(clientsRepositoryProvider).resume(),
);

/// À appeler après tout changement d'un client ou de ses dettes.
void actualiserClients(WidgetRef ref, {int? clientId}) {
  ref.invalidate(listeClientsProvider);
  ref.invalidate(resumeDettesProvider);
  if (clientId != null) {
    ref.invalidate(ficheClientProvider(clientId));
    ref.invalidate(achatsClientProvider(clientId));
  }
}
