<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\Produit;
use App\Models\Vente;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $vendeur2;

    private string $comptable;

    private string $magasinier;

    private $proprioUser;

    private Produit $riz;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();

        [$this->proprio, $this->proprioUser] = $this->inscrire();
        $this->passerAuPlan($this->proprioUser, 'business');
        [$this->vendeur] = $this->creerEmploye($this->proprio, 'vendeur');
        [$this->vendeur2] = $this->creerEmploye($this->proprio, 'vendeur', ['nom' => 'Awa Vendeuse']);
        [$this->comptable] = $this->creerEmploye($this->proprio, 'comptable');
        [$this->magasinier] = $this->creerEmploye($this->proprio, 'magasinier');

        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->app['auth']->shouldUse('web');
        $this->riz = Produit::create(['entreprise_id' => $this->proprioUser->entreprise_id, 'nom' => 'Riz 25kg',
            'prix_vente' => 13500, 'prix_achat' => 11000, 'unite' => 'sac', 'seuil_alerte' => 5]);
        app(StockService::class)->enregistrer($this->riz->id, MouvementStock::ENTREE, 100, null, 'Stock initial');
    }

    private function vendre(string $token, int $quantite): int
    {
        return $this->avec($token)->postJson('/api/v1/ventes', [
            'uuid' => (string) Str::uuid(),
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => $quantite]],
            'paiements' => [['mode' => 'especes', 'montant' => 13500 * $quantite]],
        ])->assertCreated()->json('data.id');
    }

    /** Recule la date d'une vente (les ventes sont toujours créées « maintenant »). */
    private function dater(int $venteId, int $joursAvant): void
    {
        Vente::withoutGlobalScopes()->where('id', $venteId)->update(['date' => now()->subDays($joursAvant)]);
    }

    private function dashboard(string $token, string $query = '')
    {
        return $this->avec($token)->getJson('/api/v1/dashboard'.$query);
    }

    public function test_indicateurs_du_jour_et_panier_moyen(): void
    {
        $this->vendre($this->vendeur, 1);   // 13 500
        $this->vendre($this->vendeur, 2);   // 27 000

        $r = $this->dashboard($this->proprio)->assertOk();
        $r->assertJsonPath('portee', 'entreprise')
            ->assertJsonPath('aujourdhui.chiffre_affaires', 40500)
            ->assertJsonPath('aujourdhui.nombre_ventes', 2)
            ->assertJsonPath('aujourdhui.panier_moyen', 20250)
            ->assertJsonPath('aujourdhui.variation_pct', null); // rien hier : pas de pourcentage
    }

    public function test_variation_par_rapport_a_hier(): void
    {
        $hier = $this->vendre($this->vendeur, 1);  // 13 500 hier
        $this->dater($hier, 1);
        $this->vendre($this->vendeur, 2);          // 27 000 aujourd'hui

        $this->dashboard($this->proprio)
            ->assertJsonPath('aujourdhui.chiffre_affaires_hier', 13500)
            ->assertJsonPath('aujourdhui.variation_pct', 100);
    }

    public function test_serie_complete_avec_les_jours_sans_vente(): void
    {
        $ancienne = $this->vendre($this->vendeur, 1);
        $this->dater($ancienne, 3);
        $this->vendre($this->vendeur, 1);

        $r = $this->dashboard($this->proprio)->assertOk();
        $serie = $r->json('periode.serie');
        $this->assertCount(7, $serie);
        $this->assertSame(today()->toDateString(), $serie[6]['date']);
        $this->assertSame(13500, $serie[6]['ca']);
        $this->assertSame(13500, $serie[3]['ca']);
        $this->assertSame(0, $serie[0]['ca']);
        $r->assertJsonPath('periode.chiffre_affaires', 27000);
        $this->assertCount(30, $this->dashboard($this->proprio, '?jours=30')->json('periode.serie'));
        $this->dashboard($this->proprio, '?jours=15')->assertStatus(422);
    }

    public function test_periode_precedente_et_variation(): void
    {
        $avant = $this->vendre($this->vendeur, 1);   // 13 500, dans les 7 jours d'avant
        $this->dater($avant, 9);
        $this->vendre($this->vendeur, 2);            // 27 000 cette semaine

        $this->dashboard($this->proprio)
            ->assertJsonPath('periode.chiffre_affaires_precedent', 13500)
            ->assertJsonPath('periode.variation_pct', 100);
    }

    public function test_les_ventes_annulees_ne_comptent_pas(): void
    {
        $id = $this->vendre($this->vendeur, 2);
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Erreur de saisie'])->assertOk();
        $this->vendre($this->vendeur, 1);

        $this->dashboard($this->proprio)
            ->assertJsonPath('aujourdhui.chiffre_affaires', 13500)
            ->assertJsonPath('aujourdhui.nombre_ventes', 1);
    }

    public function test_un_vendeur_ne_voit_que_ses_ventes(): void
    {
        $this->vendre($this->vendeur, 1);
        $this->vendre($this->vendeur2, 3);

        $this->dashboard($this->vendeur)->assertJsonPath('portee', 'moi')->assertJsonPath('aujourdhui.chiffre_affaires', 13500);
        $this->dashboard($this->vendeur2)->assertJsonPath('aujourdhui.chiffre_affaires', 40500);
        $this->dashboard($this->comptable)->assertJsonPath('aujourdhui.chiffre_affaires', 54000);
    }

    public function test_meilleurs_produits(): void
    {
        $this->vendre($this->vendeur, 2);
        $r = $this->dashboard($this->proprio)->assertOk();
        $this->assertSame('Riz 25kg', $r->json('top_produits.0.designation'));
        $this->assertEquals(2, $r->json('top_produits.0.quantite'));
        $this->assertSame(27000, $r->json('top_produits.0.chiffre_affaires'));
    }

    public function test_sections_selon_les_droits(): void
    {
        $this->vendre($this->vendeur, 1);

        // Le comptable voit les dettes mais pas le stock ; le magasinier n'a pas de tableau de bord.
        $this->dashboard($this->comptable)->assertJsonStructure(['dettes' => ['total_du', 'nombre_debiteurs']])->assertJsonMissingPath('stock');
        $this->dashboard($this->vendeur)->assertJsonStructure(['dettes', 'stock' => ['produits', 'ruptures', 'bas']]);
        $this->dashboard($this->magasinier)->assertForbidden();
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->getJson('/api/v1/dashboard')->assertUnauthorized();
    }

    public function test_stock_et_dettes_dans_le_tableau_de_bord(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Chantier'])->json('data.id');
        $this->avec($this->vendeur)->postJson('/api/v1/ventes', [
            'uuid' => (string) Str::uuid(), 'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 96]], 'paiements' => [],
        ])->assertCreated();

        $this->dashboard($this->proprio)
            ->assertJsonPath('dettes.total_du', 96 * 13500)
            ->assertJsonPath('dettes.nombre_debiteurs', 1)
            ->assertJsonPath('stock.bas', 1)
            ->assertJsonPath('stock.ruptures', 0);
    }

    public function test_isolation_entre_entreprises(): void
    {
        $this->vendre($this->vendeur, 1);
        [$tokenB] = $this->inscrire(['entreprise_nom' => 'Autre', 'email' => 'autre@example.com']);

        $this->dashboard($tokenB)->assertJsonPath('aujourdhui.chiffre_affaires', 0)->assertJsonPath('top_produits', []);
    }
}
