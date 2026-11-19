<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JournalActivite;
use App\Models\Produit;
use App\Services\ImageService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/** Photo d'un produit (STK-01) et logo de l'entreprise (PAR-01, VEN-04). */
class ImageController extends Controller
{
    public function __construct(private readonly ImageService $images) {}

    // ─── Produits

    public function photoProduit(int $id): Response
    {
        $produit = Produit::findOrFail($id);   // l'entreprise de l'utilisateur seulement (404 sinon)

        return $this->envoyer($this->images->lire($produit->photo));
    }

    public function enregistrerPhoto(Request $request, int $id): JsonResponse
    {
        $request->validate(['image' => $this->regles()]);
        $produit = Produit::findOrFail($id);

        $ancienne = $produit->photo;
        $produit->update(['photo' => $this->images->enregistrer($request->file('image'), $request->user()->entreprise_id, 'photo')]);
        $this->images->supprimer($ancienne);

        JournalActivite::enregistrer($request->user(), 'produit_photo', 'produit', ['produit_id' => $produit->id]);

        return response()->json(['photo_url' => $this->urlProduit($produit)]);
    }

    public function supprimerPhoto(Request $request, int $id): JsonResponse
    {
        $produit = Produit::findOrFail($id);
        $this->images->supprimer($produit->photo);
        $produit->update(['photo' => null]);

        return response()->json(['photo_url' => null]);
    }

    // ─── Logo de l'entreprise

    public function logo(Request $request): Response
    {
        return $this->envoyer($this->images->lire($request->user()->entreprise->logo));
    }

    public function enregistrerLogo(Request $request): JsonResponse
    {
        $request->validate(['image' => $this->regles()]);
        $entreprise = $request->user()->entreprise;

        $ancien = $entreprise->logo;
        $entreprise->update(['logo' => $this->images->enregistrer($request->file('image'), $entreprise->id, 'logo')]);
        $this->images->supprimer($ancien);

        JournalActivite::enregistrer($request->user(), 'logo_modifie', 'entreprise');

        return response()->json(['logo_url' => self::urlLogo($entreprise->fresh())]);
    }

    public function supprimerLogo(Request $request): JsonResponse
    {
        $entreprise = $request->user()->entreprise;
        $this->images->supprimer($entreprise->logo);
        $entreprise->update(['logo' => null]);

        return response()->json(['logo_url' => null]);
    }

    // ─── Aides

    /** JPEG, PNG ou WebP, 4 Mo au plus avant réduction (le SVG est refusé : il peut contenir du code). */
    private function regles(): array
    {
        return ['required', 'file', 'image', 'mimes:jpeg,jpg,png,webp', 'max:4096'];
    }

    private function envoyer(?array $fichier): Response
    {
        abort_if($fichier === null, 404);

        return response($fichier[0], 200, [
            'Content-Type' => $fichier[1],
            'Cache-Control' => 'private, max-age=300',
            'Content-Disposition' => 'inline',
        ]);
    }

    public static function urlProduit(Produit $produit): ?string
    {
        return $produit->photo ? "/api/v1/produits/{$produit->id}/photo?v=".$produit->updated_at?->timestamp : null;
    }

    public static function urlLogo($entreprise): ?string
    {
        return $entreprise->logo ? '/api/v1/entreprise/logo?v='.$entreprise->updated_at?->timestamp : null;
    }
}
