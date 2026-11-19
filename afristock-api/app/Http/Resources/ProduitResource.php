<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Produit */
class ProduitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        // Le prix d'achat (marge) n'est visible que pour qui gère le stock ou consulte les rapports.
        $voitPrixAchat = $user && ($user->aPermission('produits.gerer') || $user->aPermission('rapports.voir'));

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'reference' => $this->reference,
            'nom' => $this->nom,
            'unite' => $this->unite,
            'prix_achat' => $this->when($voitPrixAchat, $this->prix_achat),
            'prix_vente' => $this->prix_vente,
            'stock_actuel' => $this->stock_actuel,
            'seuil_alerte' => $this->seuil_alerte,
            'etat' => $this->etat(),
            'actif' => $this->actif,
            'photo_url' => \App\Http\Controllers\Api\V1\ImageController::urlProduit($this->resource),
            'categorie' => $this->whenLoaded('categorie', fn () => $this->categorie
                ? ['id' => $this->categorie->id, 'nom' => $this->categorie->nom]
                : null),
        ];
    }
}
