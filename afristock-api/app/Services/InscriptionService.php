<?php

namespace App\Services;

use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\Parametre;
use App\Models\PlanAbonnement;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions;
use Illuminate\Support\Facades\DB;

/** UTI-01 : crée en une transaction l'entreprise, ses paramètres, ses rôles, son essai gratuit et son propriétaire. */
class InscriptionService
{
    /**
     * @param  array{entreprise_nom: string, niu?: ?string, nom: string, email?: ?string, telephone?: ?string, password: string}  $data
     */
    public function creerEntreprise(array $data): User
    {
        $plan = PlanAbonnement::where('code', 'essai')->firstOrFail();

        return DB::transaction(function () use ($data, $plan) {
            $entreprise = Entreprise::create([
                'nom' => $data['entreprise_nom'],
                'type_activite' => $data['type_activite'] ?? null,
                'niu' => $data['niu'] ?? null,
                'telephone' => $data['telephone'] ?? null,
            ]);

            Parametre::create(['entreprise_id' => $entreprise->id]);

            $roles = [];
            foreach (Permissions::ROLES as $code => $definition) {
                $roles[$code] = Role::create([
                    'entreprise_id' => $entreprise->id,
                    'code' => $code,
                    'nom' => $definition['nom'],
                    'permissions' => $definition['permissions'],
                ]);
            }

            Abonnement::create([
                'entreprise_id' => $entreprise->id,
                'plan_id' => $plan->id,
                'date_debut' => today(),
                'date_fin' => today()->addDays($plan->duree_essai_jours ?? 14),
                'statut' => 'essai',
            ]);

            return User::create([
                'entreprise_id' => $entreprise->id,
                'role_id' => $roles['proprietaire']->id,
                'nom' => $data['nom'],
                'email' => isset($data['email']) ? mb_strtolower($data['email']) : null,
                'telephone' => $data['telephone'] ?? null,
                'password' => $data['password'],
            ]);
        });
    }
}
