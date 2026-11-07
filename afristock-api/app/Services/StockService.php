<?php

namespace App\Services;

use App\Models\MouvementStock;
use App\Models\Produit;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Seul point d'entrée pour modifier un stock (STK-03 à STK-05, STK-08).
 * Chaque variation crée un mouvement tracé ; le produit est verrouillé le temps de l'opération
 * pour que deux ventes simultanées ne puissent pas vendre le même dernier article.
 */
class StockService
{
    /**
     * @param  float|null  $delta  variation signée (+ entrée, - sortie)
     * @param  float|null  $stockConstate  alternative à $delta : stock réellement compté (inventaire)
     * @param  string|null  $uuid  identifiant fourni par l'appareil ; rejouer le même uuid ne change rien
     */
    public function enregistrer(
        int $produitId,
        string $type,
        ?float $delta,
        ?User $user,
        ?string $motif = null,
        ?int $prixAchat = null,
        ?string $uuid = null,
        ?float $stockConstate = null,
    ): MouvementStock {
        return DB::transaction(function () use ($produitId, $type, $delta, $user, $motif, $prixAchat, $uuid, $stockConstate) {
            if ($uuid !== null && ($existant = MouvementStock::where('uuid', $uuid)->first())) {
                return $existant; // opération déjà appliquée (rejeu hors-ligne)
            }

            $produit = Produit::lockForUpdate()->findOrFail($produitId);
            $avant = (float) $produit->stock_actuel;

            $delta ??= round(($stockConstate ?? $avant) - $avant, 3);
            $this->verifierSens($type, $delta);

            $apres = round($avant + $delta, 3);
            if ($apres < 0) {
                throw ValidationException::withMessages([
                    'quantite' => __('Stock insuffisant pour « :produit » : il en reste :reste :unite.', ['produit' => $produit->nom, 'reste' => $this->formater($avant), 'unite' => $produit->unite]),
                ]);
            }

            $mouvement = MouvementStock::create([
                'uuid' => $uuid ?? (string) Str::uuid(),
                'entreprise_id' => $produit->entreprise_id,
                'produit_id' => $produit->id,
                'user_id' => $user?->id,
                'type' => $type,
                'quantite' => $delta,
                'stock_apres' => $apres,
                'prix_achat' => $prixAchat,
                'motif' => $motif,
                'date' => now(),
            ]);

            $produit->forceFill(['stock_actuel' => $apres]);
            if ($type === MouvementStock::ENTREE && $prixAchat !== null) {
                $produit->prix_achat = $prixAchat; // le dernier prix d'achat devient le prix de référence
            }
            $produit->save();

            app(NotificationService::class)->stockModifie($produit, $avant, $apres);

            return $mouvement;
        });
    }

    private function verifierSens(string $type, float $delta): void
    {
        $valide = match ($type) {
            MouvementStock::ENTREE, MouvementStock::RETOUR => $delta > 0,
            MouvementStock::SORTIE_VENTE, MouvementStock::CASSE => $delta < 0,
            MouvementStock::AJUSTEMENT => $delta != 0,
            default => false,
        };

        if (! $valide) {
            throw ValidationException::withMessages([
                'quantite' => $type === MouvementStock::AJUSTEMENT
                    ? __('Le stock constaté est identique au stock actuel : rien à ajuster.')
                    : __('Quantité invalide pour ce type de mouvement.'),
            ]);
        }
    }

    private function formater(float $valeur): string
    {
        return rtrim(rtrim(number_format($valeur, 3, ',', ''), '0'), ',');
    }
}
