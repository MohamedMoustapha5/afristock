import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import 'auth_repository.dart';
import 'session.dart';

/// État d'authentification : `null` = déconnecté, [Session] = connecté.
/// Au démarrage, le jeton stocké est revalidé auprès de l'API.
class AuthController extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() async {
    // Session refusée en cours d'utilisation : retour à la connexion.
    ref.listen(sessionRefuseeProvider, (_, _) async {
      if (state.valueOrNull == null) return;
      await ref.read(tokenStorageProvider).clear();
      state = const AsyncData(null);
    });

    final storage = ref.read(tokenStorageProvider);
    if (await storage.read() == null) return null;

    try {
      return await ref.read(authRepositoryProvider).me();
    } on ApiException catch (e) {
      if (e.sessionInvalide) {
        await storage.clear();
        return null;
      }
      rethrow; // serveur injoignable : l'écran d'erreur propose de réessayer
    }
  }

  /// Lève une [ApiException] affichable en cas d'échec.
  Future<void> login(String identifiant, String password) async {
    final r = await ref
        .read(authRepositoryProvider)
        .login(identifiant: identifiant.trim(), password: password);
    await _ouvrir(r);
  }

  Future<void> register({
    required String entrepriseNom,
    required String nom,
    required String identifiant,
    required String password,
    String? typeActivite,
  }) async {
    final r = await ref.read(authRepositoryProvider).register(
          entrepriseNom: entrepriseNom.trim(),
          nom: nom.trim(),
          identifiant: identifiant.trim(),
          password: password,
          typeActivite: typeActivite,
        );
    await _ouvrir(r);
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } on ApiException {
      // Hors ligne ou jeton déjà invalide : on se déconnecte localement quand même.
    }
    await ref.read(tokenStorageProvider).clear();
    state = const AsyncData(null);
  }

  /// Relit le profil sans repasser par l'écran de chargement (ex. après un changement du nom de l'entreprise).
  Future<void> actualiserSession() async {
    try {
      state = AsyncData(await ref.read(authRepositoryProvider).me());
    } on ApiException {
      // On garde la session affichée ; une vraie révocation sera captée à la prochaine requête.
    }
  }

  Future<void> recharger() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  Future<void> _ouvrir(AuthResult r) async {
    await ref.read(tokenStorageProvider).write(r.token);
    state = AsyncData(r.session);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, Session?>(AuthController.new);
