import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

/// Langues de l'application : français (par défaut) et anglais.
const languesSupportees = [Locale('fr'), Locale('en')];

/// Langue courante pour le code qui n'a pas de [BuildContext] (messages d'erreur réseau, formats de nombres,
/// en-tête `Accept-Language`). Tenue à jour par [AfriStockApp] à chaque changement de langue.
class Langue {
  static Locale courante = const Locale('fr');

  static bool get anglais => courante.languageCode == 'en';

  /// Textes de la langue courante, hors widgets.
  static AppLocalizations get textes => lookupAppLocalizations(courante);

  /// Langue du téléphone si elle est gérée, sinon le français.
  static Locale depuisSysteme(Locale? systeme) =>
      languesSupportees.firstWhere((l) => l.languageCode == systeme?.languageCode, orElse: () => const Locale('fr'));
}

extension TextesContexte on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
}

/// Libellé d'une unité de vente. Les unités sont enregistrées en français (« pièce », « sac »…) ; on les affiche dans la langue courante.
String libelleUnite(BuildContext context, String unite) {
  final t = context.t;
  return switch (unite) {
    'pièce' => t.unitePiece,
    'litre' => t.uniteLitre,
    'sac' => t.uniteSac,
    'carton' => t.uniteCarton,
    'paquet' => t.unitePaquet,
    'bouteille' => t.uniteBouteille,
    'mètre' => t.uniteMetre,
    _ => unite,
  };
}

/// Nom d'un rôle dans la langue courante (le serveur enregistre les noms en français).
String libelleRole(BuildContext context, String code, String repli) {
  final t = context.t;
  return switch (code) {
    'proprietaire' => t.roleProprietaire,
    'vendeur' => t.roleVendeur,
    'magasinier' => t.roleMagasinier,
    'comptable' => t.roleComptable,
    _ => repli,
  };
}

/// Mémorise le choix de langue de l'utilisateur.
abstract class PreferencesLangue {
  Future<String?> lire();
  Future<void> ecrire(String code);
}

class PreferencesLangueLocales implements PreferencesLangue {
  static const _cle = 'langue';

  @override
  Future<String?> lire() async => (await SharedPreferences.getInstance()).getString(_cle);

  @override
  Future<void> ecrire(String code) async => (await SharedPreferences.getInstance()).setString(_cle, code);
}

/// Version en mémoire, pour les tests.
class PreferencesLangueMemoire implements PreferencesLangue {
  PreferencesLangueMemoire([this.valeur]);

  String? valeur;

  @override
  Future<String?> lire() async => valeur;

  @override
  Future<void> ecrire(String code) async => valeur = code;
}

final preferencesLangueProvider = Provider<PreferencesLangue>((ref) => PreferencesLangueLocales());

/// Langue choisie au démarrage (lue avant `runApp`) ; remplacée dans les tests.
final langueInitialeProvider = Provider<Locale>((ref) => const Locale('fr'));

class LangueNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final initiale = ref.watch(langueInitialeProvider);
    Langue.courante = initiale;
    return initiale;
  }

  Future<void> choisir(Locale locale) async {
    Langue.courante = locale;
    state = locale;
    await ref.read(preferencesLangueProvider).ecrire(locale.languageCode);
  }
}

final langueProvider = NotifierProvider<LangueNotifier, Locale>(LangueNotifier.new);

/// Choix mémorisé, sinon langue du téléphone, sinon français.
Future<Locale> chargerLangueInitiale(PreferencesLangue prefs, Locale? systeme) async {
  final code = await prefs.lire();
  final memorisee = languesSupportees.where((l) => l.languageCode == code);
  return memorisee.isNotEmpty ? memorisee.first : Langue.depuisSysteme(systeme);
}
