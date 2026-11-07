<?php

namespace App\Http\Resources;

use App\Models\Paiement;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Vente */
class VenteResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'numero' => $this->numero,
            'date' => $this->date->toIso8601String(),
            'statut' => $this->statut,
            'sous_total' => $this->sous_total,
            'remise' => $this->remise,
            'total' => $this->total,
            'taux_tva' => $this->taux_tva,
            'tva' => $this->tva,
            'total_ht' => $this->totalHt(),
            'montant_paye' => $this->montant_paye,
            'reste_a_payer' => $this->resteAPayer(),
            'motif_annulation' => $this->motif_annulation,
            'annulee_le' => $this->annulee_le?->toIso8601String(),
            'client' => $this->whenLoaded('client', fn () => $this->client
                ? ['id' => $this->client->id, 'nom' => $this->client->nom, 'telephone' => $this->client->telephone]
                : null),
            'vendeur' => $this->whenLoaded('vendeur', fn () => $this->vendeur?->nom),
            'lignes' => $this->whenLoaded('lignes', fn () => $this->lignes->map(fn ($l) => [
                'produit_id' => $l->produit_id,
                'designation' => $l->designation,
                'unite' => $l->unite,
                'quantite' => $l->quantite,
                'prix_unitaire' => $l->prix_unitaire,
                'remise' => $l->remise,
                'total' => $l->total,
            ])),
            'paiements' => $this->whenLoaded('paiements', fn () => $this->paiements->map(fn ($p) => [
                'mode' => $p->mode,
                'libelle' => Paiement::LIBELLES[$p->mode] ?? $p->mode,
                'montant' => $p->montant,
                'reference' => $p->reference,
            ])),
        ];
    }
}
