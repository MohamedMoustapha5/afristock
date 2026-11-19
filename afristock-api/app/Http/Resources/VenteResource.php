<?php

namespace App\Http\Resources;

use App\Models\Paiement;
use App\Models\Parametre;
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
            // Échéance de la dette : date de la vente + délai des Paramètres (détail d'une vente seulement).
            'date_echeance' => $this->when(
                $this->relationLoaded('lignes') && $this->resteAPayer() > 0 && $this->statut !== 'annulee',
                fn () => $this->date->copy()->addDays(Parametre::delaiDette())->toDateString(),
            ),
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
                'libelle' => Paiement::libelle($p->mode),
                'montant' => $p->montant,
                'reference' => $p->reference,
            ])),
        ];
    }
}
