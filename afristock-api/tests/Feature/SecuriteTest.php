<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class SecuriteTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private const PUBLIQUES = [
        'api/v1/ping', 'api/v1/auth/register', 'api/v1/auth/login',
        'api/v1/auth/mot-de-passe-oublie', 'api/v1/auth/reinitialiser-mot-de-passe',
    ];

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
    }

    public function test_toute_route_de_l_api_exige_une_connexion_sauf_la_liste_publique(): void
    {
        $verifiees = 0;

        foreach (Route::getRoutes() as $route) {
            $uri = $route->uri();
            if (! str_starts_with($uri, 'api/v1') || in_array($uri, self::PUBLIQUES, true)) {
                continue;
            }
            $chemin = '/'.preg_replace('/\{[^}]+\}/', '1', $uri);
            foreach (array_diff($route->methods(), ['HEAD']) as $methode) {
                $this->app['auth']->forgetGuards();
                $this->flushHeaders();
                $reponse = $this->json($methode, $chemin);
                $this->assertSame(401, $reponse->getStatusCode(), "$methode $uri doit répondre 401 sans jeton (reçu {$reponse->getStatusCode()})");
                $verifiees++;
            }
        }

        $this->assertGreaterThan(40, $verifiees);
    }

    public function test_en_tetes_de_securite_sur_l_api_et_la_console(): void
    {
        foreach (['/api/v1/ping', '/admin/login'] as $url) {
            $this->get($url)
                ->assertHeader('X-Content-Type-Options', 'nosniff')
                ->assertHeader('X-Frame-Options', 'DENY')
                ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
        }
    }

    public function test_les_reponses_de_l_api_ne_sont_jamais_mises_en_cache(): void
    {
        $this->getJson('/api/v1/ping')->assertHeader('Cache-Control', 'no-store, private');
    }

    public function test_les_essais_de_connexion_sont_limites_par_identifiant(): void
    {
        $faux = ['identifiant' => 'victime@example.com', 'password' => 'mauvais-mdp'];

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/login', $faux)->assertStatus(401);
        }
        $this->postJson('/api/v1/auth/login', $faux)->assertStatus(429)->assertJsonPath('message', 'Trop de tentatives. Réessayez dans une minute.');

        // Un autre identifiant n'est pas bloqué par celui-ci.
        $this->postJson('/api/v1/auth/login', ['identifiant' => 'autre@example.com', 'password' => 'x'])->assertStatus(401);
    }

    public function test_un_jeton_expire_apres_90_jours(): void
    {
        [$token, $proprio] = $this->inscrire();
        $this->passerAuPlan($proprio, 'business');
        \App\Models\Abonnement::where('entreprise_id', $proprio->entreprise_id)->update(['date_fin' => today()->addYears(2)]);

        $this->travel(89)->days();
        $this->avec($token)->getJson('/api/v1/auth/me')->assertOk();

        $this->travel(2)->days();
        $this->avec($token)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_cors_autorise_l_application_web_et_les_en_tetes_necessaires(): void
    {
        $this->options('/api/v1/auth/login', [], [
            'HTTP_ORIGIN' => 'http://localhost:5000',
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'POST',
            'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'authorization,content-type,accept-language',
        ])->assertSuccessful()->assertHeader('Access-Control-Allow-Origin');
    }

    public function test_aucun_mot_de_passe_ni_jeton_dans_les_reponses_de_profil(): void
    {
        [$token] = $this->inscrire();
        $json = $this->avec($token)->getJson('/api/v1/auth/me')->assertOk()->getContent();

        $this->assertStringNotContainsString('password', $json);
        $this->assertStringNotContainsString('remember_token', $json);
    }

    public function test_un_employe_ne_peut_pas_se_donner_des_droits_en_envoyant_des_champs_en_trop(): void
    {
        [$token, $proprio] = $this->inscrire();
        $this->passerAuPlan($proprio, 'business');
        [$vendeur, $user] = $this->creerEmploye($token, 'vendeur');

        $this->avec($vendeur)->putJson('/api/v1/parametres', ['taux_tva' => 0])->assertForbidden();
        $this->avec($vendeur)->postJson('/api/v1/employes', ['nom' => 'X', 'email' => 'x@example.com', 'password' => 'secret1234', 'role' => 'proprietaire'])->assertForbidden();

        // Même le propriétaire ne peut pas créer un second propriétaire ni un administrateur de plateforme.
        $this->avec($token)->postJson('/api/v1/employes', [
            'nom' => 'Pirate', 'email' => 'pirate@example.com', 'password' => 'secret1234', 'role' => 'vendeur', 'is_platform_admin' => true,
        ])->assertCreated();
        $this->assertFalse(\App\Models\User::where('email', 'pirate@example.com')->first()->is_platform_admin);

        $this->avec($token)->postJson('/api/v1/employes', ['nom' => 'Boss', 'email' => 'boss@example.com', 'password' => 'secret1234', 'role' => 'proprietaire'])
            ->assertUnprocessable();
        $this->assertSame($proprio->entreprise_id, $user->entreprise_id);
    }
}
