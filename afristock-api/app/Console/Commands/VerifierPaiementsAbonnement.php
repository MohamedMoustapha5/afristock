<?php

namespace App\Console\Commands;

use App\Models\PaiementAbonnement;
use App\Services\PaiementAbonnementService;
use App\Services\SasPayException;
use App\Services\SasPayService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Log;

class VerifierPaiementsAbonnement extends Command
{
    protected $signature = 'afristock:verifier-paiements-abonnement';

    protected $description = 'Réconcilie les paiements SasPay d’abonnement encore en attente';

    public function handle(PaiementAbonnementService $paiements, SasPayService $saspay): int
    {
        if (! $saspay->disponible()) {
            $this->info('SasPay non configuré : aucune vérification lancée.');

            return self::SUCCESS;
        }

        $verifies = 0;
        $confirmes = 0;

        PaiementAbonnement::query()
            ->where('statut', 'en_attente')
            ->whereNotNull('saspay_session_id')
            ->orderByRaw('CASE WHEN verifie_le IS NULL THEN 0 ELSE 1 END')
            ->orderBy('verifie_le')
            ->orderBy('created_at')
            ->limit(10)
            ->get()
            ->each(function (PaiementAbonnement $paiement) use ($paiements, &$verifies, &$confirmes): void {
                try {
                    $resultat = $paiements->verifier($paiement);
                    $verifies++;
                    $confirmes += $resultat->statut === 'paye' ? 1 : 0;
                } catch (SasPayException $e) {
                    Log::warning('Échec de réconciliation d’un paiement SasPay.', ['paiement_id' => $paiement->id]);
                }
            });

        $this->info("$verifies paiement(s) vérifié(s), $confirmes confirmé(s).");

        return self::SUCCESS;
    }
}
