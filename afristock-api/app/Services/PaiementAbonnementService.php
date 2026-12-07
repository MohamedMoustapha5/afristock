<?php

namespace App\Services;

use App\Models\Abonnement;
use App\Models\PaiementAbonnement;
use Illuminate\Support\Facades\DB;

class PaiementAbonnementService
{
    public function __construct(private readonly SasPayService $saspay) {}

    public function verifier(PaiementAbonnement $paiement): PaiementAbonnement
    {
        if ($paiement->statut !== 'en_attente') {
            return $paiement->fresh();
        }

        if ($paiement->created_at->lte(now()->subDay()->subMinutes(10))) {
            $paiement->update(['statut' => 'expired', 'verifie_le' => now()]);

            return $paiement->fresh();
        }

        $paiement->update(['verifie_le' => now()]);
        $remote = $this->saspay->statut($paiement);
        if (($remote['status'] ?? null) === 'PAID' && ($remote['transaction_status'] ?? null) === 'SUCCESS') {
            $this->confirmer($paiement);
        } elseif (($remote['transaction_status'] ?? null) === 'FAILED') {
            $paiement->update(['statut' => 'echec']);
        } elseif (in_array($remote['status'] ?? null, ['EXPIRED', 'CANCELLED'], true)) {
            $paiement->update(['statut' => strtolower($remote['status'])]);
        }

        return $paiement->fresh();
    }

    private function confirmer(PaiementAbonnement $paiement): void
    {
        DB::transaction(function () use ($paiement): void {
            $paiement = PaiementAbonnement::query()->lockForUpdate()->findOrFail($paiement->id);
            if ($paiement->statut !== 'en_attente') {
                return;
            }

            $entreprise = $paiement->entreprise()->lockForUpdate()->firstOrFail();
            $abonnement = Abonnement::query()
                ->where('entreprise_id', $entreprise->id)
                ->lockForUpdate()
                ->latest('date_fin')
                ->latest('id')
                ->first();

            $debut = $abonnement && $abonnement->date_fin->greaterThanOrEqualTo(today())
                ? $abonnement->date_debut
                : today();
            $base = $abonnement && $abonnement->date_fin->greaterThanOrEqualTo(today())
                ? $abonnement->date_fin->copy()
                : today();
            $fin = $base->addMonthNoOverflow();

            if ($abonnement) {
                $abonnement->update([
                    'plan_id' => $paiement->plan_id,
                    'date_debut' => $debut,
                    'date_fin' => $fin,
                    'statut' => 'actif',
                    'mode_paiement' => 'SasPay',
                ]);
            } else {
                Abonnement::create([
                    'entreprise_id' => $entreprise->id,
                    'plan_id' => $paiement->plan_id,
                    'date_debut' => $debut,
                    'date_fin' => $fin,
                    'statut' => 'actif',
                    'mode_paiement' => 'SasPay',
                ]);
            }

            $paiement->update(['statut' => 'paye', 'paye_le' => now()]);
        });
    }
}
