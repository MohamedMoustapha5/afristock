<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\NotificationApp;
use App\Models\Produit;
use App\Models\Vente;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use PhpOffice\PhpSpreadsheet\IOFactory;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

/** Journal d'activité (UTI-05), délai de dette réglable, marges (RAP-05), clôture de caisse (RAP-06). */
class AmeliorationsTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $vendeur2;

    private string $comptable;

    private $proprioUser;

    private Produit $riz;   // achat 11 000, vente 13 500

    private Produit $sucre; // achat 600, vente 800

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();

        [$this->proprio, $this->proprioUser] = $this->inscrire();
        $this->passerAuPlan($this->proprioUser, 'business');
        [$this->vendeur] = $this->creerEmploye($this->proprio, 'vendeur', ['nom' => 'Awa']);
        [$this->vendeur2] = $this->creerEmploye($this->proprio, 'vendeur', ['nom' => 'Biyick']);
        [$this->comptable] = $this->creerEmploye($this->proprio, 'comptable');

        $this->app['auth']->forgetGuards();
        $this->app['auth']->shouldUse('web');
        $e = $this->proprioUser->entreprise_id;
        $this->riz = Produit::create(['entreprise_id' => $e, 'nom' => 'Riz 25kg', 'prix_vente' => 13500, 'prix_achat' => 11000, 'unite' => 'sac', 'seuil_alerte' => 0]);
        $this->sucre = Produit::create(['entreprise_id' => $e, 'nom' => 'Sucre', 'prix_vente' => 800, 'prix_achat' => 600, 'unite' => 'kg', 'seuil_alerte' => 0]);
        foreach ([$this->riz, $this->sucre] as $p) {
            app(StockService::class)->enregistrer($p->id, MouvementStock::ENTREE, 100, null, 'Stock initial');
        }
    }

    private function vendre(string $token, array $lignes, array $paiements, array $extra = []): int
    {
        return $this->avec($token)->postJson('/api/v1/ventes', $extra + [
            'uuid' => (string) Str::uuid(), 'lignes' => $lignes, 'paiements' => $paiements,
        ])->assertCreated()->json('data.id');
    }

    private function appel(string $token, string $url)
    {
        return $this->avec($token)->getJson('/api/v1/'.$url);
    }

    // ───────── Journal d'activité

    public function test_le_journal_liste_les_actions_avec_leur_auteur(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);

        $r = $this->appel($this->proprio, 'journal')->assertOk();
        $actions = collect($r->json('data'))->pluck('action');
        $this->assertTrue($actions->contains('vente_creee'));
        $this->assertTrue($actions->contains('employe_cree'));
        $vente = collect($r->json('data'))->firstWhere('action', 'vente_creee');
        $this->assertSame('Awa', $vente['utilisateur']);
        $this->assertSame('vente', $vente['entite']);
        $this->assertNotNull($vente['date']);
    }

    public function test_le_journal_se_filtre_par_action_et_par_utilisateur(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);
        $this->vendre($this->vendeur2, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);

        $this->assertCount(2, $this->appel($this->proprio, 'journal?action=vente_creee')->json('data'));
        $awa = \App\Models\User::where('nom', 'Awa')->value('id');
        $r = $this->appel($this->proprio, "journal?action=vente_creee&user_id=$awa")->json('data');
        $this->assertCount(1, $r);
        $this->assertSame('Awa', $r[0]['utilisateur']);
    }

    public function test_le_journal_est_reserve_au_proprietaire_et_isole(): void
    {
        $this->appel($this->vendeur, 'journal')->assertForbidden();
        $this->appel($this->comptable, 'journal')->assertForbidden();

        [$tokenB] = $this->inscrire(['entreprise_nom' => 'Autre', 'email' => 'autre@example.com']);
        $actionsB = collect($this->appel($tokenB, 'journal')->json('data'))->pluck('action');
        $this->assertFalse($actionsB->contains('employe_cree'), 'le journal d\'une autre entreprise est invisible');
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->getJson('/api/v1/journal')->assertUnauthorized();
    }

    // ───────── Délai de dette réglable

    public function test_le_delai_de_dette_se_regle_dans_les_parametres(): void
    {
        $this->appel($this->proprio, 'parametres')->assertJsonPath('parametres.delai_dette_jours', 30);
        $this->avec($this->proprio)->putJson('/api/v1/parametres', ['delai_dette_jours' => 10])->assertOk()
            ->assertJsonPath('parametres.delai_dette_jours', 10);

        $this->avec($this->proprio)->putJson('/api/v1/parametres', ['delai_dette_jours' => 0])->assertUnprocessable();
        $this->avec($this->proprio)->putJson('/api/v1/parametres', ['delai_dette_jours' => 400])->assertUnprocessable();
    }

    public function test_les_dettes_echues_suivent_le_delai_de_chaque_entreprise(): void
    {
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Chantier'])->json('data.id');
        $id = $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [], ['client_id' => $client]);
        Vente::withoutGlobalScopes()->where('id', $id)->update(['date' => now()->subDays(15)]);

        $this->artisan('afristock:dettes-echues')->assertSuccessful();
        $this->assertSame(0, NotificationApp::withoutGlobalScopes()->where('type', 'dette_echue')->count(), '15 jours < 30 jours par défaut');

        $this->avec($this->proprio)->putJson('/api/v1/parametres', ['delai_dette_jours' => 10])->assertOk();
        $this->artisan('afristock:dettes-echues')->assertSuccessful();
        $this->assertGreaterThan(0, NotificationApp::withoutGlobalScopes()->where('type', 'dette_echue')->count(), '15 jours > 10 jours');
    }

    // ───────── Marges (RAP-05)

    public function test_marge_par_produit_avec_remise_globale(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 2], ['produit_id' => $this->sucre->id, 'quantite' => 10]], [['mode' => 'especes', 'montant' => 35000]]);
        // riz : 27 000 - achat 22 000 = 5 000 ; sucre : 10 kg = 8 000 - achat 6 000 = 2 000
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 12500]], ['remise' => 1000]);
        // remise globale 1 000 sur 13 500 : CA 12 500, achat 11 000, marge 1 500

        $r = $this->appel($this->comptable, 'rapports/marges')->assertOk();
        $r->assertJsonPath('data.chiffre_affaires', 35000 + 12500)
            ->assertJsonPath('data.cout', 22000 + 6000 + 11000)
            ->assertJsonPath('data.marge', (35000 + 12500) - (22000 + 6000 + 11000))
            ->assertJsonPath('data.par_produit.0.designation', 'Riz 25kg')
            ->assertJsonPath('data.par_produit.0.marge', 5000 + 1500)
            ->assertJsonPath('data.par_produit.0.taux_marge', 16.5);   // 6 500 / 39 500
        $this->assertSame(2000, $r->json('data.par_produit.1.marge'));
    }

    public function test_la_marge_utilise_le_prix_d_achat_du_jour_de_la_vente(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);
        $this->avec($this->proprio)->putJson("/api/v1/produits/{$this->riz->id}", ['prix_achat' => 13000])->assertOk();   // hausse du fournisseur

        $this->appel($this->proprio, 'rapports/marges')->assertJsonPath('data.marge', 2500);   // 13 500 - 11 000, pas 500
    }

    public function test_les_ventes_annulees_sont_exclues_des_marges(): void
    {
        $id = $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 2]], [['mode' => 'especes', 'montant' => 27000]]);
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Erreur de saisie'])->assertOk();

        $this->appel($this->proprio, 'rapports/marges')->assertJsonPath('data.chiffre_affaires', 0)->assertJsonPath('data.marge', 0)->assertJsonPath('data.taux_marge', null);
    }

    public function test_marges_droits_et_export(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 2]], [['mode' => 'especes', 'montant' => 27000]]);
        $this->appel($this->vendeur, 'rapports/marges')->assertForbidden();

        $r = $this->avec($this->comptable)->get('/api/v1/rapports/marges?format=xlsx')->assertOk();
        $fichier = tempnam(sys_get_temp_dir(), 'm').'.xlsx';
        file_put_contents($fichier, $r->getContent());
        $feuille = IOFactory::load($fichier)->getSheet(0);
        unlink($fichier);
        $this->assertSame('Riz 25kg', (string) $feuille->getCell('A5')->getValue());
        $this->assertSame(5000, $feuille->getCell('F5')->getValue());   // marge : un nombre
        $this->assertSame(18.5, $feuille->getCell('G5')->getValue());   // taux

        $pdf = $this->avec($this->comptable)->get('/api/v1/rapports/marges?format=pdf')->assertOk();
        $this->assertStringStartsWith('%PDF-', $pdf->getContent());
    }

    // ───────── Clôture de caisse (RAP-06)

    public function test_cloture_de_caisse_par_mode_et_par_vendeur(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 2]], [['mode' => 'especes', 'montant' => 20000], ['mode' => 'mtn_momo', 'montant' => 7000, 'reference' => 'MP-1']]);
        $this->vendre($this->vendeur2, [['produit_id' => $this->sucre->id, 'quantite' => 5]], [['mode' => 'orange_money', 'montant' => 4000]]);
        $client = $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => 'Chantier'])->json('data.id');
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 3500]], ['client_id' => $client]); // dû 10 000
        $annulee = $this->vendre($this->vendeur2, [['produit_id' => $this->sucre->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 800]]);
        $this->avec($this->vendeur2)->postJson("/api/v1/ventes/$annulee/annuler", ['motif' => 'Erreur'])->assertOk();
        $this->avec($this->proprio)->postJson("/api/v1/clients/$client/remboursements", ['operation_uuid' => (string) Str::uuid(), 'montant' => 2000, 'mode' => 'especes'])->assertSuccessful();

        $r = $this->appel($this->proprio, 'rapports/cloture')->assertOk();
        // espèces : 20 000 + 3 500 + 2 000 (remboursement) ; MoMo 7 000 ; Orange 4 000
        $r->assertJsonPath('data.especes', 25500)
            ->assertJsonPath('data.total_encaisse', 25500 + 7000 + 4000)
            ->assertJsonPath('data.dont_remboursements', 2000)
            ->assertJsonPath('data.nombre_ventes', 3)
            ->assertJsonPath('data.chiffre_affaires', 27000 + 4000 + 13500)
            ->assertJsonPath('data.a_credit', 8000)   // 10 000 dus, moins 2 000 remboursés
            ->assertJsonPath('data.ventes_annulees.nombre', 1)
            ->assertJsonPath('data.ventes_annulees.montant', 800)
            ->assertJsonPath('data.portee', 'entreprise');

        $parVendeur = collect($r->json('data.par_vendeur_mode'))->keyBy('vendeur');
        $this->assertSame(23500, $parVendeur['Awa']['modes']['especes']);
        $this->assertSame(7000, $parVendeur['Awa']['modes']['mtn_momo']);
        $this->assertSame(4000, $parVendeur['Biyick']['modes']['orange_money']);
        $this->assertSame(25500 + 7000 + 4000, (int) collect($r->json('data.par_vendeur_mode'))->sum('total'), 'somme par vendeur = total encaissé');
    }

    public function test_le_vendeur_ne_voit_que_sa_propre_cloture(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);
        $this->vendre($this->vendeur2, [['produit_id' => $this->riz->id, 'quantite' => 2]], [['mode' => 'especes', 'montant' => 27000]]);

        $r = $this->appel($this->vendeur, 'rapports/cloture')->assertOk();
        $r->assertJsonPath('data.portee', 'moi')->assertJsonPath('data.total_encaisse', 13500)->assertJsonPath('data.nombre_ventes', 1);
        $this->assertCount(1, $r->json('data.par_vendeur_mode'));
        $this->appel($this->vendeur2, 'rapports/cloture')->assertJsonPath('data.total_encaisse', 27000);
        $this->appel($this->comptable, 'rapports/cloture')->assertJsonPath('data.total_encaisse', 40500);
    }

    public function test_cloture_periode_et_export(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);
        $hier = today()->subDay()->toDateString();
        $this->appel($this->proprio, "rapports/cloture?du=$hier&au=$hier")->assertJsonPath('data.total_encaisse', 0);
        $this->appel($this->proprio, 'rapports/cloture?du='.today()->subDays(3)->toDateString())->assertJsonPath('data.total_encaisse', 13500);

        // Export : réservé à ceux qui ont le droit d'exporter (pas le vendeur).
        $this->avec($this->vendeur)->get('/api/v1/rapports/cloture?format=pdf')->assertForbidden();
        $pdf = $this->avec($this->proprio)->get('/api/v1/rapports/cloture?format=pdf')->assertOk();
        $this->assertStringStartsWith('%PDF-', $pdf->getContent());
        $this->avec($this->proprio)->get('/api/v1/rapports/cloture?format=xlsx')->assertOk();
    }

    public function test_cloture_en_anglais(): void
    {
        $this->vendre($this->vendeur, [['produit_id' => $this->riz->id, 'quantite' => 1]], [['mode' => 'especes', 'montant' => 13500]]);
        $this->app['auth']->forgetGuards();
        $r = $this->withToken($this->proprio)->withHeaders(['Accept-Language' => 'en'])->get('/api/v1/rapports/cloture?format=xlsx')->assertOk();
        $fichier = tempnam(sys_get_temp_dir(), 'c').'.xlsx';
        file_put_contents($fichier, $r->getContent());
        $classeur = IOFactory::load($fichier);
        unlink($fichier);
        $this->assertSame('Collections by payment', mb_substr($classeur->getSheet(0)->getTitle(), 0, 22));
        $this->assertSame('Cash', (string) $classeur->getSheet(1)->getCell('B4')->getValue());
    }
}
