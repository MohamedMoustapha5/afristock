import 'package:flutter/foundation.dart';

/// URL de l'API. Surchargeable : `flutter run --dart-define=API_URL=http://192.168.1.10:8080/api/v1`
/// (nécessaire sur un vrai téléphone : utiliser l'IP du PC sur le Wi-Fi).
String get apiBaseUrl {
  const defini = String.fromEnvironment('API_URL');
  if (defini.isNotEmpty) return defini;
  // L'émulateur Android voit le PC via 10.0.2.2 ; les autres plateformes via localhost.
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return android
      ? 'http://10.0.2.2:8080/api/v1'
      : 'http://127.0.0.1:8080/api/v1';
}
