<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Photos de produits et logos (STK-01, PAR-01, VEN-04). Les fichiers sont gardés sur un disque PRIVÉ, dans un dossier
 * par entreprise, sous un nom aléatoire ; on ne les lit que par l'API (contrôle d'accès). Chaque image est
 * **ré-encodée** : taille réduite, métadonnées (GPS, appareil) et contenu caché supprimés.
 */
class ImageService
{
    public const DISQUE = 'local';

    /**
     * @param  'photo'|'logo'  $type
     * @return string chemin relatif enregistré en base
     */
    public function enregistrer(UploadedFile $fichier, int $entrepriseId, string $type): string
    {
        $contenu = @file_get_contents($fichier->getRealPath());
        $image = $contenu === false ? false : @imagecreatefromstring($contenu);
        if ($image === false) {
            throw ValidationException::withMessages(['image' => __("Ce fichier n'est pas une image valide.")]);
        }

        $maxi = $type === 'logo' ? 500 : 900;
        $largeur = imagesx($image);
        $hauteur = imagesy($image);
        if (max($largeur, $hauteur) > $maxi) {
            $ratio = $maxi / max($largeur, $hauteur);
            $reduite = imagescale($image, max(1, (int) round($largeur * $ratio)), max(1, (int) round($hauteur * $ratio)));
            imagedestroy($image);
            $image = $reduite;
        }

        ob_start();
        if ($type === 'logo') {
            imagesavealpha($image, true);   // un logo garde sa transparence
            imagepng($image, null, 6);
            $extension = 'png';
        } else {
            // Fond blanc sous les images transparentes, puis JPEG léger.
            $fond = imagecreatetruecolor(imagesx($image), imagesy($image));
            imagefill($fond, 0, 0, imagecolorallocate($fond, 255, 255, 255));
            imagecopy($fond, $image, 0, 0, 0, 0, imagesx($image), imagesy($image));
            imagedestroy($image);
            $image = $fond;
            imagejpeg($image, null, 82);
            $extension = 'jpg';
        }
        $octets = ob_get_clean();
        imagedestroy($image);

        $chemin = "entreprises/$entrepriseId/".($type === 'logo' ? 'logo' : 'produits').'/'.Str::uuid().'.'.$extension;
        Storage::disk(self::DISQUE)->put($chemin, $octets);

        return $chemin;
    }

    public function supprimer(?string $chemin): void
    {
        if ($chemin) {
            Storage::disk(self::DISQUE)->delete($chemin);
        }
    }

    /** Contenu et type MIME d'un fichier enregistré, ou `null`. */
    public function lire(?string $chemin): ?array
    {
        if (! $chemin || ! Storage::disk(self::DISQUE)->exists($chemin)) {
            return null;
        }

        return [Storage::disk(self::DISQUE)->get($chemin), str_ends_with($chemin, '.png') ? 'image/png' : 'image/jpeg'];
    }

    /** Fichier prêt à être inséré dans un PDF (les PDF n'ont pas le droit de charger d'adresses externes). */
    public function uriDonnees(?string $chemin): ?string
    {
        $fichier = $this->lire($chemin);

        return $fichier ? 'data:'.$fichier[1].';base64,'.base64_encode($fichier[0]) : null;
    }
}
