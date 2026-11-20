import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'journal_models.dart';

abstract class JournalRepository {
  Future<PageJournal> page(int numero);
}

class ApiJournalRepository implements JournalRepository {
  ApiJournalRepository(this._dio);

  final Dio _dio;

  @override
  Future<PageJournal> page(int numero) => appelApi(() async {
        final r = await _dio.get('/journal', queryParameters: {'per_page': 30, 'page': numero});
        final json = r.data as Map<String, dynamic>;
        final meta = json['meta'] as Map<String, dynamic>;
        return PageJournal(
          [for (final e in json['data'] as List) EntreeJournal.fromJson(e as Map<String, dynamic>)],
          page: meta['current_page'] as int,
          derniere: meta['last_page'] as int,
        );
      });
}

final journalRepositoryProvider =
    Provider<JournalRepository>((ref) => ApiJournalRepository(ref.watch(dioProvider)));
