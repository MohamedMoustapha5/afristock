import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stockage local clé/valeur (textes JSON) : catalogue en cache et file d'attente du mode hors-ligne.
/// Sur téléphone et sur navigateur, il persiste après la fermeture de l'application.
/// L'interface est volontairement petite pour pouvoir passer à une base SQLite (Drift) sans toucher au reste.
abstract class StockageLocal {
  Future<String?> lire(String cle);

  Future<void> ecrire(String cle, String valeur);

  Future<void> supprimer(String cle);
}

class StockageLocalPrefs implements StockageLocal {
  @override
  Future<String?> lire(String cle) async => (await SharedPreferences.getInstance()).getString(cle);

  @override
  Future<void> ecrire(String cle, String valeur) async => (await SharedPreferences.getInstance()).setString(cle, valeur);

  @override
  Future<void> supprimer(String cle) async => (await SharedPreferences.getInstance()).remove(cle);
}

/// Version en mémoire, pour les tests.
class StockageLocalMemoire implements StockageLocal {
  final Map<String, String> donnees = {};

  @override
  Future<String?> lire(String cle) async => donnees[cle];

  @override
  Future<void> ecrire(String cle, String valeur) async => donnees[cle] = valeur;

  @override
  Future<void> supprimer(String cle) async => donnees.remove(cle);
}

final stockageLocalProvider = Provider<StockageLocal>((ref) => StockageLocalPrefs());
