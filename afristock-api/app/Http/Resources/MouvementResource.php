<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\MouvementStock */
class MouvementResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'produit_id' => $this->produit_id,
            'produit' => $this->whenLoaded('produit', fn () => $this->produit->nom),
            'type' => $this->type,
            'quantite' => $this->quantite,
            'stock_apres' => $this->stock_apres,
            'prix_achat' => $this->prix_achat,
            'motif' => $this->motif,
            'utilisateur' => $this->whenLoaded('user', fn () => $this->user?->nom),
            'date' => $this->date->toIso8601String(),
        ];
    }
}
