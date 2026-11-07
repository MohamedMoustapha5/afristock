<?php

namespace Tests\Feature;

use App\Models\Entreprise;
use App\Models\Produit;
use Database\Seeders\DemoSeeder;
use Database\Seeders\PlanAbonnementSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DemoSeederTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(PlanAbonnementSeeder::class);
        $this->seed(DemoSeeder::class);
    }

    public function test_chaque_compte_de_demo_peut_se_connecter_avec_son_role(): void
    {
        foreach (DemoSeeder::COMPTES as $role => [$email]) {
            $this->postJson('/api/v1/auth/login', ['identifiant' => $email, 'password' => DemoSeeder::MOT_DE_PASSE])
                ->assertOk()
                ->assertJsonPath('user.role.code', $role)
                ->assertJsonPath('abonnement.plan', 'Pro');
        }
    }

    public function test_le_catalogue_de_demo_contient_tous_les_etats_de_stock(): void
    {
        $token = $this->postJson('/api/v1/auth/login', [
            'identifiant' => DemoSeeder::COMPTES['vendeur'][0], 'password' => DemoSeeder::MOT_DE_PASSE,
        ])->json('token');

        $this->withToken($token)->getJson('/api/v1/produits/alertes')
            ->assertOk()->assertJsonPath('ruptures_count', 1)->assertJsonPath('bas_count', 3);
        $this->withToken($token)->getJson('/api/v1/produits?per_page=50')->assertJsonCount(10, 'data');
        $this->withToken($token)->getJson('/api/v1/categories')->assertJsonCount(4, 'data');
    }

    public function test_le_stock_de_demo_est_coherent_avec_l_historique(): void
    {
        foreach (Produit::withoutGlobalScopes()->get() as $produit) {
            $somme = $produit->mouvements()->withoutGlobalScopes()->sum('quantite');
            $this->assertEqualsWithDelta($produit->stock_actuel, $somme, 0.0001, $produit->nom);
        }
    }

    public function test_les_ventes_de_demo_sont_coherentes(): void
    {
        $ventes = \App\Models\Vente::withoutGlobalScopes()->orderBy('id')->get();

        $this->assertSame(['FAC-00001', 'FAC-00002', 'FAC-00003', 'FAC-00004'], $ventes->pluck('numero')->all());
        $this->assertSame(['soldee', 'soldee', 'partiellement_payee', 'annulee'], $ventes->pluck('statut')->all());

        $chantier = \App\Models\Client::withoutGlobalScopes()->where('nom', 'Chantier Bonabéri')->sole();
        $this->assertSame(22000, $chantier->solde_dette); // 10 × 5 200 − 30 000 payés
        $this->assertSame(22000, (int) \App\Models\Dette::withoutGlobalScopes()->where('statut', 'ouverte')->sum('reste_a_payer'));
    }

    public function test_relancer_la_demo_la_recree_sans_doublon(): void
    {
        $this->seed(DemoSeeder::class);

        $this->assertSame(1, Entreprise::where('nom', DemoSeeder::NOM_ENTREPRISE)->count());
        $this->assertSame(11, Produit::withoutGlobalScopes()->count());
    }
}
