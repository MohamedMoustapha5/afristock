<?php

namespace Tests\Feature\Concerns;

use App\Models\Abonnement;
use App\Models\User;
use Database\Seeders\PlanAbonnementSeeder;

trait CreeEntreprises
{
    /**
     * Requête authentifiée par jeton. Réinitialise les guards : en test, l'application est
     * partagée entre les requêtes et garderait sinon l'utilisateur de l'appel précédent.
     */
    protected function avec(string $token): static
    {
        $this->app['auth']->forgetGuards();

        return $this->withToken($token);
    }

    protected function setUpPlans(): void
    {
        $this->seed(PlanAbonnementSeeder::class);
    }

    /** Inscrit une entreprise via l'API et retourne [token, user]. */
    protected function inscrire(array $surcharge = []): array
    {
        $reponse = $this->postJson('/api/v1/auth/register', $surcharge + [
            'entreprise_nom' => 'Boutique Mama Ngo',
            'nom' => 'Mama Ngo',
            'email' => 'mama'.uniqid().'@example.com',
            'password' => 'secret1234',
            'password_confirmation' => 'secret1234',
        ])->assertCreated();

        return [$reponse->json('token'), User::findOrFail($reponse->json('user.id'))];
    }

    protected function creerEmploye(string $tokenProprietaire, string $role, array $surcharge = []): array
    {
        $reponse = $this->avec($tokenProprietaire)->postJson('/api/v1/employes', $surcharge + [
            'nom' => ucfirst($role).' Test',
            'email' => $role.uniqid().'@example.com',
            'password' => 'secret1234',
            'role' => $role,
        ])->assertCreated();

        $employe = User::findOrFail($reponse->json('data.id'));
        $login = $this->postJson('/api/v1/auth/login', [
            'identifiant' => $employe->email,
            'password' => $surcharge['password'] ?? 'secret1234',
        ])->assertOk();

        return [$login->json('token'), $employe];
    }

    /** L'essai gratuit est limité à 2 utilisateurs : les scénarios multi-rôles passent au plan Pro. */
    protected function passerAuPlan(User $user, string $code): void
    {
        Abonnement::where('entreprise_id', $user->entreprise_id)
            ->update(['plan_id' => \App\Models\PlanAbonnement::where('code', $code)->value('id'), 'statut' => 'actif']);
    }

    protected function expirerAbonnement(User $user): void
    {
        Abonnement::where('entreprise_id', $user->entreprise_id)->update(['date_fin' => today()->subDay()]);
    }
}
