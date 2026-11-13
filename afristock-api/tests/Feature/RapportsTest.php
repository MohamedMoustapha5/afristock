<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\Produit;
use App\Models\Vente;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use PhpOffice\PhpSpreadsheet\IOFactory;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class RapportsTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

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
        [$this->comptable] = $this->creerEmploye($this->proprio, 'comptable');
        [$this->magasinier] = $this->creerEmploye($this->proprio, 'magasinier');

        $this->app['auth']->forgetGuards();
        $this->app['auth']->shouldUse('web');
        $this->riz = Produit::create(['entreprise_id' => $this->proprioUser->entreprise_id, 'nom' => 'Riz 25kg',
            'prix_vente' => 13500, 'prix_achat' => 11000, 'unite' => 'sac', 'seuil_alerte' => 5]);
        app(StockService::class)->enregistrer($this->riz->id, MouvementStock::ENTREE, 10, null, 'Stock initial');
    }

    private function vendre(string $token, int $quantite, ?int $client = null, ?int $paye = null): int
    {
        return $this->avec($token)->postJson('/api/v1/ventes', array_filter([
            'uuid' => (string) Str::uuid(),
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => $quantite]],
            'paiements' => [['mode' => 'especes', 'montant' => $paye ?? 13500 * $quantite]],
        ], fn ($v) => $v !== null))->assertCreated()->json('data.id');
    }

    private function rapport(string $token, string $url)
    {
        return $this->avec($token)->get('/api/v1/rapports/'.$url);
    }

    public function test_rapport_des_ventes(): void
    {
        $this->vendre($this->vendeur, 1);
        $annulee = $this->vendre($this->vendeur, 3);
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$annulee/annuler", ['motif' => 'Erreur de saisie'])->assertOk();
        $this->vendre($this->proprio, 2);

        $r = $this->rapport($this->comptable, 'ventes')->assertOk();
        $r->assertJsonPath('data.nombre_ventes', 2)
            ->assertJsonPath('data.chiffre_affaires', 40500)
            ->assertJsonPath('data.panier_moyen', 20250)
            ->assertJsonPath('data.ventes_annulees', 1)
            ->assertJsonPath('data.par_produit.0.designation', 'Riz 25kg')
            ->assertJsonPath('data.par_produit.0.chiffre_affaires', 40500);
        $this->assertCount(2, $r->json('data.par_vendeur'));
        $this->assertSame(40500, $r->json('data.par_jour.0.chiffre_affaires'));
    }

    public function test_la_remise_globale_est_repartie_sur_les_produits(): void
    {
        $this->avec($this->vendeur)->postJson('/api/v1/ventes', [
            'uuid' => (string) Str::uuid(), 'remise' => 3000,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 2]],   // 27 000 - 3 000 = 24 000
            'paiements' => [['mode' => 'especes', 'montant' => 24000]],
        ])->assertCreated();

        $r = $this->rapport($this->proprio, 'ventes')->assertOk();
        $r->assertJsonPath('data.chiffre_affaires', 24000)->assertJsonPath('data.par_produit.0.chiffre_affaires', 24000);
        $this->avec($this->proprio)->getJson('/api/v1/dashboard')->assertJsonPath('top_produits.0.chiffre_affaires', 24000);
    }

    public function test_periode_filtre_et_validation(): void
    {
        $ancienne = $this->vendre($this->vendeur, 1);
        Vente::withoutGlobalScopes()->where('id', $ancienne)->update(['date' => now()->subMonths(2)]);
        $this->vendre($this->vendeur, 1);

        $this->rapport($this->proprio, 'ventes')->assertJsonPath('data.nombre_ventes', 1);
        $du = now()->subMonths(3)->toDateString();
        $this->rapport($this->proprio, "ventes?du=$du&au=".today()->toDateString())->assertJsonPath('data.nombre_ventes', 2);
        $this->rapport($this->proprio, 'ventes?du=2026-11-05&au=2026-11-01')->assertStatus(422);
        $this->rapport($this->proprio, 'ventes?du=2020-01-01&au=2026-11-01')->assertStatus(422);
    }

    public function test_rapport_de_stock(): void
    {
        $this->vendre($this->vendeur, 7); // reste 3 : sous le seuil de 5

        $r = $this->rapport($this->proprio, 'stock')->assertOk();
        $r->assertJsonPath('data.produits', 1)->assertJsonPath('data.bas', 1)->assertJsonPath('data.ruptures', 0)
            ->assertJsonPath('data.valeur_achat', 33000)
            ->assertJsonPath('data.valeur_vente', 40500)
            ->assertJsonPath('data.marge_potentielle', 7500)
            ->assertJsonPath('data.produits_detail.0.etat', 'bas');
    }

    public function test_rapport_des_dettes_et_encaissements(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Chantier'])->json('data.id');
        $this->vendre($this->vendeur, 2, $client, 10000);   // dû 17 000
        $this->avec($this->proprio)->postJson("/api/v1/clients/$client/remboursements", [
            'operation_uuid' => (string) Str::uuid(), 'montant' => 5000, 'mode' => 'mtn_momo',
        ])->assertSuccessful();

        $r = $this->rapport($this->comptable, 'dettes')->assertOk();
        $r->assertJsonPath('data.total_du', 12000)
            ->assertJsonPath('data.nombre_debiteurs', 1)
            ->assertJsonPath('data.clients.0.nom', 'Chantier')
            ->assertJsonPath('data.clients.0.anciennete_jours', 0)
            ->assertJsonPath('data.encaissements.total', 15000)
            ->assertJsonPath('data.encaissements.dont_remboursements', 5000);
    }

    public function test_droits(): void
    {
        $this->rapport($this->vendeur, 'ventes')->assertForbidden();
        $this->rapport($this->magasinier, 'stock')->assertForbidden();
        $this->rapport($this->comptable, 'dettes')->assertOk();
    }

    public function test_export_excel_avec_vrais_nombres(): void
    {
        $this->vendre($this->vendeur, 2);

        $r = $this->rapport($this->comptable, 'ventes?format=xlsx')->assertOk();
        $this->assertStringContainsString('spreadsheetml', $r->headers->get('Content-Type'));
        $this->assertStringContainsString('rapport-ventes-', $r->headers->get('Content-Disposition'));

        $fichier = tempnam(sys_get_temp_dir(), 'rap').'.xlsx';
        file_put_contents($fichier, $r->getContent());
        $classeur = IOFactory::load($fichier);
        unlink($fichier);

        $this->assertSame(3, $classeur->getSheetCount());
        $feuille = $classeur->getSheet(0);
        $this->assertSame('Facture', (string) $feuille->getCell('A4')->getValue());
        $this->assertSame('FAC-00001', (string) $feuille->getCell('A5')->getValue());
        $this->assertSame(27000, $feuille->getCell('E5')->getValue());   // un nombre, pas un texte
        $this->assertSame(27000, $feuille->getCell('E6')->getValue());   // ligne de total
    }

    public function test_un_texte_qui_ressemble_a_une_formule_reste_du_texte(): void
    {
        $this->avec($this->proprio)->postJson('/api/v1/clients', ['nom' => '=SOMME(A1:A9)'])->assertCreated();
        $this->vendre($this->proprio, 1, (int) \App\Models\Client::withoutGlobalScopes()->value('id'));

        $r = $this->rapport($this->proprio, 'ventes?format=xlsx')->assertOk();
        $fichier = tempnam(sys_get_temp_dir(), 'rap').'.xlsx';
        file_put_contents($fichier, $r->getContent());
        $cellule = IOFactory::load($fichier)->getSheet(0)->getCell('C5');
        unlink($fichier);

        // Texte (chaîne en ligne), jamais une formule (type « f »).
        $this->assertNotSame('f', $cellule->getDataType());
        $this->assertFalse($cellule->isFormula());
        $this->assertSame('=SOMME(A1:A9)', (string) $cellule->getValue());
    }

    public function test_export_pdf(): void
    {
        $this->vendre($this->vendeur, 1);
        foreach (['ventes', 'stock', 'dettes'] as $rapport) {
            $r = $this->rapport($this->proprio, "$rapport?format=pdf")->assertOk();
            $this->assertStringContainsString('application/pdf', $r->headers->get('Content-Type'));
            $this->assertStringStartsWith('%PDF-', $r->getContent());
        }
    }

    public function test_export_reserve_a_ceux_qui_ont_le_droit(): void
    {
        // Le propriétaire et le comptable exportent ; le rôle « rapports.voir » seul ne suffit pas.
        $this->rapport($this->comptable, 'stock?format=pdf')->assertOk();

        $role = \App\Models\Role::withoutGlobalScopes()->where('entreprise_id', $this->proprioUser->entreprise_id)->where('code', 'comptable')->first();
        $role->update(['permissions' => array_values(array_diff($role->permissions, ['rapports.exporter']))]);

        $this->rapport($this->comptable, 'stock?format=pdf')->assertForbidden();
        $this->rapport($this->comptable, 'stock')->assertOk();
        $this->rapport($this->proprio, 'stock?format=csv')->assertStatus(422);
    }

    public function test_isolation_entre_entreprises(): void
    {
        $this->vendre($this->vendeur, 1);
        [$tokenB] = $this->inscrire(['entreprise_nom' => 'Autre', 'email' => 'autre@example.com']);

        $this->rapport($tokenB, 'ventes')->assertJsonPath('data.nombre_ventes', 0);
        $this->rapport($tokenB, 'stock')->assertJsonPath('data.produits', 0);
        $this->rapport($tokenB, 'dettes')->assertJsonPath('data.total_du', 0);
    }
}
