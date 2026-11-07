<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\NotificationApp;
use App\Models\Produit;
use App\Models\Vente;
use App\Services\NotificationService;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class NotificationsTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $comptable;

    private string $magasinier;

    private $proprioUser;

    private Produit $riz;   // stock 10, seuil 4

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
            'prix_vente' => 13500, 'prix_achat' => 11000, 'unite' => 'sac', 'seuil_alerte' => 4]);
        app(StockService::class)->enregistrer($this->riz->id, MouvementStock::ENTREE, 10, null, 'Stock initial');
    }

    private function vendre(int $quantite, ?int $client = null, ?int $paye = null): int
    {
        return $this->avec($this->vendeur)->postJson('/api/v1/ventes', array_filter([
            'uuid' => (string) Str::uuid(),
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => $quantite]],
            'paiements' => ($paye ?? 1) === 0 ? [] : [['mode' => 'especes', 'montant' => $paye ?? 13500 * $quantite]],
        ], fn ($v) => $v !== null))->assertCreated()->json('data.id');
    }

    private function liste(string $token, string $query = '')
    {
        return $this->avec($token)->getJson('/api/v1/notifications'.$query);
    }

    private function types(string $token): array
    {
        return collect($this->liste($token)->assertOk()->json('data'))->pluck('type')->all();
    }

    public function test_stock_bas_quand_le_seuil_est_franchi(): void
    {
        $this->vendre(5);   // 10 -> 5 : au-dessus du seuil, rien
        $this->assertSame([], $this->types($this->proprio));

        $this->vendre(1);   // 5 -> 4 : franchit le seuil (4)
        $r = $this->liste($this->proprio)->assertJsonPath('non_lues', 1);
        $this->assertSame(['stock_bas'], $this->types($this->proprio));
        $this->assertSame('Riz 25kg', $r->json('data.0.donnees.produit'));
        $this->assertEquals(4, $r->json('data.0.donnees.stock'));
    }

    public function test_rupture_quand_le_dernier_article_est_vendu(): void
    {
        $this->vendre(10);
        $this->assertSame(['rupture'], $this->types($this->proprio));   // une rupture, pas en plus un « stock bas »
    }

    public function test_pas_de_nouvelle_notification_tant_que_le_stock_reste_sous_le_seuil(): void
    {
        $this->vendre(7);   // 3 : stock bas
        $this->vendre(1);   // 2 : toujours bas, pas de doublon
        $this->assertSame(['stock_bas'], $this->types($this->proprio));

        $this->vendre(2);   // 0 : la rupture est nouvelle
        $this->assertEqualsCanonicalizing(['rupture', 'stock_bas'], $this->types($this->proprio));
    }

    public function test_nouvelle_alerte_apres_reapprovisionnement(): void
    {
        $this->vendre(7);
        $this->avec($this->magasinier)->postJson('/api/v1/stock/entrees', ['produit_id' => $this->riz->id, 'quantite' => 20])->assertCreated();
        $this->vendre(20);   // 23 -> 3 : repasse sous le seuil
        $this->assertSame(2, collect($this->types($this->proprio))->filter(fn ($t) => $t === 'stock_bas')->count());
    }

    public function test_seuil_zero_ne_notifie_pas_le_stock_bas(): void
    {
        $this->riz->forceFill(['seuil_alerte' => 0])->save();
        $this->vendre(9);
        $this->assertSame([], $this->types($this->proprio));
        $this->vendre(1);
        $this->assertSame(['rupture'], $this->types($this->proprio));
    }

    public function test_seuls_les_roles_concernes_sont_notifies(): void
    {
        $this->vendre(7);

        $this->assertSame(['stock_bas'], $this->types($this->proprio));
        $this->assertSame(['stock_bas'], $this->types($this->vendeur));
        $this->assertSame(['stock_bas'], $this->types($this->magasinier));
        $this->assertSame([], $this->types($this->comptable));   // pas de droit sur les produits
    }

    public function test_dettes_echues(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Chantier Bonabéri'])->json('data.id');
        $recente = $this->vendre(1, $client, 0);
        $ancienne = $this->vendre(1, $client, 5000);
        Vente::withoutGlobalScopes()->where('id', $ancienne)->update(['date' => now()->subDays(40)]);

        $this->artisan('afristock:dettes-echues')->assertSuccessful();

        foreach ([$this->proprio, $this->comptable, $this->vendeur] as $token) {
            $dettes = collect($this->liste($token)->json('data'))->where('type', 'dette_echue');
            $this->assertCount(1, $dettes, 'une seule dette échue (la récente ne compte pas)');
            $d = $dettes->first()['donnees'];
            $this->assertSame('Chantier Bonabéri', $d['client']);
            $this->assertSame(8500, $d['montant']);
            $this->assertSame(40, $d['jours']);
        }
        $this->assertSame([], collect($this->types($this->magasinier))->reject(fn ($t) => $t === 'stock_bas')->all());
        unset($recente);
    }

    public function test_dettes_echues_sans_doublon_et_sans_dette_soldee(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Mme Ngono'])->json('data.id');
        $id = $this->vendre(1, $client, 0);
        Vente::withoutGlobalScopes()->where('id', $id)->update(['date' => now()->subDays(45)]);

        $this->assertGreaterThan(0, app(NotificationService::class)->dettesEchues());
        $this->assertSame(0, app(NotificationService::class)->dettesEchues());   // deuxième passage : rien de nouveau

        $this->assertSame(1, NotificationApp::withoutGlobalScopes()->where('user_id', $this->proprioUser->id)->where('type', 'dette_echue')->count());
    }

    public function test_une_dette_deja_soldee_n_est_pas_notifiee(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Payeur'])->json('data.id');
        $id = $this->vendre(1, $client, 0);
        Vente::withoutGlobalScopes()->where('id', $id)->update(['date' => now()->subDays(45)]);
        $this->avec($this->proprio)->postJson("/api/v1/clients/$client/remboursements", [
            'operation_uuid' => (string) Str::uuid(), 'montant' => 13500, 'mode' => 'especes',
        ])->assertSuccessful();

        $this->assertSame(0, app(NotificationService::class)->dettesEchues());
    }

    public function test_lecture_compteur_et_tout_marquer_comme_lu(): void
    {
        $this->vendre(7);
        $this->vendre(3);   // rupture
        $this->avec($this->proprio)->getJson('/api/v1/notifications/compteur')->assertJsonPath('non_lues', 2);

        $id = $this->liste($this->proprio)->json('data.1.id');
        $this->avec($this->proprio)->postJson("/api/v1/notifications/$id/lue")->assertOk()->assertJsonPath('non_lues', 1);
        $this->liste($this->proprio, '?non_lues=1')->assertJsonCount(1, 'data');
        $this->assertTrue($this->liste($this->proprio)->json('data.1.lue'));

        $this->avec($this->proprio)->postJson('/api/v1/notifications/lues')->assertOk()->assertJsonPath('non_lues', 0);
        $this->liste($this->proprio, '?non_lues=1')->assertJsonCount(0, 'data');
        $this->liste($this->proprio)->assertJsonCount(2, 'data');
    }

    public function test_chacun_ne_voit_et_ne_modifie_que_les_siennes(): void
    {
        $this->vendre(7);
        $idDuProprio = $this->liste($this->proprio)->json('data.0.id');

        $this->avec($this->vendeur)->postJson("/api/v1/notifications/$idDuProprio/lue")->assertNotFound();
        $this->avec($this->vendeur)->postJson('/api/v1/notifications/lues')->assertOk();
        $this->liste($this->proprio)->assertJsonPath('non_lues', 1);   // la lecture du vendeur n'affecte pas le propriétaire
    }

    public function test_isolation_entre_entreprises(): void
    {
        $this->vendre(7);
        [$tokenB] = $this->inscrire(['entreprise_nom' => 'Autre', 'email' => 'autre@example.com']);
        $this->liste($tokenB)->assertJsonPath('data', [])->assertJsonPath('non_lues', 0);
        $idDuProprio = $this->liste($this->proprio)->json('data.0.id');
        $this->avec($tokenB)->postJson("/api/v1/notifications/$idDuProprio/lue")->assertNotFound();
    }

    public function test_authentification_requise(): void
    {
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->getJson('/api/v1/notifications')->assertUnauthorized();
    }

    public function test_purge_des_anciennes_notifications(): void
    {
        $this->vendre(7);
        NotificationApp::withoutGlobalScopes()->update(['created_at' => now()->subDays(100)]);
        $this->vendre(3);   // une récente

        $this->artisan('afristock:purger-notifications')->assertSuccessful();
        $this->assertSame(['rupture'], $this->types($this->proprio));
    }
}
