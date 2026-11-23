import 'langue.dart';

/// Regroupe les milliers par une espace insécable : 13500 → « 13 500 ».
String _groupe(int n) {
  final chiffres = n.abs().toString();
  final sb = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < chiffres.length; i++) {
    if (i > 0 && (chiffres.length - i) % 3 == 0) sb.write(Langue.anglais ? ',' : ' ');
    sb.write(chiffres[i]);
  }
  return sb.toString();
}

/// Montant en francs CFA (entier) : « 13 500 FCFA ».
String formatFcfa(num montant) => '${_groupe(montant.round())} FCFA';

/// Nombre entier groupé par milliers, sans unité : 125000 → « 125 000 ».
String formatNombre(num n) => _groupe(n.round());

/// Quantité sans zéros inutiles, virgule décimale : 12.5 → « 12,5 », 3.0 → « 3 », 0.75 → « 0,75 ».
String formatQuantite(double q) {
  final arrondi = double.parse(q.toStringAsFixed(3));
  if (arrondi == arrondi.roundToDouble()) return _groupe(arrondi.round());
  final partie = arrondi.abs().toStringAsFixed(3).split('.');
  final decimales = partie[1].replaceFirst(RegExp(r'0+$'), '');
  final signe = arrondi < 0 ? '-' : '';
  return '$signe${_groupe(int.parse(partie[0]))}${Langue.anglais ? '.' : ','}$decimales';
}

/// Lit un nombre saisi par l'utilisateur (virgule ou point, espaces tolérés). `null` si invalide.
double? parseNombre(String texte) {
  final propre = texte.trim().replaceAll(RegExp(r'[\s ]'), '').replaceAll(',', '.');
  if (propre.isEmpty) return null;
  final v = double.tryParse(propre);
  return (v == null || v.isNaN || v.isInfinite) ? null : v;
}

/// Lit un montant entier en FCFA (chiffres uniquement, espaces tolérés). `null` si invalide.
int? parseMontant(String texte) {
  final propre = texte.trim().replaceAll(RegExp(r'[\s ]'), '');
  if (propre.isEmpty || !RegExp(r'^\d+$').hasMatch(propre)) return null;
  return int.tryParse(propre);
}

/// « 05/11/2026 »
String formatDate(DateTime d) {
  String deux(int n) => n.toString().padLeft(2, '0');
  return '${deux(d.day)}/${deux(d.month)}/${d.year}';
}

/// « 05/11/2026 14:30 »
String formatDateHeure(DateTime d) {
  String deux(int n) => n.toString().padLeft(2, '0');
  final l = d.toLocal();
  return '${deux(l.day)}/${deux(l.month)}/${l.year} ${deux(l.hour)}:${deux(l.minute)}';
}
