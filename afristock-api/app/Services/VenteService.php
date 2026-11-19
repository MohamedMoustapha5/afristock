<?php

namespace App\Services;

use App\Models\Client;
use App\Models\Dette;
use App\Models\JournalActivite;
use App\Models\LigneVente;
use App\Models\MouvementStock;
use App\Models\Paiement;
use App\Models\Parametre;
use App\Models\Produit;
use App\Models\User;
use App\Models\Vente;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Enregistrement et annulation des ventes (VEN-01 à VEN-05), en une seule transaction :
 * si une étape échoue (stock insuffisant, paiement incohérent…), rien n'est enregistré.
 *
 * Les prix sont TTC : le total est la somme des lignes moins les remises, et la TVA est la part
 * incluse dans ce total (total × taux / (100 + taux)).
 */
class VenteService
{
    public function __construct(private readonly StockService $stock) {}

    /**
     * @param  array{uuid?: ?string, client_id?: ?int, remise?: int, date?: ?string, lignes: array, paiements?: array}  $data
     * @return array{0: Vente, 1: bool} la vente et `true` si elle vient d'être créée (`false` : rejeu d'une vente déjà enregistrée)
     */
    public function enregistrer(User $user, array $data): array
    {
        return DB::transaction(function () use ($user, $data) {
            if (! empty($data['uuid']) && ($existante = Vente::where('uuid', $data['uuid'])->first())) {
                return [$this->charger($existante), false];
            }

            $parametre = Parametre::where('entreprise_id', $user->entreprise_id)->lockForUpdate()->firstOrFail();

            // Produits verrouillés dans un ordre fixe : deux ventes simultanées ne peuvent pas se bloquer mutuellement.
            $ids = collect($data['lignes'])->pluck('produit_id')->unique()->sort()->values();
            $produits = Produit::whereIn('id', $ids)->where('actif', true)->orderBy('id')->get()->keyBy('id');
            if ($produits->count() !== $ids->count()) {
                throw ValidationException::withMessages(['lignes' => __('Un produit de la vente est introuvable ou archivé.')]);
            }

            $lignes = [];
            $sousTotal = 0;
            foreach ($data['lignes'] as $ligne) {
                $produit = $produits[$ligne['produit_id']];
                $quantite = round((float) $ligne['quantite'], 3);
                $brut = (int) round($quantite * $produit->prix_vente);
                $remise = (int) ($ligne['remise'] ?? 0);
                if ($remise > $brut) {
                    throw ValidationException::withMessages(['lignes' => __('La remise dépasse le montant de « :produit ».', ['produit' => $produit->nom])]);
                }
                $lignes[] = [
                    'produit' => $produit,
                    'quantite' => $quantite,
                    'prix_unitaire' => $produit->prix_vente,
                    'remise' => $remise,
                    'total' => $brut - $remise,
                ];
                $sousTotal += $brut - $remise;
            }

            $remiseGlobale = (int) ($data['remise'] ?? 0);
            if ($remiseGlobale > $sousTotal) {
                throw ValidationException::withMessages(['remise' => __('La remise dépasse le total de la vente.')]);
            }
            $total = $sousTotal - $remiseGlobale;

            $paiements = $data['paiements'] ?? [];
            $paye = (int) collect($paiements)->sum('montant');
            if ($paye > $total) {
                throw ValidationException::withMessages(['paiements' => __('Le montant payé dépasse le total de la vente.')]);
            }
            $reste = $total - $paye;

            $client = null;
            if (! empty($data['client_id'])) {
                $client = Client::lockForUpdate()->find($data['client_id']);
                if (! $client) {
                    throw ValidationException::withMessages(['client_id' => __('Client introuvable.')]);
                }
            }
            if ($reste > 0 && ! $client) {
                throw ValidationException::withMessages([
                    'client_id' => __('Choisissez un client : une vente à crédit ou payée en partie crée une dette à son nom.'),
                ]);
            }

            $parametre->increment('compteur_ventes');
            $numero = sprintf('%s-%05d', $parametre->prefixe_facture, $parametre->compteur_ventes);
            $taux = (float) $parametre->taux_tva;
            $date = ! empty($data['date']) ? \Illuminate\Support\Carbon::parse($data['date']) : now();

            $vente = Vente::create([
                'uuid' => $data['uuid'] ?? (string) \Illuminate\Support\Str::uuid(),
                'entreprise_id' => $user->entreprise_id,
                'client_id' => $client?->id,
                'user_id' => $user->id,
                'numero' => $numero,
                'date' => $date,
                'sous_total' => $sousTotal,
                'remise' => $remiseGlobale,
                'total' => $total,
                'taux_tva' => $taux,
                'tva' => (int) round($total * $taux / (100 + $taux)),
                'montant_paye' => $paye,
                'statut' => match (true) {
                    $reste === 0 => Vente::SOLDEE,
                    $paye === 0 => Vente::IMPAYEE,
                    default => Vente::PARTIELLE,
                },
            ]);

            foreach ($lignes as $l) {
                /** @var Produit $produit */
                $produit = $l['produit'];
                LigneVente::create([
                    'vente_id' => $vente->id,
                    'produit_id' => $produit->id,
                    'designation' => $produit->nom,
                    'unite' => $produit->unite,
                    'quantite' => $l['quantite'],
                    'prix_unitaire' => $l['prix_unitaire'],
                    'prix_achat' => $produit->prix_achat,   // figé pour le calcul des marges (RAP-05)
                    'remise' => $l['remise'],
                    'total' => $l['total'],
                ]);
                // STK-04 : sortie automatique ; refuse (422) si le stock est insuffisant.
                $this->stock->enregistrer(
                    $produit->id, MouvementStock::SORTIE_VENTE, -$l['quantite'], $user, "Vente {$numero}",
                );
            }

            foreach ($paiements as $p) {
                Paiement::create([
                    'entreprise_id' => $user->entreprise_id,
                    'vente_id' => $vente->id,
                    'mode' => $p['mode'],
                    'montant' => (int) $p['montant'],
                    'reference' => $p['reference'] ?? null,
                    'date' => $date,
                ]);
            }

            if ($reste > 0) {
                Dette::create([
                    'entreprise_id' => $user->entreprise_id,
                    'client_id' => $client->id,
                    'vente_id' => $vente->id,
                    'montant_initial' => $reste,
                    'reste_a_payer' => $reste,
                    'statut' => Dette::OUVERTE,
                ]);
                $client->increment('solde_dette', $reste);
            }

            JournalActivite::enregistrer($user, 'vente_creee', 'vente', ['vente_id' => $vente->id, 'numero' => $numero, 'total' => $total]);

            return [$this->charger($vente), true];
        });
    }

    /** VEN-05 : remet le stock, annule la dette ; la vente et ses paiements restent consultables (aucune suppression). */
    public function annuler(User $user, int $venteId, string $motif): Vente
    {
        return DB::transaction(function () use ($user, $venteId, $motif) {
            $vente = Vente::lockForUpdate()->with('lignes')->findOrFail($venteId);

            if ($vente->estAnnulee()) {
                throw ValidationException::withMessages(['vente' => __('Cette vente est déjà annulée.')]);
            }

            foreach ($vente->lignes->sortBy('produit_id') as $ligne) {
                if ($ligne->produit_id === null) {
                    continue; // produit supprimé depuis : rien à remettre en stock
                }
                $this->stock->enregistrer(
                    $ligne->produit_id, MouvementStock::RETOUR, (float) $ligne->quantite, $user, "Annulation {$vente->numero} : {$motif}",
                );
            }

            $dette = Dette::where('vente_id', $vente->id)->lockForUpdate()->first();
            if ($dette && $dette->statut === Dette::OUVERTE) {
                Client::lockForUpdate()->find($dette->client_id)?->decrement('solde_dette', $dette->reste_a_payer);
                $dette->update(['statut' => Dette::ANNULEE, 'reste_a_payer' => 0]);
            }

            $vente->forceFill([
                'statut' => Vente::ANNULEE,
                'motif_annulation' => $motif,
                'annulee_le' => now(),
                'annulee_par' => $user->id,
            ])->save();

            JournalActivite::enregistrer($user, 'vente_annulee', 'vente', ['vente_id' => $vente->id, 'numero' => $vente->numero, 'motif' => $motif]);

            return $this->charger($vente);
        });
    }

    private function charger(Vente $vente): Vente
    {
        return $vente->refresh()->load(['lignes', 'paiements', 'client:id,nom,telephone', 'vendeur:id,nom', 'dette']);
    }
}
