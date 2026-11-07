import 'package:afristock/core/format.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatFcfa', () {
    test('regroupe les milliers', () {
      expect(formatFcfa(0), '0 FCFA');
      expect(formatFcfa(950), '950 FCFA');
      expect(formatFcfa(13500), '13 500 FCFA');
      expect(formatFcfa(1250000), '1 250 000 FCFA');
    });

    test('montant négatif et arrondi', () {
      expect(formatFcfa(-2500), '-2 500 FCFA');
      expect(formatFcfa(99.6), '100 FCFA');
    });
  });

  group('formatQuantite', () {
    test('entiers sans décimales', () {
      expect(formatQuantite(3), '3');
      expect(formatQuantite(12.0), '12');
      expect(formatQuantite(1500), '1 500');
    });

    test('décimales avec virgule, sans zéros inutiles', () {
      expect(formatQuantite(12.5), '12,5');
      expect(formatQuantite(0.75), '0,75');
      expect(formatQuantite(1.125), '1,125');
      expect(formatQuantite(2.50), '2,5');
    });

    test('absorbe les erreurs d\'arrondi des flottants', () {
      expect(formatQuantite(0.1 + 0.2), '0,3');
      expect(formatQuantite(2.5 - 0.75), '1,75');
    });

    test('quantité négative (mouvement de sortie)', () {
      expect(formatQuantite(-3), '-3');
      expect(formatQuantite(-0.75), '-0,75');
    });
  });

  group('parseNombre', () {
    test('accepte virgule, point et espaces', () {
      expect(parseNombre('12,5'), 12.5);
      expect(parseNombre('12.5'), 12.5);
      expect(parseNombre(' 1 500 '), 1500);
      expect(parseNombre('0'), 0);
    });

    test('refuse le vide et le texte', () {
      expect(parseNombre(''), isNull);
      expect(parseNombre('   '), isNull);
      expect(parseNombre('abc'), isNull);
      expect(parseNombre('1,2,3'), isNull);
      expect(parseNombre('NaN'), isNull);
      expect(parseNombre('Infinity'), isNull);
    });
  });

  group('parseMontant', () {
    test('entiers uniquement', () {
      expect(parseMontant('13500'), 13500);
      expect(parseMontant('13 500'), 13500);
      expect(parseMontant('0'), 0);
    });

    test('refuse décimaux, négatifs, vide', () {
      expect(parseMontant('12,5'), isNull);
      expect(parseMontant('-5'), isNull);
      expect(parseMontant(''), isNull);
      expect(parseMontant('1e3'), isNull);
    });
  });

  test('formatDateHeure', () {
    expect(formatDateHeure(DateTime(2026, 11, 5, 9, 5)), '05/11/2026 09:05');
  });

  group('modèles', () {
    test('Produit.fromJson sans prix d\'achat (vendeur) et avec nombres entiers', () {
      final p = Produit.fromJson({
        'id': 1, 'nom': 'Riz', 'reference': null, 'unite': 'sac', 'prix_vente': 13500,
        'stock_actuel': 10, 'seuil_alerte': 5.5, 'etat': 'ok', 'actif': true,
        'categorie': {'id': 3, 'nom': 'Céréales'},
      });
      expect(p.prixAchat, isNull);
      expect(p.stockActuel, 10.0);
      expect(p.seuilAlerte, 5.5);
      expect(p.categorieNom, 'Céréales');
      expect(p.etat, EtatStock.ok);
    });

    test('Produit.fromJson sans catégorie', () {
      final p = Produit.fromJson({
        'id': 1, 'nom': 'Riz', 'unite': 'sac', 'prix_achat': 100, 'prix_vente': 200,
        'stock_actuel': 0, 'seuil_alerte': 0, 'etat': 'rupture', 'actif': true, 'categorie': null,
      });
      expect(p.categorieId, isNull);
      expect(p.etat, EtatStock.rupture);
    });

    test('Mouvement et type inconnu', () {
      final m = Mouvement.fromJson({
        'id': 1, 'type': 'sortie_vente', 'quantite': -2, 'stock_apres': 8,
        'date': '2026-11-06T09:30:00+00:00',
      });
      expect(m.type, TypeMouvement.sortieVente);
      expect(m.quantite, -2.0);
      expect(TypeMouvement.depuisApi('bizarre'), TypeMouvement.ajustement);
    });

    test('Alertes.fromJson lit les listes enveloppées dans data', () {
      final a = Alertes.fromJson({
        'ruptures_count': 1, 'bas_count': 0,
        'ruptures': {
          'data': [
            {
              'id': 1, 'nom': 'X', 'unite': 'u', 'prix_vente': 1, 'stock_actuel': 0,
              'seuil_alerte': 2, 'etat': 'rupture', 'actif': true,
            }
          ]
        },
        'bas': {'data': []},
      });
      expect(a.total, 1);
      expect(a.produitsEnRupture.single.nom, 'X');
    });
  });
}
