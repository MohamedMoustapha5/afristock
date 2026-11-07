<?php

namespace Database\Seeders;

use App\Models\PlanAbonnement;
use Illuminate\Database\Seeder;

/** Plans indicatifs (CDC §8). Les prix restent à 0 : ils seront fixés après l'étude de marché. */
class PlanAbonnementSeeder extends Seeder
{
    public function run(): void
    {
        $plans = [
            ['code' => 'essai', 'nom' => 'Essai gratuit', 'max_utilisateurs' => 2, 'max_produits' => 50, 'duree_essai_jours' => 14],
            ['code' => 'starter', 'nom' => 'Starter', 'max_utilisateurs' => 1, 'max_produits' => 200, 'duree_essai_jours' => null],
            ['code' => 'pro', 'nom' => 'Pro', 'max_utilisateurs' => 5, 'max_produits' => 2000, 'duree_essai_jours' => null],
            ['code' => 'business', 'nom' => 'Business', 'max_utilisateurs' => null, 'max_produits' => null, 'duree_essai_jours' => null],
        ];

        foreach ($plans as $plan) {
            PlanAbonnement::updateOrCreate(['code' => $plan['code']], $plan);
        }
    }
}
