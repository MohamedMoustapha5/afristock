import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'api_client.dart';
import 'theme.dart';

/// Choix d'une image par l'utilisateur (galerie ; appareil photo sur téléphone). Remplaçable dans les tests.
/// Renvoie `null` si l'utilisateur annule.
final selecteurImageProvider = Provider<Future<Uint8List?> Function({bool camera})>((ref) => ({bool camera = false}) async {
      final fichier = await ImagePicker().pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      return fichier?.readAsBytes();
    });

/// Les images sont servies par l'API **avec authentification** (chaque entreprise ne voit que les siennes) :
/// on les télécharge avec le jeton, puis on les garde en mémoire. L'adresse contient un numéro de version,
/// donc une photo modifiée n'est jamais confondue avec l'ancienne.
final octetsImageProvider = FutureProvider.family<Uint8List?, String>((ref, adresse) async {
  final dio = ref.watch(dioProvider);
  // L'API renvoie des adresses « /api/v1/... » alors que le client a déjà « /api/v1 » dans son adresse de base.
  final chemin = adresse.startsWith('/api/v1') ? adresse.substring('/api/v1'.length) : adresse;
  try {
    final r = await dio.get<List<int>>(chemin, options: Options(responseType: ResponseType.bytes));
    return Uint8List.fromList(r.data ?? const []);
  } on DioException {
    return null; // image indisponible (hors ligne, supprimée) : on affiche le repli
  }
});

/// Image de l'API (photo de produit, logo) avec un repli (icône ou initiale) tant qu'elle charge ou si elle manque.
class ImageApi extends ConsumerWidget {
  const ImageApi({super.key, required this.adresse, required this.taille, required this.repli, this.rayon = Rayon.moyen, this.ajuste = BoxFit.cover});

  final String? adresse;
  final double taille;
  final Widget repli;
  final double rayon;
  final BoxFit ajuste;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = adresse;
    if (url == null) return repli;

    final octets = ref.watch(octetsImageProvider(url)).valueOrNull;
    if (octets == null || octets.isEmpty) return repli;

    return ClipRRect(
      borderRadius: BorderRadius.circular(rayon),
      child: Image.memory(octets, width: taille, height: taille, fit: ajuste, gaplessPlayback: true, errorBuilder: (_, _, _) => repli),
    );
  }
}
