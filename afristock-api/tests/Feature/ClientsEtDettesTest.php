<?php

namespace Tests\Feature;

use App\Models\Client;
use App\Models\Dette;
use App\Models\MouvementStock;
use App\Models\Produit;
use App\Models\Remboursement;
use App\Models\Vente;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class ClientsEtDettesTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $vendeur2;

    private string $comptable;

    private string $magasinier;

    private $proprioUser;

    private Produit $riz; // 10 000 FCFA, stock 100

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

        $this->riz = $this->produit($this->proprioUser->entreprise_id, 'Riz 25kg', 10000, 100);
    }

    private function produit(int $entrepriseId, string $nom, int $prix, float $stock): Produit
    {
        $this->app['auth']->forgetGuards();
        $this->app['auth']->shouldUse('web');
        $p = Produit::create(['entreprise_id' => $entrepriseId, 'nom' => $nom, 'prix_vente' => $prix, 'prix_achat' => 5000, 'unite' => 'sac']);
        app(StockService::class)->enregistrer($p->id, MouvementStock::ENTREE, $stock, null, 'Stock initial');

        return $p;
    }

    private function client(string $nom = 'Chantier Bonabéri', ?string $token = null): int
    {
        return $this->avec($token ?? $this->vendeur)->postJson('/api/v1/clients', ['nom' => $nom, 'telephone' => '699 00 11 22'])
            ->assertCreated()->json('data.id');
    }

    /** Vend `$sacs` sacs de riz (10 000 chacun) au client, en payant `$paye` : le reste devient une dette. */
    private function vendreAcredit(int $client, int $sacs, int $paye = 0, ?string $token = null): array
    {
        $corps = ['client_id' => $client, 'lignes' => [['produit_id' => $this->riz->id, 'quantite' => $sacs]]];
        if ($paye > 0) {
            $corps['paiements'] = [['mode' => 'especes', 'montant' => $paye]];
        }

        return $this->avec($token ?? $this->vendeur)->postJson('/api/v1/ventes', $corps)->assertCreated()->json('data');
    }

    private function rembourser(int $client, int $montant, array $extra = [], ?string $token = null, int $attendu = 201)
    {
        return $this->avec($token ?? $this->vendeur)->postJson("/api/v1/clients/$client/remboursements", $extra + ['montant' => $montant, 'mode' => 'especes'])
            ->assertStatus($attendu);
    }

    private function solde(int $client): int
    {
        return Client::withoutGlobalScopes()->find($client)->solde_dette;
    }

    /** Invariant : le solde du client est toujours la somme des restes à payer de ses dettes ouvertes. */
    private function verifierCoherence(int $client): void
    {
        $somme = (int) Dette::withoutGlobalScopes()->where('client_id', $client)->where('statut', 'ouverte')->sum('reste_a_payer');
        $this->assertSame($somme, $this->solde($client), 'Le solde du client ne correspond plus à ses dettes ouvertes.');
    }

    // --- Fiche client (CLI-01) -----------------------------------------------------------------

    public function test_creation_modification_et_validation_d_un_client(): void
    {
        $id = $this->client();
        $this->assertDatabaseHas('clients', ['id' => $id, 'telephone' => '699001122']);

        $this->avec($this->vendeur)->putJson("/api/v1/clients/$id", ['nom' => 'Chantier Akwa', 'telephone' => '6 77 00 00 01', 'adresse' => 'Rue Joss'])
            ->assertOk()->assertJsonPath('data.nom', 'Chantier Akwa')->assertJsonPath('data.telephone', '677000001')->assertJsonPath('data.adresse', 'Rue Joss');

        $this->avec($this->vendeur)->putJson("/api/v1/clients/$id", ['nom' => ''])->assertUnprocessable()->assertJsonValidationErrors('nom');
        $this->avec($this->vendeur)->postJson('/api/v1/clients', [])->assertUnprocessable();
    }

    public function test_droits_sur_les_clients(): void
    {
        $id = $this->client();

        $this->avec($this->comptable)->getJson("/api/v1/clients/$id")->assertOk();
        $this->avec($this->comptable)->putJson("/api/v1/clients/$id", ['nom' => 'X'])->assertForbidden();
        $this->avec($this->comptable)->postJson('/api/v1/clients', ['nom' => 'X'])->assertForbidden();

        $this->avec($this->magasinier)->getJson('/api/v1/clients')->assertForbidden();
        $this->avec($this->magasinier)->getJson("/api/v1/clients/$id")->assertForbidden();
        $this->avec($this->magasinier)->getJson('/api/v1/dettes')->assertForbidden();
    }

    public function test_liste_recherche_filtre_debiteurs_et_pagination(): void
    {
        $mama = $this->client('Mama Ngo');
        $paul = $this->client('Boutique Paul');
        $this->client('Sans dette');
        $this->vendreAcredit($mama, 1);        // doit 10 000
        $this->vendreAcredit($paul, 3);        // doit 30 000

        $this->avec($this->vendeur)->getJson('/api/v1/clients')->assertOk()->assertJsonCount(3, 'data')->assertJsonPath('meta.total', 3);
        $this->avec($this->vendeur)->getJson('/api/v1/clients?q=mama')->assertJsonCount(1, 'data')->assertJsonPath('data.0.nom', 'Mama Ngo');

        // Débiteurs : seulement ceux qui doivent, le plus gros solde en premier.
        $r = $this->avec($this->vendeur)->getJson('/api/v1/clients?debiteurs=1')->assertJsonCount(2, 'data');
        $this->assertSame(['Boutique Paul', 'Mama Ngo'], $r->json('data.*.nom'));
        $this->assertSame([30000, 10000], $r->json('data.*.solde_dette'));

        $this->avec($this->vendeur)->getJson('/api/v1/clients?per_page=2')->assertJsonCount(2, 'data')->assertJsonPath('meta.last_page', 2);
        $this->avec($this->vendeur)->getJson('/api/v1/clients?per_page=0')->assertUnprocessable();
    }

    public function test_fiche_avec_statistiques_dettes_et_remboursements(): void
    {
        $id = $this->client();
        $v1 = $this->vendreAcredit($id, 2, 5000);   // dette 15 000
        $this->vendreAcredit($id, 1);                // dette 10 000
        $annulee = $this->vendreAcredit($id, 1, 10000); // soldée comptant puis annulée
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/{$annulee['id']}/annuler", ['motif' => 'Erreur'])->assertOk();
        $this->rembourser($id, 4000);

        $r = $this->avec($this->comptable)->getJson("/api/v1/clients/$id")->assertOk()
            ->assertJsonPath('data.solde_dette', 21000)
            ->assertJsonPath('data.nombre_ventes', 2)          // la vente annulée n'est pas comptée
            ->assertJsonPath('data.total_achats', 30000)       // 20 000 + 10 000
            ->assertJsonCount(2, 'data.dettes')
            ->assertJsonCount(1, 'data.remboursements');

        $this->assertSame($v1['numero'], $r->json('data.dettes.0.numero'));
        $this->assertSame(11000, $r->json('data.dettes.0.reste_a_payer')); // 15 000 − 4 000 (la plus ancienne d'abord)
        $this->assertSame(4000, $r->json('data.remboursements.0.montant'));
        $this->assertNotNull($r->json('data.derniere_vente'));
    }

    // --- Historique des achats (CLI-02) --------------------------------------------------------

    public function test_historique_complet_visible_par_tout_vendeur_annulees_incluses(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 1, 0, $this->vendeur);
        $this->vendreAcredit($id, 2, 0, $this->vendeur2);
        $annulee = $this->vendreAcredit($id, 1, 0, $this->vendeur2);
        $this->avec($this->vendeur2)->postJson("/api/v1/ventes/{$annulee['id']}/annuler", ['motif' => 'Doublon'])->assertOk();

        // Contrairement à la liste des ventes (limitée à ses propres ventes), l'historique du client est complet.
        $this->avec($this->vendeur)->getJson('/api/v1/ventes')->assertJsonCount(1, 'data');
        $r = $this->avec($this->vendeur)->getJson("/api/v1/clients/$id/ventes")->assertOk()->assertJsonCount(3, 'data');
        $this->assertContains('annulee', $r->json('data.*.statut'));
        $this->assertSame($r->json('data.0.date') >= $r->json('data.2.date'), true); // plus récentes d'abord
    }

    // --- Remboursements (CLI-04) ---------------------------------------------------------------

    public function test_remboursement_total_solde_la_dette_la_vente_et_le_client(): void
    {
        $id = $this->client();
        $vente = $this->vendreAcredit($id, 2, 5000);   // reste 15 000

        $this->rembourser($id, 15000, ['mode' => 'mtn_momo', 'reference' => 'MP-9988'])
            ->assertJsonPath('data.montant', 15000)
            ->assertJsonPath('data.mode', 'mtn_momo')
            ->assertJsonPath('data.reference', 'MP-9988')
            ->assertJsonPath('data.client.solde_dette', 0)
            ->assertJsonPath('data.repartition.0.numero', $vente['numero'])
            ->assertJsonPath('data.repartition.0.soldee', true);

        $dette = Dette::withoutGlobalScopes()->sole();
        $this->assertSame(0, $dette->reste_a_payer);
        $this->assertSame('soldee', $dette->statut);

        $v = Vente::withoutGlobalScopes()->find($vente['id']);
        $this->assertSame(20000, $v->montant_paye);
        $this->assertSame('soldee', $v->statut);
        $this->assertSame(0, $v->resteAPayer());

        $this->avec($this->vendeur)->getJson("/api/v1/ventes/{$vente['id']}")->assertJsonPath('data.reste_a_payer', 0)->assertJsonPath('data.statut', 'soldee');
        $this->verifierCoherence($id);
    }

    public function test_remboursement_partiel(): void
    {
        $id = $this->client();
        $vente = $this->vendreAcredit($id, 3);          // impayée, dette 30 000

        $this->rembourser($id, 12000)->assertJsonPath('data.client.solde_dette', 18000)->assertJsonPath('data.repartition.0.soldee', false);

        $this->assertSame(18000, Dette::withoutGlobalScopes()->sole()->reste_a_payer);
        $this->assertSame('ouverte', Dette::withoutGlobalScopes()->sole()->statut);
        $v = Vente::withoutGlobalScopes()->find($vente['id']);
        $this->assertSame(12000, $v->montant_paye);
        $this->assertSame('partiellement_payee', $v->statut);   // passée d'impayée à partielle
        $this->verifierCoherence($id);

        $this->rembourser($id, 18000)->assertJsonPath('data.client.solde_dette', 0);
        $this->assertSame('soldee', Vente::withoutGlobalScopes()->find($vente['id'])->statut);
        $this->verifierCoherence($id);
    }

    public function test_un_paiement_est_reparti_de_la_dette_la_plus_ancienne_a_la_plus_recente(): void
    {
        $id = $this->client();
        $ancienne = $this->vendreAcredit($id, 1);   // 10 000
        $recente = $this->vendreAcredit($id, 2);    // 20 000

        $r = $this->rembourser($id, 15000);
        $r->assertJsonCount(2, 'data.repartition')
            ->assertJsonPath('data.repartition.0.numero', $ancienne['numero'])
            ->assertJsonPath('data.repartition.0.montant', 10000)
            ->assertJsonPath('data.repartition.0.soldee', true)
            ->assertJsonPath('data.repartition.1.numero', $recente['numero'])
            ->assertJsonPath('data.repartition.1.montant', 5000)
            ->assertJsonPath('data.repartition.1.reste_a_payer', 15000)
            ->assertJsonPath('data.repartition.1.soldee', false)
            ->assertJsonPath('data.client.solde_dette', 15000);

        $this->assertSame('soldee', Vente::withoutGlobalScopes()->find($ancienne['id'])->statut);
        $this->assertSame('partiellement_payee', Vente::withoutGlobalScopes()->find($recente['id'])->statut);
        $this->verifierCoherence($id);

        // Deux lignes en base mais une seule opération dans l'historique du client.
        $this->assertSame(2, Remboursement::withoutGlobalScopes()->count());
        $this->avec($this->vendeur)->getJson("/api/v1/clients/$id/remboursements")->assertJsonCount(1, 'data')->assertJsonPath('data.0.montant', 15000);
    }

    public function test_montants_invalides_refuses_sans_rien_modifier(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 1);   // doit 10 000

        $this->rembourser($id, 10001, [], null, 422)->assertJsonValidationErrors('montant');   // plus que la dette
        $this->rembourser($id, 0, [], null, 422)->assertJsonValidationErrors('montant');
        $this->rembourser($id, -5, [], null, 422)->assertJsonValidationErrors('montant');
        $this->rembourser($id, 100, ['mode' => 'cheque'], null, 422)->assertJsonValidationErrors('mode');
        $this->avec($this->vendeur)->postJson("/api/v1/clients/$id/remboursements", ['mode' => 'especes'])->assertUnprocessable()->assertJsonValidationErrors('montant');

        $this->assertSame(10000, $this->solde($id));
        $this->assertSame(0, Remboursement::withoutGlobalScopes()->count());
        $this->verifierCoherence($id);
    }

    public function test_client_sans_dette_ne_peut_rien_rembourser(): void
    {
        $id = $this->client();
        $this->rembourser($id, 500, [], null, 422)->assertJsonValidationErrors('montant');
    }

    public function test_un_remboursement_rejoue_avec_le_meme_uuid_n_est_applique_qu_une_fois(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 2);   // 20 000
        $corps = ['uuid' => (string) Str::uuid()];

        $this->rembourser($id, 5000, $corps)->assertJsonPath('data.client.solde_dette', 15000);
        $this->rembourser($id, 5000, $corps, null, 200)->assertJsonPath('data.client.solde_dette', 15000);

        $this->assertSame(15000, $this->solde($id));
        $this->assertSame(1, Remboursement::withoutGlobalScopes()->count());
    }

    public function test_droits_sur_les_remboursements(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 3);   // 30 000

        $this->rembourser($id, 1000, [], $this->comptable);     // le comptable suit les créances
        $this->rembourser($id, 1000, [], $this->vendeur);
        $this->rembourser($id, 1000, [], $this->proprio);
        $this->rembourser($id, 1000, [], $this->magasinier, 403);
        $this->assertSame(27000, $this->solde($id));
    }

    // --- Annulation après remboursement ----------------------------------------------------------

    public function test_annuler_une_vente_deja_en_partie_remboursee(): void
    {
        $id = $this->client();
        $vente = $this->vendreAcredit($id, 2);      // dette 20 000
        $autre = $this->vendreAcredit($id, 1);      // dette 10 000
        $this->rembourser($id, 8000);                // règle 8 000 de la plus ancienne

        $this->avec($this->vendeur)->postJson("/api/v1/ventes/{$vente['id']}/annuler", ['motif' => 'Retour de marchandise'])->assertOk();

        // La dette de la vente annulée disparaît (reste 12 000 retirés du solde), l'autre dette est intacte.
        $this->assertSame(10000, $this->solde($id));
        $this->assertSame('annulee', Dette::withoutGlobalScopes()->where('vente_id', $vente['id'])->sole()->statut);
        $this->assertSame('ouverte', Dette::withoutGlobalScopes()->where('vente_id', $autre['id'])->sole()->statut);
        $this->verifierCoherence($id);

        // L'argent déjà versé reste tracé, mais n'est plus compté dans les encaissements d'une vente annulée.
        $this->assertSame(1, Remboursement::withoutGlobalScopes()->count());
        $this->avec($this->proprio)->getJson('/api/v1/ventes/encaissements')->assertJsonPath('total', 0);
    }

    // --- Encaissements (VEN-06 + CLI-04) -------------------------------------------------------

    public function test_les_remboursements_comptent_dans_les_encaissements(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 2, 5000, $this->vendeur);   // 5 000 encaissés à la vente (espèces)
        $this->rembourser($id, 6000, ['mode' => 'orange_money'], $this->vendeur);
        $this->rembourser($id, 3000, ['mode' => 'especes'], $this->comptable);

        $r = $this->avec($this->proprio)->getJson('/api/v1/ventes/encaissements')->assertOk()
            ->assertJsonPath('total', 14000)
            ->assertJsonPath('dont_remboursements', 9000);

        $modes = collect($r->json('par_mode'))->pluck('montant', 'mode');
        $this->assertSame(8000, $modes['especes']);          // 5 000 vente + 3 000 remboursement
        $this->assertSame(6000, $modes['orange_money']);

        $vendeurs = collect($r->json('par_vendeur'))->pluck('montant', 'vendeur');
        $this->assertSame(11000, $vendeurs['Vendeur Test']);   // 5 000 + 6 000
        $this->assertSame(3000, $vendeurs['Comptable Test']);

        // Un vendeur ne voit que ce qu'il a lui-même encaissé.
        $this->avec($this->vendeur)->getJson('/api/v1/ventes/encaissements')->assertJsonPath('total', 11000)->assertJsonPath('dont_remboursements', 6000);
        $this->avec($this->vendeur2)->getJson('/api/v1/ventes/encaissements')->assertJsonPath('total', 0);
    }

    // --- Dettes (CLI-03) -----------------------------------------------------------------------

    public function test_liste_et_resume_des_dettes(): void
    {
        $mama = $this->client('Mama Ngo');
        $paul = $this->client('Boutique Paul');
        $this->vendreAcredit($mama, 1);
        $this->vendreAcredit($paul, 2);
        $this->vendreAcredit($paul, 1, 4000);   // reste 6 000

        $this->avec($this->comptable)->getJson('/api/v1/dettes/resume')->assertOk()
            ->assertJsonPath('total_du', 36000)->assertJsonPath('nombre_debiteurs', 2)->assertJsonPath('nombre_dettes', 3);

        $liste = $this->avec($this->comptable)->getJson('/api/v1/dettes')->assertJsonCount(3, 'data')->assertJsonPath('meta.total', 3);
        $this->assertSame('Mama Ngo', $liste->json('data.0.client.nom'));    // la plus ancienne d'abord
        $this->avec($this->comptable)->getJson("/api/v1/dettes?client_id=$paul")->assertJsonCount(2, 'data');

        // Une dette soldée sort de la liste et du résumé.
        $this->rembourser($mama, 10000);
        $this->avec($this->comptable)->getJson('/api/v1/dettes/resume')->assertJsonPath('total_du', 26000)->assertJsonPath('nombre_debiteurs', 1);
    }

    // --- Isolation ---------------------------------------------------------------------------------

    public function test_isolation_entre_entreprises(): void
    {
        $id = $this->client();
        $this->vendreAcredit($id, 2);
        [$tokenB] = $this->inscrire();

        $this->avec($tokenB)->getJson('/api/v1/clients')->assertJsonCount(0, 'data');
        $this->avec($tokenB)->getJson("/api/v1/clients/$id")->assertNotFound();
        $this->avec($tokenB)->getJson("/api/v1/clients/$id/ventes")->assertNotFound();
        $this->avec($tokenB)->getJson("/api/v1/clients/$id/remboursements")->assertNotFound();
        $this->avec($tokenB)->putJson("/api/v1/clients/$id", ['nom' => 'Pirate'])->assertNotFound();
        $this->avec($tokenB)->postJson("/api/v1/clients/$id/remboursements", ['montant' => 1000, 'mode' => 'especes'])->assertNotFound();
        $this->avec($tokenB)->getJson('/api/v1/dettes')->assertJsonCount(0, 'data');
        $this->avec($tokenB)->getJson('/api/v1/dettes/resume')->assertJsonPath('total_du', 0);

        $this->assertSame(20000, $this->solde($id));
        $this->assertSame(0, Remboursement::withoutGlobalScopes()->count());
    }

    // --- Cohérence sur une suite d'opérations --------------------------------------------------

    public function test_le_solde_reste_coherent_apres_une_suite_d_operations(): void
    {
        $id = $this->client();
        $a = $this->vendreAcredit($id, 3);
        $b = $this->vendreAcredit($id, 2, 7000);
        $this->verifierCoherence($id);

        $this->rembourser($id, 12000);
        $this->verifierCoherence($id);

        $c = $this->vendreAcredit($id, 1);
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/{$b['id']}/annuler", ['motif' => 'Erreur'])->assertOk();
        $this->verifierCoherence($id);

        $this->rembourser($id, 5000);
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/{$a['id']}/annuler", ['motif' => 'Retour'])->assertOk();
        $this->verifierCoherence($id);

        $reste = $this->solde($id);
        $this->rembourser($id, $reste);
        $this->assertSame(0, $this->solde($id));
        $this->verifierCoherence($id);
        $this->assertSame('soldee', Vente::withoutGlobalScopes()->find($c['id'])->statut);
    }
}
