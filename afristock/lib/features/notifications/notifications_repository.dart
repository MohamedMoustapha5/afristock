import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'notifications_models.dart';

abstract class NotificationsRepository {
  Future<PageNotifications> liste();

  Future<int> compteur();

  /// Marque une notification comme lue ; renvoie le nouveau nombre de non lues.
  Future<int> marquerLue(int id);

  Future<void> toutesLues();
}

class ApiNotificationsRepository implements NotificationsRepository {
  ApiNotificationsRepository(this._dio);

  final Dio _dio;

  @override
  Future<PageNotifications> liste() => appelApi(() async {
        final r = await _dio.get('/notifications', queryParameters: {'per_page': 50});
        final json = r.data as Map<String, dynamic>;
        return PageNotifications(
          [for (final n in json['data'] as List) NotificationItem.fromJson(n as Map<String, dynamic>)],
          nonLues: json['non_lues'] as int,
        );
      });

  @override
  Future<int> compteur() => appelApi(() async => ((await _dio.get('/notifications/compteur')).data as Map<String, dynamic>)['non_lues'] as int);

  @override
  Future<int> marquerLue(int id) =>
      appelApi(() async => ((await _dio.post('/notifications/$id/lue')).data as Map<String, dynamic>)['non_lues'] as int);

  @override
  Future<void> toutesLues() => appelApi(() => _dio.post('/notifications/lues'));
}

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) => ApiNotificationsRepository(ref.watch(dioProvider)));

/// Fréquence d'actualisation du badge ; `null` désactive l'actualisation automatique (tests).
final intervalleNotificationsProvider = Provider<Duration?>((ref) => const Duration(seconds: 60));

final compteurNotificationsProvider = FutureProvider.autoDispose<int>((ref) {
  final intervalle = ref.watch(intervalleNotificationsProvider);
  if (intervalle != null) {
    final minuteur = Timer(intervalle, ref.invalidateSelf);
    ref.onDispose(minuteur.cancel);
  }
  return ref.watch(notificationsRepositoryProvider).compteur();
});

final listeNotificationsProvider = FutureProvider.autoDispose<PageNotifications>(
  (ref) => ref.watch(notificationsRepositoryProvider).liste(),
);

void actualiserNotifications(WidgetRef ref) {
  ref.invalidate(compteurNotificationsProvider);
  ref.invalidate(listeNotificationsProvider);
}
