<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class EmployesEtParametresTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
    }

    public function test_les_reponses_de_creation_contiennent_le_statut_actif(): void
    {
        $inscrit = $this->postJson('/api/v1/auth/register', [
            'entreprise_nom' => 'E', 'nom' => 'N', 'email' => 'statut@example.com',
            'password' => 'secret1234', 'password_confirmation' => 'secret1234',
        ])->assertCreated();
        $inscrit->assertJsonPath('user.statut', 'actif');

        $this->avec($inscrit->json('token'))->postJson('/api/v1/employes', [
            'nom' => 'Awa', 'email' => 'awa@example.com', 'password' => 'secret1234', 'role' => 'vendeur',
        ])->assertCreated()->assertJsonPath('data.statut', 'actif');
    }

    public function test_le_proprietaire_cree_et_liste_des_employes(): void
    {
        [$token] = $this->inscrire();
        [, $vendeur] = $this->creerEmploye($token, 'vendeur');

        $this->assertSame('vendeur', $vendeur->role->code);
        $this->avec($token)->getJson('/api/v1/employes')
            ->assertOk()->assertJsonCount(2, 'data');
    }

    public function test_un_vendeur_ne_peut_ni_gerer_les_employes_ni_les_parametres(): void
    {
        [$token] = $this->inscrire();
        [$tokenVendeur] = $this->creerEmploye($token, 'vendeur');

        $this->avec($tokenVendeur)->getJson('/api/v1/employes')->assertForbidden()->assertJsonPath('code', 'permission_refusee');
        $this->avec($tokenVendeur)->putJson('/api/v1/parametres', ['taux_tva' => 0])->assertForbidden();
        $this->avec($tokenVendeur)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_impossible_de_creer_un_employe_proprietaire_ou_role_inconnu(): void
    {
        [$token] = $this->inscrire();

        foreach (['proprietaire', 'admin'] as $role) {
            $this->avec($token)->postJson('/api/v1/employes', [
                'nom' => 'X', 'email' => "$role@example.com", 'password' => 'secret1234', 'role' => $role,
            ])->assertUnprocessable()->assertJsonValidationErrors('role');
        }
    }

    public function test_limite_utilisateurs_du_plan_essai(): void
    {
        [$token] = $this->inscrire();
        $this->creerEmploye($token, 'vendeur'); // 2/2 avec le propriétaire

        $this->avec($token)->postJson('/api/v1/employes', [
            'nom' => 'Trop', 'email' => 'trop@example.com', 'password' => 'secret1234', 'role' => 'magasinier',
        ])->assertUnprocessable()->assertJsonPath('code', 'limite_plan');
    }

    public function test_desactivation_revoque_les_jetons_et_bloque_la_connexion(): void
    {
        [$token] = $this->inscrire();
        [$tokenEmploye, $employe] = $this->creerEmploye($token, 'vendeur');

        $this->avec($token)->putJson("/api/v1/employes/{$employe->id}", ['statut' => 'desactive'])->assertOk();

        $this->postJson('/api/v1/auth/login', ['identifiant' => $employe->email, 'password' => 'secret1234'])->assertForbidden();
        $this->assertSame(0, $employe->tokens()->count());

        $this->avec($token)->putJson("/api/v1/employes/{$employe->id}", ['statut' => 'actif'])->assertOk();
        $this->postJson('/api/v1/auth/login', ['identifiant' => $employe->email, 'password' => 'secret1234'])->assertOk();
    }

    public function test_le_proprietaire_ne_peut_pas_etre_desactive_ni_change_de_role(): void
    {
        [$token, $proprio] = $this->inscrire();

        $this->avec($token)->putJson("/api/v1/employes/{$proprio->id}", ['statut' => 'desactive'])->assertUnprocessable();
        $this->avec($token)->putJson("/api/v1/employes/{$proprio->id}", ['role' => 'vendeur'])->assertUnprocessable();
    }

    public function test_isolation_entre_entreprises(): void
    {
        [$tokenA] = $this->inscrire(['entreprise_nom' => 'Entreprise A']);
        [$tokenB, $proprioB] = $this->inscrire(['entreprise_nom' => 'Entreprise B']);
        [, $employeB] = $this->creerEmploye($tokenB, 'vendeur');

        // A ne voit pas les employés de B et ne peut pas les modifier.
        $this->avec($tokenA)->getJson('/api/v1/employes')->assertOk()->assertJsonCount(1, 'data');
        $this->avec($tokenA)->putJson("/api/v1/employes/{$employeB->id}", ['nom' => 'Pirate'])->assertNotFound();
        $this->avec($tokenA)->putJson("/api/v1/employes/{$proprioB->id}", ['nom' => 'Pirate'])->assertNotFound();

        $this->avec($tokenA)->putJson('/api/v1/parametres', ['nom' => 'Entreprise A+'])->assertOk();
        $this->avec($tokenB)->getJson('/api/v1/parametres')->assertJsonPath('entreprise.nom', 'Entreprise B');
    }

    public function test_modification_des_parametres_de_l_entreprise(): void
    {
        [$token] = $this->inscrire();

        $this->avec($token)->putJson('/api/v1/parametres', [
            'nom' => 'Chez Mama', 'adresse' => 'Rue Joss, Douala', 'niu' => 'M0987654321',
            'taux_tva' => 18, 'prefixe_facture' => 'MAMA', 'mentions_legales' => 'Merci de votre confiance',
        ])->assertOk()
            ->assertJsonPath('entreprise.nom', 'Chez Mama')
            ->assertJsonPath('entreprise.devise', 'XAF')
            ->assertJsonPath('parametres.taux_tva', 18)
            ->assertJsonPath('parametres.prefixe_facture', 'MAMA');

        $this->avec($token)->putJson('/api/v1/parametres', ['taux_tva' => 150])->assertUnprocessable();
        $this->avec($token)->putJson('/api/v1/parametres', ['devise' => 'EUR'])->assertUnprocessable();
    }

    public function test_le_journal_d_activite_enregistre_les_actions(): void
    {
        [$token, $user] = $this->inscrire();
        $this->creerEmploye($token, 'comptable');

        $actions = $user->entreprise->hasMany(\App\Models\JournalActivite::class)->pluck('action')->all();
        $this->assertContains('inscription', $actions);
        $this->assertContains('employe_cree', $actions);
    }
}
