import 'dart:convert';
import 'dart:io';

import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/format.dart';
import 'package:afristock/core/langue.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Adaptateur réseau factice : mémorise les en-têtes de la dernière requête.
class _Capture implements HttpClientAdapter {
  Map<String, dynamic>? entetes;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    entetes = Map.of(options.headers);
    return ResponseBody.fromString('{}', 200, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  tearDown(() => Langue.courante = const Locale('fr'));

  group('Choix de la langue', () {
    testWidgets("l'application démarre dans la langue donnée (anglais)", (tester) async {
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), langue: const Locale('en'));
      expect(find.textContaining('Hello Utilisateur'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('New sale'), findsOneWidget);
      for (final nav in ['Home', 'Sales', 'Customers', 'Products', 'Settings']) {
        expect(find.text(nav), findsWidgets, reason: nav);
      }
      expect(find.text('Accueil'), findsNothing);
    });

    testWidgets('le sélecteur bascule tout de suite, et le choix est mémorisé', (tester) async {
      final prefs = PreferencesLangueMemoire();
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), preferencesLangue: prefs);
      expect(find.text('Nouvelle vente'), findsOneWidget);

      await tester.tap(find.byKey(const Key('selecteur-langue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('langue-en')));
      await tester.pumpAndSettle();

      expect(find.text('New sale'), findsOneWidget);
      expect(find.text('Nouvelle vente'), findsNothing);
      expect(prefs.valeur, 'en');
      expect(Langue.anglais, isTrue);

      await tester.tap(find.byKey(const Key('selecteur-langue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('langue-fr')));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle vente'), findsOneWidget);
      expect(prefs.valeur, 'fr');
    });

    testWidgets("l'écran de connexion propose le sélecteur et se traduit", (tester) async {
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), connecte: false);
      expect(find.text('Connexion'), findsOneWidget);

      await tester.tap(find.byKey(const Key('selecteur-langue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('langue-en')));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('Forgot your password?'), findsOneWidget);
      expect(find.text('Email or phone'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bouton-connexion')));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email or phone'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
    });

    testWidgets("l'anglais change aussi les écrans de données (produits, ventes)", (tester) async {
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), langue: const Locale('en'));
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Products')));
      await tester.pumpAndSettle();
      expect(find.text('Search for a product'), findsOneWidget);
      expect(find.text('To watch'), findsOneWidget);

      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Sales')));
      await tester.pumpAndSettle();
      expect(find.text('Sell'), findsOneWidget);
    });
  });

  group('Formats', () {
    test('français : espace insécable et virgule décimale', () {
      Langue.courante = const Locale('fr');
      expect(formatFcfa(13500), '13\u00A0500\u00A0FCFA');
      expect(formatQuantite(12.5), '12,5');
    });

    test('anglais : virgule des milliers et point décimal', () {
      Langue.courante = const Locale('en');
      expect(formatFcfa(1234567), '1,234,567 FCFA');
      expect(formatQuantite(12.5), '12.5');
      expect(formatQuantite(1500), '1,500');
    });

    test("la saisie accepte virgule ou point quelle que soit la langue", () {
      expect(parseNombre('12,5'), 12.5);
      expect(parseNombre('12.5'), 12.5);
    });
  });

  group('Réseau', () {
    test("chaque requête porte l'en-tête Accept-Language de la langue courante", () async {
      final conteneur = ProviderContainer(overrides: [tokenStorageProvider.overrideWithValue(MemoryTokenStorage())]);
      addTearDown(conteneur.dispose);
      final capture = _Capture();
      conteneur.read(dioProvider).httpClientAdapter = capture;

      Langue.courante = const Locale('en');
      await conteneur.read(dioProvider).get('/ping');
      expect(capture.entetes!['Accept-Language'], 'en');

      Langue.courante = const Locale('fr');
      await conteneur.read(dioProvider).get('/ping');
      expect(capture.entetes!['Accept-Language'], 'fr');
    });

    test("l'erreur « serveur injoignable » est dans la langue courante", () {
      Langue.courante = const Locale('en');
      final erreur = ApiException.fromDio(DioException(requestOptions: RequestOptions(path: '/x')));
      expect(erreur.message, contains('Unable to reach the server'));
      Langue.courante = const Locale('fr');
      expect(ApiException.fromDio(DioException(requestOptions: RequestOptions(path: '/x'))).message, contains('Impossible de joindre'));
    });
  });

  group('Fichiers de traduction', () {
    late Map<String, dynamic> fr;
    late Map<String, dynamic> en;

    setUpAll(() {
      fr = jsonDecode(File('lib/l10n/app_fr.arb').readAsStringSync()) as Map<String, dynamic>;
      en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    });

    Iterable<String> cles(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@'));

    test('les deux langues ont exactement les mêmes clés', () {
      expect(cles(en).toSet(), cles(fr).toSet());
      expect(cles(fr).length, greaterThan(300));
    });

    test('aucun texte vide', () {
      for (final k in cles(fr)) {
        expect((fr[k] as String).trim(), isNotEmpty, reason: 'fr $k');
        expect((en[k] as String).trim(), isNotEmpty, reason: 'en $k');
      }
    });

    test("les paramètres {…} sont les mêmes dans les deux langues", () {
      final re = RegExp(r'\{(\w+)(?:,|\})');
      Set<String> params(String t) => re.allMatches(t.replaceAll(RegExp(r'(=\d+|other|one|zero|two|few|many)\{'), '(')).map((m) => m.group(1)!).toSet();
      for (final k in cles(fr)) {
        expect(params(en[k] as String), params(fr[k] as String), reason: k);
      }
    });

    test("l'anglais est vraiment traduit (peu de textes identiques au français)", () {
      final identiques = cles(fr).where((k) => fr[k] == en[k]).toList();
      // Marque, noms propres et mots communs aux deux langues : Stock, Date, Total, Client... en nombre limité.
      expect(identiques.length, lessThan(25), reason: identiques.join(', '));
    });
  });
}
