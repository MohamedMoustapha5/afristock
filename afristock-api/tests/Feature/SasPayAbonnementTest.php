<?php

namespace Tests\Feature;

use App\Models\Abonnement;
use App\Models\PaiementAbonnement;
use App\Models\PlanAbonnement;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class SasPayAbonnementTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $token;

    private User $proprietaire;

    private string $session = 'c9a17e2c-4b1a-4f0e-9c3d-2a1b3c4d5e6f';

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
        PlanAbonnement::where('code', 'pro')->update(['prix_mensuel' => 15000]);
        [$this->token, $this->proprietaire] = $this->inscrire();
        config([
            'services.saspay.api_key' => 'sk_test_never-logged',
            'services.saspay.environment' => 'sandbox',
            'services.saspay.base_url' => 'https://sandbox-api.saspay.me/api/v1',
        ]);
    }

    public function test_cree_une_session_avec_le_prix_du_plan_et_verifie_avant_de_renouveler(): void
    {
        $plan = PlanAbonnement::where('code', 'pro')->firstOrFail();
        Http::fake([
            'https://sandbox-api.saspay.me/api/v1/checkout-sessions/' => Http::response([
                'success' => true,
                'data' => [
                    'id' => $this->session,
                    'checkout_url' => 'https://sandbox-checkout.saspay.me/checkout/example',
                    'status' => 'PENDING',
                ],
            ], 201),
            'https://sandbox-api.saspay.me/api/v1/checkout-sessions/*/status/' => Http::response([
                'success' => true,
                'data' => [
                    'id' => $this->session,
                    'status' => 'PAID',
                    'transaction_status' => 'SUCCESS',
                ],
            ]),
        ]);

        $creation = $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])
            ->assertCreated()
            ->assertJsonPath('paiement.checkout_url', 'https://sandbox-checkout.saspay.me/checkout/example');

        $finAvantPaiement = Abonnement::where('entreprise_id', $this->proprietaire->entreprise_id)
            ->value('date_fin');
        $paiementId = $creation->json('paiement.id');
        $this->assertDatabaseHas('paiements_abonnement', [
            'id' => $paiementId,
            'entreprise_id' => $this->proprietaire->entreprise_id,
            'plan_id' => $plan->id,
            'montant' => $plan->prix_mensuel,
            'devise' => 'XAF',
            'statut' => 'en_attente',
        ]);

        Http::assertSent(fn (Request $request) => $request->method() === 'POST'
            && str_ends_with($request->url(), '/checkout-sessions/')
            && $request->hasHeader('Authorization', 'Bearer sk_test_never-logged')
            && is_string($request['amount'])
            && $request['amount'] === number_format($plan->prix_mensuel, 2, '.', '')
            && $request['currency'] === 'XAF'
            && $request['customer_email'] === $this->proprietaire->email
            && ! array_key_exists('customer_phone', $request->data()));

        $this->avec($this->token)->getJson('/api/v1/abonnement/paiements/'.$paiementId)
            ->assertOk()
            ->assertJsonPath('paiement.statut', 'paye');

        $abonnement = Abonnement::where('entreprise_id', $this->proprietaire->entreprise_id)->firstOrFail();
        $this->assertSame($plan->id, $abonnement->plan_id);
        $this->assertSame(
            Carbon::parse($finAvantPaiement)->addMonthNoOverflow()->toDateString(),
            $abonnement->date_fin->toDateString(),
        );
        $this->assertSame('SasPay', $abonnement->mode_paiement);
        $this->assertSame('paye', PaiementAbonnement::findOrFail($paiementId)->statut);

        $this->avec($this->token)->getJson('/api/v1/abonnement/paiements/'.$paiementId)
            ->assertOk()->assertJsonPath('paiement.statut', 'paye');
        Http::assertSentCount(2);
    }

    public function test_accepte_le_domaine_checkout_live_retourne_par_saspay(): void
    {
        config([
            'services.saspay.api_key' => 'sk_live_never-logged',
            'services.saspay.environment' => 'live',
            'services.saspay.base_url' => 'https://api.saspay.me/api/v1',
        ]);
        Http::fake([
            'https://api.saspay.me/api/v1/checkout-sessions/' => Http::response([
                'success' => true,
                'data' => [
                    'id' => $this->session,
                    'checkout_url' => 'https://checkout.saspay.me/checkout/example',
                    'status' => 'PENDING',
                ],
            ], 201),
        ]);

        $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])
            ->assertCreated()
            ->assertJsonPath('paiement.checkout_url', 'https://checkout.saspay.me/checkout/example');

        $this->assertDatabaseHas('paiements_abonnement', [
            'entreprise_id' => $this->proprietaire->entreprise_id,
            'statut' => 'en_attente',
            'saspay_session_id' => $this->session,
        ]);
    }

    public function test_reutilise_un_checkout_en_attente_recent_pour_eviter_une_session_en_doublon(): void
    {
        $plan = PlanAbonnement::where('code', 'pro')->firstOrFail();
        $paiement = PaiementAbonnement::create([
            'id' => (string) \Illuminate\Support\Str::uuid(),
            'entreprise_id' => $this->proprietaire->entreprise_id,
            'plan_id' => $plan->id,
            'montant' => $plan->prix_mensuel,
            'devise' => 'XAF',
            'statut' => 'en_attente',
            'saspay_session_id' => $this->session,
            'checkout_url' => 'https://sandbox-checkout.saspay.me/checkout/example',
        ]);
        Http::fake();

        $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])
            ->assertOk()
            ->assertJsonPath('paiement.id', $paiement->id)
            ->assertJsonPath('paiement.checkout_url', $paiement->checkout_url);

        $this->assertDatabaseCount('paiements_abonnement', 1);
        Http::assertNothingSent();
    }

    public function test_jeton_de_renouvellement_expire_est_limite_au_paiement(): void
    {
        Abonnement::where('entreprise_id', $this->proprietaire->entreprise_id)
            ->update(['date_fin' => today()->subDay()]);

        $reponse = $this->postJson('/api/v1/auth/login', [
            'identifiant' => $this->proprietaire->email,
            'password' => 'secret1234',
        ])->assertForbidden()
            ->assertJsonMissingPath('token')
            ->assertJsonStructure(['jeton_renouvellement']);

        $jeton = $reponse->json('jeton_renouvellement');
        $this->assertIsString($jeton);

        $this->avec($jeton)->getJson('/api/v1/abonnement')->assertOk();
        $this->avec($jeton)->getJson('/api/v1/produits')->assertForbidden()->assertJsonPath('code', 'jeton_limite');

        Http::fake(['*' => Http::response([
            'success' => true,
            'data' => ['id' => $this->session, 'checkout_url' => 'https://sandbox-checkout.saspay.me/checkout/example'],
        ], 201)]);
        $this->avec($jeton)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])->assertCreated();
    }

    public function test_la_tache_planifiee_confirme_aussi_les_paiements_si_l_application_est_fermee(): void
    {
        Http::fake([
            'https://sandbox-api.saspay.me/api/v1/checkout-sessions/' => Http::response([
                'success' => true,
                'data' => [
                    'id' => $this->session,
                    'checkout_url' => 'https://sandbox-checkout.saspay.me/checkout/example',
                ],
            ], 201),
            'https://sandbox-api.saspay.me/api/v1/checkout-sessions/*/status/' => Http::response([
                'success' => true,
                'data' => [
                    'id' => $this->session,
                    'status' => 'PAID',
                    'transaction_status' => 'SUCCESS',
                ],
            ]),
        ]);

        $creation = $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])->assertCreated();
        $id = $creation->json('paiement.id');

        $this->artisan('afristock:verifier-paiements-abonnement')
            ->expectsOutput('1 paiement(s) vérifié(s), 1 confirmé(s).')
            ->assertSuccessful();

        $this->assertDatabaseHas('paiements_abonnement', ['id' => $id, 'statut' => 'paye']);
    }

    public function test_refuse_plan_gratuit_et_checkout_quand_saspay_n_est_pas_configure(): void
    {
        $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'essai'])
            ->assertUnprocessable()->assertJsonPath('code', 'plan_non_payant');

        Http::fake();
        config(['services.saspay.api_key' => null]);
        $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])
            ->assertServiceUnavailable()->assertJsonPath('code', 'paiement_indisponible');
        Http::assertNothingSent();

        config([
            'services.saspay.environment' => 'live',
            'services.saspay.api_key' => 'sk_test_mauvais-environnement',
        ]);
        $this->avec($this->token)->postJson('/api/v1/abonnement/paiements', ['plan' => 'pro'])
            ->assertServiceUnavailable()->assertJsonPath('code', 'paiement_indisponible');
        Http::assertNothingSent();
    }
}
