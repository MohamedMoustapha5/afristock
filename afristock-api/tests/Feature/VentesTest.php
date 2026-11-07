<?php

namespace Tests\Feature;

use App\Models\Client;
use App\Models\Dette;
use App\Models\MouvementStock;
use App\Models\Produit;
use App\Models\Vente;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class VentesTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $vendeur2;

    private string $comptable;

    private string $magasinier;

    private $proprioUser;

    private Produit $riz;      // 13 500 FCFA / sac, stock 20

    private Produit $sucre;    // 800 FCFA / kg, stock 10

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

        $this->riz = $this->produit($this->proprioUser->entreprise_id, 'Riz 25kg', 13500, 20, 'sac');
        $this->sucre = $this->produit($this->proprioUser->entreprise_id, 'Sucre', 800, 10, 'kg');
    }

    private function produit(int $entrepriseId, string $nom, int $prix, float $stock, string $unite = 'pièce'): Produit
    {
        // Hors requête : aucun utilisateur courant, donc aucun filtre d'entreprise (Sanctum change la garde par défaut).
        $this->app['auth']->forgetGuards();
        $this->app['auth']->shouldUse('web');
        $p = Produit::create(['entreprise_id' => $entrepriseId, 'nom' => $nom, 'prix_vente' => $prix, 'prix_achat' => (int) ($prix * 0.8), 'unite' => $unite, 'seuil_alerte' => 2]);
        if ($stock > 0) {
            app(StockService::class)->enregistrer($p->id, MouvementStock::ENTREE, $stock, null, 'Stock initial');
        }

        return $p;
    }

    private function stock(Produit $p): float
    {
        return (float) Produit::withoutGlobalScopes()->find($p->id)->stock_actuel;
    }

    private function vendre(array $corps, ?string $token = null, int $attendu = 201): \Illuminate\Testing\TestResponse
    {
        return $this->avec($token ?? $this->vendeur)->postJson('/api/v1/ventes', $corps)->assertStatus($attendu);
    }

    private function client(string $nom = 'Chantier Bonabéri'): int
    {
        return $this->avec($this->vendeur)->postJson('/api/v1/clients', ['nom' => $nom, 'telephone' => '699 00 11 22'])
            ->assertCreated()->json('data.id');
    }

    // --- Enregistrement d'une vente (VEN-01, VEN-02, STK-04) ---------------------------------------

    public function test_vente_payee_en_especes_deduit_le_stock_et_calcule_la_tva_incluse(): void
    {
        $r = $this->vendre([
            'lignes' => [
                ['produit_id' => $this->riz->id, 'quantite' => 2, 'remise' => 500],
                ['produit_id' => $this->sucre->id, 'quantite' => 2.5],
            ],
            'paiements' => [['mode' => 'especes', 'montant' => 28500]],
        ]);

        // 2 × 13 500 − 500 = 26 500 ; 2,5 kg × 800 = 2 000 ; total TTC 28 500.
        $r->assertJsonPath('data.numero', 'FAC-00001')
            ->assertJsonPath('data.sous_total', 28500)
            ->assertJsonPath('data.total', 28500)
            ->assertJsonPath('data.taux_tva', 19.25)
            ->assertJsonPath('data.tva', 4601)         // 28 500 × 19,25 / 119,25 = 4 600,63 → 4 601
            ->assertJsonPath('data.total_ht', 23899)
            ->assertJsonPath('data.montant_paye', 28500)
            ->assertJsonPath('data.reste_a_payer', 0)
            ->assertJsonPath('data.statut', 'soldee')
            ->assertJsonPath('data.lignes.0.total', 26500)
            ->assertJsonPath('data.lignes.1.quantite', 2.5)
            ->assertJsonPath('data.vendeur', 'Vendeur Test');

        $this->assertSame(18.0, $this->stock($this->riz));
        $this->assertSame(7.5, $this->stock($this->sucre));

        $mouvement = MouvementStock::withoutGlobalScopes()->where('produit_id', $this->riz->id)->where('type', 'sortie_vente')->sole();
        $this->assertEquals(-2, $mouvement->quantite);
        $this->assertSame('Vente FAC-00001', $mouvement->motif);
    }

    public function test_les_numeros_de_facture_se_suivent(): void
    {
        $corps = ['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]];

        $this->vendre($corps)->assertJsonPath('data.numero', 'FAC-00001');
        $this->vendre($corps, $this->vendeur2)->assertJsonPath('data.numero', 'FAC-00002');
        $this->vendre($corps)->assertJsonPath('data.numero', 'FAC-00003');
    }

    public function test_remise_globale_et_plusieurs_modes_de_paiement(): void
    {
        $this->vendre([
            'remise' => 1000,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
            'paiements' => [
                ['mode' => 'mtn_momo', 'montant' => 10000, 'reference' => 'MP1234'],
                ['mode' => 'especes', 'montant' => 2500],
            ],
        ])->assertJsonPath('data.sous_total', 13500)
            ->assertJsonPath('data.remise', 1000)
            ->assertJsonPath('data.total', 12500)
            ->assertJsonPath('data.statut', 'soldee')
            ->assertJsonPath('data.paiements.0.libelle', 'MTN MoMo')
            ->assertJsonPath('data.paiements.0.reference', 'MP1234');
    }

    public function test_le_prix_est_fige_dans_la_vente(): void
    {
        $id = $this->vendre([
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
            'paiements' => [['mode' => 'especes', 'montant' => 13500]],
        ])->json('data.id');

        $this->riz->update(['prix_vente' => 15000, 'nom' => 'Riz parfumé']);

        $this->avec($this->vendeur)->getJson("/api/v1/ventes/$id")
            ->assertJsonPath('data.lignes.0.prix_unitaire', 13500)
            ->assertJsonPath('data.lignes.0.designation', 'Riz 25kg')
            ->assertJsonPath('data.total', 13500);
    }

    // --- Crédit et dettes (VEN-03) ------------------------------------------------------------------

    public function test_paiement_partiel_cree_une_dette_au_nom_du_client(): void
    {
        $client = $this->client();

        $this->vendre([
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 2]],
            'paiements' => [['mode' => 'especes', 'montant' => 10000]],
        ])->assertJsonPath('data.statut', 'partiellement_payee')
            ->assertJsonPath('data.reste_a_payer', 17000)
            ->assertJsonPath('data.client.nom', 'Chantier Bonabéri');

        $dette = Dette::withoutGlobalScopes()->sole();
        $this->assertSame(17000, $dette->montant_initial);
        $this->assertSame(17000, $dette->reste_a_payer);
        $this->assertSame('ouverte', $dette->statut);
        $this->assertSame(17000, Client::withoutGlobalScopes()->find($client)->solde_dette);
    }

    public function test_vente_entierement_a_credit(): void
    {
        $client = $this->client();

        $this->vendre([
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
        ])->assertJsonPath('data.statut', 'impayee')->assertJsonPath('data.montant_paye', 0)->assertJsonPath('data.reste_a_payer', 13500);

        $this->assertSame(13500, Client::withoutGlobalScopes()->find($client)->solde_dette);
    }

    public function test_une_vente_a_credit_sans_client_est_refusee_et_rien_n_est_enregistre(): void
    {
        $this->vendre([
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 3]],
            'paiements' => [['mode' => 'especes', 'montant' => 1000]],
        ], null, 422)->assertJsonValidationErrors('client_id');

        $this->assertSame(20.0, $this->stock($this->riz));
        $this->assertSame(0, Vente::withoutGlobalScopes()->count());
        $this->assertSame(0, Dette::withoutGlobalScopes()->count());
    }

    public function test_les_dettes_cumulent_sur_le_solde_du_client(): void
    {
        $client = $this->client();
        foreach ([1, 2] as $qte) {
            $this->vendre(['client_id' => $client, 'lignes' => [['produit_id' => $this->riz->id, 'quantite' => $qte]]]);
        }

        $this->assertSame(13500 + 27000, Client::withoutGlobalScopes()->find($client)->solde_dette);
        $this->avec($this->vendeur)->getJson('/api/v1/clients')->assertJsonPath('data.0.solde_dette', 40500);
    }

    // --- Refus et retour en arrière ----------------------------------------------------------------

    public function test_paiement_superieur_au_total_refuse(): void
    {
        $this->vendre([
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
            'paiements' => [['mode' => 'especes', 'montant' => 14000]],
        ], null, 422)->assertJsonValidationErrors('paiements');

        $this->assertSame(20.0, $this->stock($this->riz));
    }

    public function test_stock_insuffisant_annule_toute_la_vente_et_ne_consomme_pas_de_numero(): void
    {
        // Le sucre est en rupture partielle : la ligne du riz (valide) ne doit pas être enregistrée non plus.
        $this->vendre([
            'lignes' => [
                ['produit_id' => $this->riz->id, 'quantite' => 5],
                ['produit_id' => $this->sucre->id, 'quantite' => 11],
            ],
            'paiements' => [['mode' => 'especes', 'montant' => 1]],
        ], null, 422);

        $this->assertSame(20.0, $this->stock($this->riz));
        $this->assertSame(10.0, $this->stock($this->sucre));
        $this->assertSame(0, Vente::withoutGlobalScopes()->count());
        $this->assertSame(0, MouvementStock::withoutGlobalScopes()->where('type', 'sortie_vente')->count());

        // Le numéro n'a pas été « brûlé » par l'échec.
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]])
            ->assertJsonPath('data.numero', 'FAC-00001');
    }

    public function test_on_peut_vendre_tout_le_stock_mais_pas_un_article_de_plus(): void
    {
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 20]], 'paiements' => [['mode' => 'especes', 'montant' => 270000]]]);
        $this->assertSame(0.0, $this->stock($this->riz));

        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]], null, 422);
    }

    public function test_remise_superieure_au_montant_refusee(): void
    {
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1, 'remise' => 20000]]], null, 422)
            ->assertJsonValidationErrors('lignes');
        $this->vendre(['remise' => 99999, 'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]]], null, 422)
            ->assertJsonValidationErrors('remise');
    }

    public function test_validation_des_champs(): void
    {
        $this->vendre([], null, 422)->assertJsonValidationErrors('lignes');
        $this->vendre(['lignes' => []], null, 422)->assertJsonValidationErrors('lignes');

        foreach ([0, -1, 'abc'] as $q) {
            $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => $q]]], null, 422)
                ->assertJsonValidationErrors('lignes.0.quantite');
        }
        $this->vendre([
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
            'paiements' => [['mode' => 'cheque', 'montant' => 1000]],
        ], null, 422)->assertJsonValidationErrors('paiements.0.mode');
        $this->vendre(['lignes' => [['produit_id' => 99999, 'quantite' => 1]]], null, 422)->assertJsonValidationErrors('lignes.0.produit_id');
    }

    public function test_produit_archive_non_vendable(): void
    {
        $this->riz->update(['actif' => false]);
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]]], null, 422)
            ->assertJsonValidationErrors('lignes.0.produit_id');
    }

    public function test_une_vente_rejouee_avec_le_meme_uuid_n_est_enregistree_qu_une_fois(): void
    {
        $corps = [
            'uuid' => (string) Str::uuid(),
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 2]],
            'paiements' => [['mode' => 'especes', 'montant' => 27000]],
        ];

        $premier = $this->vendre($corps)->json('data.numero');
        $second = $this->vendre($corps, null, 200)->json('data.numero');

        $this->assertSame($premier, $second);
        $this->assertSame(1, Vente::withoutGlobalScopes()->count());
        $this->assertSame(18.0, $this->stock($this->riz));
    }

    // --- Annulation (VEN-05) -----------------------------------------------------------------------

    public function test_annulation_remet_le_stock_et_annule_la_dette(): void
    {
        $client = $this->client();
        $id = $this->vendre([
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 4], ['produit_id' => $this->sucre->id, 'quantite' => 2.5]],
            'paiements' => [['mode' => 'especes', 'montant' => 20000]],
        ])->json('data.id');
        $this->assertSame(16.0, $this->stock($this->riz));

        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Client a changé d\'avis'])
            ->assertOk()
            ->assertJsonPath('data.statut', 'annulee')
            ->assertJsonPath('data.motif_annulation', 'Client a changé d\'avis')
            ->assertJsonPath('data.reste_a_payer', 0);

        $this->assertSame(20.0, $this->stock($this->riz));
        $this->assertSame(10.0, $this->stock($this->sucre));
        $this->assertSame('annulee', Dette::withoutGlobalScopes()->sole()->statut);
        $this->assertSame(0, Dette::withoutGlobalScopes()->sole()->reste_a_payer);
        $this->assertSame(0, Client::withoutGlobalScopes()->find($client)->solde_dette);

        // Traçabilité : un mouvement « retour » par ligne, la vente et ses paiements restent en base.
        $this->assertSame(2, MouvementStock::withoutGlobalScopes()->where('type', 'retour')->count());
        $this->assertSame(1, Vente::withoutGlobalScopes()->where('statut', 'annulee')->count());
        $this->assertSame(1, \App\Models\Paiement::withoutGlobalScopes()->count());
    }

    public function test_une_vente_ne_peut_pas_etre_annulee_deux_fois_ni_sans_motif(): void
    {
        $id = $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]])->json('data.id');

        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", [])->assertUnprocessable()->assertJsonValidationErrors('motif');
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Erreur de saisie'])->assertOk();
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Encore'])->assertUnprocessable()->assertJsonValidationErrors('vente');

        $this->assertSame(20.0, $this->stock($this->riz)); // remis une seule fois
    }

    public function test_un_vendeur_ne_peut_pas_annuler_la_vente_d_un_collegue_mais_le_proprietaire_oui(): void
    {
        $id = $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]])->json('data.id');

        $this->avec($this->vendeur2)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Pas à moi'])->assertNotFound();
        $this->avec($this->proprio)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Validé par la gérante'])->assertOk();
    }

    // --- Droits et visibilité ----------------------------------------------------------------------

    public function test_droits_par_role(): void
    {
        $corps = ['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]];

        $this->vendre($corps, $this->magasinier, 403);
        $this->vendre($corps, $this->comptable, 403);
        $this->avec($this->magasinier)->getJson('/api/v1/ventes')->assertForbidden();

        $id = $this->vendre($corps, $this->vendeur)->json('data.id');
        $this->avec($this->comptable)->getJson("/api/v1/ventes/$id")->assertOk();
        $this->avec($this->comptable)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Tentative'])->assertForbidden();
    }

    public function test_un_vendeur_ne_voit_que_ses_ventes_le_comptable_et_le_proprietaire_voient_tout(): void
    {
        $corps = ['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]];
        $this->vendre($corps, $this->vendeur);
        $this->vendre($corps, $this->vendeur);
        $autre = $this->vendre($corps, $this->vendeur2)->json('data.id');

        $this->avec($this->vendeur)->getJson('/api/v1/ventes')->assertJsonCount(2, 'data');
        $this->avec($this->vendeur2)->getJson('/api/v1/ventes')->assertJsonCount(1, 'data');
        $this->avec($this->comptable)->getJson('/api/v1/ventes')->assertJsonCount(3, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/ventes')->assertJsonCount(3, 'data');

        $this->avec($this->vendeur)->getJson("/api/v1/ventes/$autre")->assertNotFound();
        $this->avec($this->vendeur)->getJson("/api/v1/ventes/$autre/pdf")->assertNotFound();
    }

    public function test_filtres_de_la_liste(): void
    {
        $client = $this->client();
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]]);
        $this->vendre(['client_id' => $client, 'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]]]);
        $annulee = $this->vendre(['lignes' => [['produit_id' => $this->sucre->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 800]]])->json('data.id');
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$annulee/annuler", ['motif' => 'Doublon'])->assertOk();

        $this->avec($this->proprio)->getJson('/api/v1/ventes?statut=impayee')->assertJsonCount(1, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/ventes?statut=annulee')->assertJsonCount(1, 'data');
        $this->avec($this->proprio)->getJson("/api/v1/ventes?client_id=$client")->assertJsonCount(1, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/ventes?q=00002')->assertJsonCount(1, 'data')->assertJsonPath('data.0.numero', 'FAC-00002');
        $this->avec($this->proprio)->getJson('/api/v1/ventes?du='.today()->toDateString().'&au='.today()->toDateString())->assertJsonCount(3, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/ventes?au='.today()->subDay()->toDateString())->assertJsonCount(0, 'data');
        $this->avec($this->proprio)->getJson('/api/v1/ventes?statut=nimporte')->assertUnprocessable();
    }

    // --- Isolation entre entreprises -------------------------------------------------------------

    public function test_isolation_entre_entreprises(): void
    {
        $id = $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]])->json('data.id');
        $clientA = $this->client();

        [$tokenB, $userB] = $this->inscrire();
        $produitB = $this->produit($userB->entreprise_id, 'Farine', 5000, 10);

        $this->avec($tokenB)->getJson('/api/v1/ventes')->assertOk()->assertJsonCount(0, 'data');
        $this->avec($tokenB)->getJson("/api/v1/ventes/$id")->assertNotFound();
        $this->avec($tokenB)->getJson("/api/v1/ventes/$id/pdf")->assertNotFound();
        $this->avec($tokenB)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Pirate'])->assertNotFound();
        $this->avec($tokenB)->getJson('/api/v1/clients')->assertJsonCount(0, 'data');

        // B ne peut vendre ni le produit de A, ni à un client de A.
        $this->avec($tokenB)->postJson('/api/v1/ventes', ['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]]])
            ->assertUnprocessable()->assertJsonValidationErrors('lignes.0.produit_id');
        $this->avec($tokenB)->postJson('/api/v1/ventes', ['client_id' => $clientA, 'lignes' => [['produit_id' => $produitB->id, 'quantite' => 1]]])
            ->assertUnprocessable()->assertJsonValidationErrors('client_id');

        // Chaque entreprise a sa propre numérotation.
        $this->avec($tokenB)->postJson('/api/v1/ventes', ['lignes' => [['produit_id' => $produitB->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 5000]]])
            ->assertCreated()->assertJsonPath('data.numero', 'FAC-00001');
        $this->assertSame(19.0, $this->stock($this->riz));
    }

    // --- Facture PDF (VEN-04) --------------------------------------------------------------------

    public function test_la_facture_pdf_est_generee(): void
    {
        $this->avec($this->proprio)->putJson('/api/v1/parametres', ['mentions_legales' => 'Merci de votre confiance'])->assertOk();
        $client = $this->client('Société Akwa & Fils');
        $id = $this->vendre([
            'client_id' => $client,
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 2]],
            'paiements' => [['mode' => 'orange_money', 'montant' => 10000]],
        ])->json('data.id');

        $reponse = $this->avec($this->vendeur)->get("/api/v1/ventes/$id/pdf")->assertOk()->assertHeader('Content-Type', 'application/pdf');
        $pdf = $reponse->getContent();

        $this->assertStringStartsWith('%PDF-', $pdf);
        $this->assertGreaterThan(2000, strlen($pdf));
        $this->assertStringContainsString('inline; filename="FAC-00001.pdf"', $reponse->headers->get('Content-Disposition'));
    }

    public function test_la_facture_d_une_vente_annulee_reste_disponible(): void
    {
        $id = $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]])->json('data.id');
        $this->avec($this->vendeur)->postJson("/api/v1/ventes/$id/annuler", ['motif' => 'Erreur'])->assertOk();

        $this->assertStringStartsWith('%PDF-', $this->avec($this->vendeur)->get("/api/v1/ventes/$id/pdf")->assertOk()->getContent());
    }

    // --- Encaissements (VEN-06) ------------------------------------------------------------------

    public function test_encaissements_par_mode_et_par_vendeur_hors_ventes_annulees(): void
    {
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]], $this->vendeur);
        $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'mtn_momo', 'montant' => 10000]], 'client_id' => $this->client()], $this->vendeur2);
        $annulee = $this->vendre(['lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]], 'paiements' => [['mode' => 'especes', 'montant' => 13500]]], $this->vendeur2)->json('data.id');
        $this->avec($this->vendeur2)->postJson("/api/v1/ventes/$annulee/annuler", ['motif' => 'Doublon'])->assertOk();

        $r = $this->avec($this->comptable)->getJson('/api/v1/ventes/encaissements')->assertOk();
        $r->assertJsonPath('total', 23500)->assertJsonPath('du', today()->toDateString());
        $modes = collect($r->json('par_mode'))->pluck('montant', 'mode');
        $this->assertSame(13500, $modes['especes']);
        $this->assertSame(10000, $modes['mtn_momo']);
        $vendeurs = collect($r->json('par_vendeur'))->pluck('montant', 'vendeur');
        $this->assertSame(13500, $vendeurs['Vendeur Test']);
        $this->assertSame(10000, $vendeurs['Awa Vendeuse']);

        // Un vendeur ne voit que ses propres encaissements.
        $this->avec($this->vendeur)->getJson('/api/v1/ventes/encaissements')->assertJsonPath('total', 13500);
        $this->avec($this->comptable)->getJson('/api/v1/ventes/encaissements?du='.today()->addDay()->toDateString())->assertJsonPath('total', 0);
        $this->avec($this->magasinier)->getJson('/api/v1/ventes/encaissements')->assertForbidden();
    }

    // --- Clients (minimum du Sprint 3) -------------------------------------------------------------

    public function test_creation_et_recherche_de_clients(): void
    {
        $this->client('Mama Ngo');
        $this->client('Boutique Paul');

        $this->avec($this->vendeur)->getJson('/api/v1/clients?q=mama')->assertJsonCount(1, 'data')->assertJsonPath('data.0.nom', 'Mama Ngo');
        $this->avec($this->vendeur)->getJson('/api/v1/clients?q=69900')->assertJsonCount(2, 'data'); // recherche par téléphone normalisé
        $this->avec($this->comptable)->getJson('/api/v1/clients')->assertOk()->assertJsonCount(2, 'data');
        $this->avec($this->comptable)->postJson('/api/v1/clients', ['nom' => 'X'])->assertForbidden();
        $this->avec($this->vendeur)->postJson('/api/v1/clients', [])->assertUnprocessable()->assertJsonValidationErrors('nom');
    }
}
