<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\Produit;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class ProduitsEtStockTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $magasinier;

    private string $vendeur;

    private string $comptable;

    private $proprioUser;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();

        [$this->proprio, $this->proprioUser] = $this->inscrire();
        $this->passerAuPlan($this->proprioUser, 'pro');
        [$this->magasinier] = $this->creerEmploye($this->proprio, 'magasinier');
        [$this->vendeur] = $this->creerEmploye($this->proprio, 'vendeur');
        [$this->comptable] = $this->creerEmploye($this->proprio, 'comptable');
    }

    private function creerProduit(array $surcharge = [], ?string $token = null): array
    {
        return $this->avec($token ?? $this->magasinier)->postJson('/api/v1/produits', $surcharge + [
            'nom' => 'Riz 25kg',
            'prix_achat' => 11000,
            'prix_vente' => 13500,
            'unite' => 'sac',
        ])->assertCreated()->json('data');
    }

    // --- Produits (STK-01) -------------------------------------------------------------------

    public function test_creation_avec_stock_initial_trace_un_mouvement(): void
    {
        $p = $this->creerProduit(['stock_initial' => 20, 'seuil_alerte' => 5, 'reference' => 'RIZ-25']);

        $this->assertSame(20.0, (float) $p['stock_actuel']);
        $this->assertSame('ok', $p['etat']);
        $this->assertNotEmpty($p['uuid']);

        $this->avec($this->magasinier)->getJson('/api/v1/stock/mouvements?produit_id='.$p['id'])
            ->assertOk()
            ->assertJsonPath('data.0.type', 'entree')
            ->assertJsonPath('data.0.motif', 'Stock initial')
            ->assertJsonPath('data.0.quantite', 20)
            ->assertJsonPath('data.0.stock_apres', 20)
            ->assertJsonPath('data.0.utilisateur', 'Magasinier Test');
    }

    public function test_le_seuil_par_defaut_vient_des_parametres_de_l_entreprise(): void
    {
        $p = $this->creerProduit();
        $this->assertEquals(5, $p['seuil_alerte']);
    }

    public function test_validation_de_la_fiche_produit(): void
    {
        $this->avec($this->magasinier)->postJson('/api/v1/produits', [])
            ->assertUnprocessable()->assertJsonValidationErrors(['nom', 'prix_vente']);

        $this->avec($this->magasinier)->postJson('/api/v1/produits', ['nom' => 'X', 'prix_vente' => -5])
            ->assertUnprocessable()->assertJsonValidationErrors('prix_vente');

        $this->avec($this->magasinier)->postJson('/api/v1/produits', ['nom' => 'X', 'prix_vente' => 100, 'categorie_id' => 9999])
            ->assertUnprocessable()->assertJsonValidationErrors('categorie_id');
    }

    public function test_reference_unique_par_entreprise_mais_reutilisable_ailleurs(): void
    {
        $this->creerProduit(['reference' => 'A1']);
        $this->avec($this->magasinier)->postJson('/api/v1/produits', ['nom' => 'Autre', 'prix_vente' => 100, 'reference' => 'A1'])
            ->assertUnprocessable()->assertJsonValidationErrors('reference');

        [$tokenB] = $this->inscrire();
        $this->creerProduit(['reference' => 'A1'], $tokenB); // autre entreprise : accepté
    }

    public function test_modification_ne_touche_jamais_au_stock(): void
    {
        $p = $this->creerProduit(['stock_initial' => 10]);

        $this->avec($this->magasinier)->putJson("/api/v1/produits/{$p['id']}", ['nom' => 'Riz parfumé', 'prix_vente' => 14000, 'stock_actuel' => 999])
            ->assertOk()->assertJsonPath('data.nom', 'Riz parfumé')->assertJsonPath('data.stock_actuel', 10);
    }

    public function test_modification_avec_seuil_vide_conserve_le_seuil_existant(): void
    {
        $p = $this->creerProduit(['seuil_alerte' => 8]);

        $this->avec($this->magasinier)->putJson("/api/v1/produits/{$p['id']}", ['nom' => 'Riz', 'prix_vente' => 100, 'seuil_alerte' => null, 'reference' => null, 'categorie_id' => null])
            ->assertOk()->assertJsonPath('data.seuil_alerte', 8);
    }

    public function test_droits_par_role(): void
    {
        $p = $this->creerProduit(['stock_initial' => 5]);

        // Le vendeur consulte mais ne gère pas, et ne voit pas le prix d'achat.
        $this->avec($this->vendeur)->getJson('/api/v1/produits')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonMissingPath('data.0.prix_achat');
        $this->avec($this->vendeur)->postJson('/api/v1/produits', ['nom' => 'X', 'prix_vente' => 1])->assertForbidden();
        $this->avec($this->vendeur)->postJson('/api/v1/stock/entrees', ['produit_id' => $p['id'], 'quantite' => 1])->assertForbidden();
        $this->avec($this->vendeur)->getJson('/api/v1/stock/mouvements')->assertForbidden();

        // Le magasinier voit le prix d'achat.
        $this->avec($this->magasinier)->getJson("/api/v1/produits/{$p['id']}")->assertJsonPath('data.prix_achat', 11000);

        // Le comptable n'a pas accès au catalogue mais lit l'historique (rapports).
        $this->avec($this->comptable)->getJson('/api/v1/produits')->assertForbidden();
        $this->avec($this->comptable)->getJson('/api/v1/stock/mouvements')->assertOk();
    }

    public function test_recherche_et_filtre_par_categorie(): void
    {
        $cat = $this->avec($this->magasinier)->postJson('/api/v1/categories', ['nom' => 'Céréales'])->assertCreated()->json('data.id');
        $this->creerProduit(['nom' => 'Riz 25kg', 'reference' => 'RIZ', 'categorie_id' => $cat]);
        $this->creerProduit(['nom' => 'Huile 5L', 'reference' => 'HUI']);

        $this->avec($this->vendeur)->getJson('/api/v1/produits?q=riz')->assertJsonCount(1, 'data');
        $this->avec($this->vendeur)->getJson('/api/v1/produits?q=HUI')->assertJsonCount(1, 'data')->assertJsonPath('data.0.nom', 'Huile 5L');
        $this->avec($this->vendeur)->getJson("/api/v1/produits?categorie_id=$cat")->assertJsonCount(1, 'data');
        $this->avec($this->vendeur)->getJson('/api/v1/produits?q=%')->assertJsonCount(0, 'data'); // pas de joker
    }

    public function test_archivage_et_restauration(): void
    {
        $p = $this->creerProduit(['stock_initial' => 3]);

        $this->avec($this->magasinier)->deleteJson("/api/v1/produits/{$p['id']}")->assertOk()->assertJsonPath('data.actif', false);
        $this->avec($this->magasinier)->getJson('/api/v1/produits')->assertJsonCount(0, 'data');
        $this->avec($this->magasinier)->getJson('/api/v1/produits?archives=1')->assertJsonCount(1, 'data');

        // Plus de mouvement sur un produit archivé, mais l'historique reste.
        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', ['produit_id' => $p['id'], 'quantite' => 1])
            ->assertUnprocessable()->assertJsonValidationErrors('produit_id');
        $this->avec($this->magasinier)->getJson('/api/v1/stock/mouvements?produit_id='.$p['id'])->assertJsonCount(1, 'data');

        $this->avec($this->magasinier)->postJson("/api/v1/produits/{$p['id']}/restaurer")->assertOk()->assertJsonPath('data.actif', true);
        $this->assertDatabaseHas('produits', ['id' => $p['id'], 'actif' => true]);
    }

    public function test_limite_de_produits_du_plan(): void
    {
        $this->passerAuPlan($this->proprioUser, 'essai'); // 50 produits max
        for ($i = 0; $i < 50; $i++) {
            Produit::create(['entreprise_id' => $this->proprioUser->entreprise_id, 'nom' => "P$i", 'prix_vente' => 100]);
        }

        $this->avec($this->proprio)->postJson('/api/v1/produits', ['nom' => 'Le 51e', 'prix_vente' => 100])
            ->assertUnprocessable()->assertJsonPath('code', 'limite_plan');
    }

    // --- Catégories (STK-02) ------------------------------------------------------------------

    public function test_categories_crud_et_unicite(): void
    {
        $id = $this->avec($this->magasinier)->postJson('/api/v1/categories', ['nom' => 'Boissons'])->assertCreated()->json('data.id');

        $this->avec($this->magasinier)->postJson('/api/v1/categories', ['nom' => 'Boissons'])
            ->assertUnprocessable()->assertJsonValidationErrors('nom');

        $this->avec($this->magasinier)->putJson("/api/v1/categories/$id", ['nom' => 'Boissons fraîches'])->assertOk();
        $this->avec($this->vendeur)->getJson('/api/v1/categories')->assertOk()->assertJsonPath('data.0.nom', 'Boissons fraîches');
        $this->avec($this->vendeur)->postJson('/api/v1/categories', ['nom' => 'X'])->assertForbidden();

        $p = $this->creerProduit(['categorie_id' => $id]);
        $this->avec($this->magasinier)->deleteJson("/api/v1/categories/$id")->assertOk();
        $this->avec($this->magasinier)->getJson("/api/v1/produits/{$p['id']}")->assertOk()->assertJsonPath('data.categorie', null);
    }

    // --- Mouvements (STK-03, STK-05, STK-08) ----------------------------------------------------

    public function test_entree_de_stock_met_a_jour_stock_et_prix_d_achat(): void
    {
        $p = $this->creerProduit(['stock_initial' => 2.5]);

        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', [
            'produit_id' => $p['id'], 'quantite' => 10, 'prix_achat' => 11500, 'motif' => 'Livraison Mama Ngo',
        ])->assertCreated()
            ->assertJsonPath('data.stock_apres', 12.5)
            ->assertJsonPath('produit.stock_actuel', 12.5)
            ->assertJsonPath('produit.prix_achat', 11500);
    }

    public function test_entree_refuse_quantite_nulle_ou_negative(): void
    {
        $p = $this->creerProduit();

        foreach ([0, -3, 'abc'] as $q) {
            $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', ['produit_id' => $p['id'], 'quantite' => $q])
                ->assertUnprocessable()->assertJsonValidationErrors('quantite');
        }
        $this->assertEquals(0, Produit::withoutGlobalScopes()->find($p['id'])->stock_actuel);
    }

    public function test_ajustement_exige_un_motif_et_gere_les_decimales(): void
    {
        $p = $this->creerProduit(['stock_initial' => 2.5, 'unite' => 'kg']);

        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', ['produit_id' => $p['id'], 'type' => 'casse', 'quantite' => 0.75])
            ->assertUnprocessable()->assertJsonValidationErrors('motif');

        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', [
            'produit_id' => $p['id'], 'type' => 'casse', 'quantite' => 0.75, 'motif' => 'Sac percé',
        ])->assertCreated()->assertJsonPath('data.quantite', -0.75)->assertJsonPath('produit.stock_actuel', 1.75);
    }

    public function test_impossible_de_sortir_plus_que_le_stock(): void
    {
        $p = $this->creerProduit(['stock_initial' => 3]);

        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', [
            'produit_id' => $p['id'], 'type' => 'casse', 'quantite' => 4, 'motif' => 'Vol',
        ])->assertUnprocessable()->assertJsonValidationErrors('quantite');

        $this->assertEquals(3, Produit::withoutGlobalScopes()->find($p['id'])->stock_actuel);
        $this->assertSame(1, MouvementStock::withoutGlobalScopes()->where('produit_id', $p['id'])->count());
    }

    public function test_inventaire_par_stock_constate(): void
    {
        $p = $this->creerProduit(['stock_initial' => 10]);

        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', [
            'produit_id' => $p['id'], 'type' => 'ajustement', 'stock_constate' => 7, 'motif' => 'Inventaire du samedi',
        ])->assertCreated()->assertJsonPath('data.quantite', -3)->assertJsonPath('produit.stock_actuel', 7);

        // Écart nul : rien à ajuster. Ni écart ni constat, ou les deux : refusé.
        $base = ['produit_id' => $p['id'], 'type' => 'ajustement', 'motif' => 'Inventaire'];
        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', $base + ['stock_constate' => 7])->assertUnprocessable();
        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', $base)->assertUnprocessable();
        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', $base + ['stock_constate' => 5, 'quantite' => 1])->assertUnprocessable();

        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', $base + ['quantite' => 4])
            ->assertCreated()->assertJsonPath('produit.stock_actuel', 11);
    }

    public function test_une_operation_rejouee_avec_le_meme_uuid_n_est_appliquee_qu_une_fois(): void
    {
        $p = $this->creerProduit(['stock_initial' => 1]);
        $uuid = (string) Str::uuid();
        $corps = ['produit_id' => $p['id'], 'quantite' => 5, 'uuid' => $uuid];

        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', $corps)->assertCreated()->assertJsonPath('produit.stock_actuel', 6);
        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', $corps)->assertOk()->assertJsonPath('produit.stock_actuel', 6);

        $this->assertSame(1, MouvementStock::withoutGlobalScopes()->where('uuid', $uuid)->count());
    }

    public function test_historique_filtre_par_produit_et_type(): void
    {
        $a = $this->creerProduit(['nom' => 'A', 'reference' => 'A', 'stock_initial' => 10]);
        $b = $this->creerProduit(['nom' => 'B', 'reference' => 'B', 'stock_initial' => 10]);
        $this->avec($this->magasinier)->postJson('/api/v1/stock/ajustements', ['produit_id' => $a['id'], 'type' => 'casse', 'quantite' => 1, 'motif' => 'Casse'])->assertCreated();

        $this->avec($this->proprio)->getJson('/api/v1/stock/mouvements')->assertJsonCount(3, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/stock/mouvements?produit_id='.$b['id'])->assertJsonCount(1, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/stock/mouvements?type=casse')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.produit', 'A');
        $this->avec($this->proprio)->getJson('/api/v1/stock/mouvements?type=nimporte')->assertUnprocessable();
    }

    // --- Alertes (STK-07) -------------------------------------------------------------------

    public function test_alertes_et_etats_de_stock(): void
    {
        $ok = $this->creerProduit(['nom' => 'Ok', 'reference' => 'O', 'stock_initial' => 50, 'seuil_alerte' => 5]);
        $bas = $this->creerProduit(['nom' => 'Bas', 'reference' => 'B', 'stock_initial' => 5, 'seuil_alerte' => 5]);
        $rupture = $this->creerProduit(['nom' => 'Rupture', 'reference' => 'R', 'stock_initial' => 0, 'seuil_alerte' => 5]);
        $sansSeuil = $this->creerProduit(['nom' => 'SansSeuil', 'reference' => 'S', 'stock_initial' => 1, 'seuil_alerte' => 0]);

        $this->assertSame(['ok', 'bas', 'rupture', 'ok'], [$ok['etat'], $bas['etat'], $rupture['etat'], $sansSeuil['etat']]);

        $this->avec($this->vendeur)->getJson('/api/v1/produits/alertes')->assertOk()
            ->assertJsonPath('ruptures_count', 1)->assertJsonPath('bas_count', 1)
            ->assertJsonPath('ruptures.0.nom', 'Rupture')->assertJsonPath('bas.0.nom', 'Bas');

        $this->avec($this->vendeur)->getJson('/api/v1/produits?etat=alerte')->assertJsonCount(2, 'data');
        $this->avec($this->vendeur)->getJson('/api/v1/produits?etat=bas')->assertJsonCount(1, 'data');
        $this->avec($this->vendeur)->getJson('/api/v1/produits?etat=rupture')->assertJsonCount(1, 'data');
        $this->avec($this->vendeur)->getJson('/api/v1/produits?etat=ok')->assertJsonCount(2, 'data');
    }

    public function test_le_stock_repasse_en_ok_apres_une_entree(): void
    {
        $p = $this->creerProduit(['stock_initial' => 0, 'seuil_alerte' => 5]);
        $this->avec($this->vendeur)->getJson('/api/v1/produits/alertes')->assertJsonPath('ruptures_count', 1);

        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', ['produit_id' => $p['id'], 'quantite' => 20])->assertCreated();

        $this->avec($this->vendeur)->getJson('/api/v1/produits/alertes')
            ->assertJsonPath('ruptures_count', 0)->assertJsonPath('bas_count', 0);
    }

    // --- Isolation multi-tenant (NF-04) -------------------------------------------------------

    public function test_isolation_entre_entreprises(): void
    {
        $a = $this->creerProduit(['stock_initial' => 10]);
        [$tokenB] = $this->inscrire();

        $this->avec($tokenB)->getJson('/api/v1/produits')->assertOk()->assertJsonCount(0, 'data');
        $this->avec($tokenB)->getJson("/api/v1/produits/{$a['id']}")->assertNotFound();
        $this->avec($tokenB)->putJson("/api/v1/produits/{$a['id']}", ['nom' => 'Pirate'])->assertNotFound();
        $this->avec($tokenB)->deleteJson("/api/v1/produits/{$a['id']}")->assertNotFound();
        $this->avec($tokenB)->postJson('/api/v1/stock/entrees', ['produit_id' => $a['id'], 'quantite' => 5])
            ->assertUnprocessable()->assertJsonValidationErrors('produit_id');
        $this->avec($tokenB)->getJson('/api/v1/stock/mouvements?produit_id='.$a['id'])->assertJsonCount(0, 'data');
        $this->avec($tokenB)->getJson('/api/v1/produits/alertes')->assertJsonPath('ruptures_count', 0);

        $catA = $this->avec($this->magasinier)->postJson('/api/v1/categories', ['nom' => 'Privée'])->json('data.id');
        $this->avec($tokenB)->putJson("/api/v1/categories/$catA", ['nom' => 'Volée'])->assertNotFound();
        $this->avec($tokenB)->postJson('/api/v1/produits', ['nom' => 'X', 'prix_vente' => 1, 'categorie_id' => $catA])
            ->assertUnprocessable()->assertJsonValidationErrors('categorie_id');

        $this->assertEquals(10, Produit::withoutGlobalScopes()->find($a['id'])->stock_actuel);
    }
}
