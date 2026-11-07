import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'dashboard_models.dart';

abstract class DashboardRepository {
  Future<TableauDeBord> tableauDeBord({int jours = 7});
}

class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository(this._dio);

  final Dio _dio;

  @override
  Future<TableauDeBord> tableauDeBord({int jours = 7}) => appelApi(() async {
        final r = await _dio.get('/dashboard', queryParameters: {'jours': jours});
        return TableauDeBord.fromJson(r.data as Map<String, dynamic>);
      });
}

final dashboardRepositoryProvider =
    Provider<DashboardRepository>((ref) => ApiDashboardRepository(ref.watch(dioProvider)));

/// Période affichée par la courbe : 7 ou 30 jours.
final periodeDashboardProvider = StateProvider<int>((ref) => 7);

final dashboardProvider = FutureProvider.autoDispose<TableauDeBord>(
  (ref) => ref.watch(dashboardRepositoryProvider).tableauDeBord(jours: ref.watch(periodeDashboardProvider)),
);
