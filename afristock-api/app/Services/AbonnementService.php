<?php

namespace App\Services;

use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\ParametrePlateforme;
use App\Models\PlanAbonnement;

/**
 * Ce que l'application affiche sur l'écran « Abonnement » : l'abonnement en cours, les plans proposés
 * et la façon de payer (numéros MoMo / Orange Money, WhatsApp, référence à indiquer).
 * Le paiement se fait hors de l'application ; l'équipe AfriStock prolonge ensuite l'abonnement depuis la console.
 */
class AbonnementService
{
    public function infos(Entreprise $entreprise): array
    {
        $abonnement = $entreprise->abonnementCourant()?->load('plan');
        $reglages = ParametrePlateforme::courant();

        return [
            'abonnement' => $abonnement ? [
                'statut' => $abonnement->statut,
                'plan' => $abonnement->plan->nom,
                'plan_code' => $abonnement->plan->code,
                'date_fin' => $abonnement->date_fin->toDateString(),
                'jours_restants' => self::joursRestants($abonnement),
                'actif' => $abonnement->donneAcces(),
            ] : null,
            'plans' => PlanAbonnement::query()->where('actif', true)->where('code', '!=', 'essai')
                ->orderBy('prix_mensuel')->orderBy('id')->get()
                ->map(fn (PlanAbonnement $p) => [
                    'code' => $p->code,
                    'nom' => $p->nom,
                    'prix_mensuel' => (int) $p->prix_mensuel,
                    'max_utilisateurs' => $p->max_utilisateurs,
                    'max_produits' => $p->max_produits,
                ])->values(),
            'paiement' => [
                'entreprise' => $entreprise->nom,
                'reference' => $entreprise->referencePaiement(),
                'momo' => $reglages->momo_numero ? ['numero' => $reglages->momo_numero, 'titulaire' => $reglages->momo_titulaire] : null,
                'orange' => $reglages->orange_numero ? ['numero' => $reglages->orange_numero, 'titulaire' => $reglages->orange_titulaire] : null,
                'whatsapp' => $reglages->whatsapp,
                'instructions' => $reglages->instructions,
                'saspay_disponible' => app(SasPayService::class)->disponible(),
            ],
        ];
    }

    /** Jours entre aujourd'hui et la date de fin (0 = se termine ce soir, négatif = déjà terminé). */
    public static function joursRestants(Abonnement $abonnement): int
    {
        return (int) today()->diffInDays($abonnement->date_fin->copy()->startOfDay(), false);
    }
}
