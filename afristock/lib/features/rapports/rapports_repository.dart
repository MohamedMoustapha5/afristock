import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api_client.dart';
import 'rapports_models.dart';

abstract class RapportsRepository {
  Future<RapportVentes> ventes(PeriodeRapport p);

  Future<RapportStock> stock();

  Future<RapportDettes> dettes(PeriodeRapport p);

  Future<RapportMarges> marges(PeriodeRapport p);

  Future<RapportCloture> cloture(PeriodeRapport p);

  /// Fichier du rapport (RAP-04) : octets du PDF ou du classeur Excel.
  Future<Uint8List> exporter(TypeRapport type, FormatExport format, PeriodeRapport p);
}

String _jour(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class ApiRapportsRepository implements RapportsRepository {
  ApiRapportsRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _periode(PeriodeRapport p) => {'du': _jour(p.du), 'au': _jour(p.au)};

  @override
  Future<RapportVentes> ventes(PeriodeRapport p) => appelApi(() async {
        final r = await _dio.get('/rapports/ventes', queryParameters: _periode(p));
        return RapportVentes.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<RapportStock> stock() => appelApi(() async {
        final r = await _dio.get('/rapports/stock');
        return RapportStock.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<RapportDettes> dettes(PeriodeRapport p) => appelApi(() async {
        final r = await _dio.get('/rapports/dettes', queryParameters: _periode(p));
        return RapportDettes.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<RapportMarges> marges(PeriodeRapport p) => appelApi(() async {
        final r = await _dio.get('/rapports/marges', queryParameters: _periode(p));
        return RapportMarges.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<RapportCloture> cloture(PeriodeRapport p) => appelApi(() async {
        final r = await _dio.get('/rapports/cloture', queryParameters: _periode(p));
        return RapportCloture.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      });

  @override
  Future<Uint8List> exporter(TypeRapport type, FormatExport format, PeriodeRapport p) => appelApi(() async {
        final r = await _dio.get<List<int>>(
          '/rapports/${type.code}',
          queryParameters: {..._periode(p), 'format': format.code},
          options: Options(responseType: ResponseType.bytes),
        );
        return Uint8List.fromList(r.data!);
      });
}

final rapportsRepositoryProvider =
    Provider<RapportsRepository>((ref) => ApiRapportsRepository(ref.watch(dioProvider)));

/// Remet un fichier à l'utilisateur : feuille de partage sur téléphone, téléchargement sur navigateur.
/// Remplaçable dans les tests, où aucune plateforme n'est disponible.
final partageFichierProvider = Provider<Future<void> Function(Uint8List octets, String nom, String mime)>(
  (ref) => (octets, nom, mime) => SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(octets, mimeType: mime, name: nom)],
        fileNameOverrides: [nom],
      )),
);

final periodeRapportProvider = StateProvider<PeriodeRapport>((ref) => PeriodeRapport.ceMois());

final rapportVentesProvider = FutureProvider.autoDispose<RapportVentes>(
  (ref) => ref.watch(rapportsRepositoryProvider).ventes(ref.watch(periodeRapportProvider)),
);

final rapportStockProvider = FutureProvider.autoDispose<RapportStock>(
  (ref) => ref.watch(rapportsRepositoryProvider).stock(),
);

final rapportDettesProvider = FutureProvider.autoDispose<RapportDettes>(
  (ref) => ref.watch(rapportsRepositoryProvider).dettes(ref.watch(periodeRapportProvider)),
);

final rapportMargesProvider = FutureProvider.autoDispose<RapportMarges>(
  (ref) => ref.watch(rapportsRepositoryProvider).marges(ref.watch(periodeRapportProvider)),
);

final rapportClotureProvider = FutureProvider.autoDispose<RapportCloture>(
  (ref) => ref.watch(rapportsRepositoryProvider).cloture(ref.watch(periodeRapportProvider)),
);
