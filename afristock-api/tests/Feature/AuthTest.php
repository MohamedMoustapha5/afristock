<?php

namespace Tests\Feature;

use App\Models\Abonnement;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
    }

    public function test_inscription_cree_entreprise_roles_parametres_et_essai(): void
    {
        [$token, $user] = $this->inscrire(['entreprise_nom' => 'Quincaillerie Bonabéri', 'niu' => 'M1234']);

        $this->assertNotEmpty($token);
        $this->assertSame('proprietaire', $user->role->code);
        $this->assertSame('Quincaillerie Bonabéri', $user->entreprise->nom);
        $this->assertSame('XAF', $user->entreprise->devise);
        $this->assertEquals(19.25, $user->entreprise->parametre->taux_tva);
        $this->assertSame(4, Role::where('entreprise_id', $user->entreprise_id)->count());

        $abonnement = Abonnement::where('entreprise_id', $user->entreprise_id)->sole();
        $this->assertSame('essai', $abonnement->statut);
        $this->assertEquals(14, today()->diffInDays($abonnement->date_fin));
    }

    public function test_inscription_par_telephone_normalise_le_numero(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'entreprise_nom' => 'Boulangerie Akwa', 'nom' => 'Paul',
            'telephone' => '6 77 12-34 56', 'password' => 'secret1234', 'password_confirmation' => 'secret1234',
        ])->assertCreated();

        $this->assertDatabaseHas('users', ['telephone' => '677123456']);

        $this->postJson('/api/v1/auth/login', ['identifiant' => '677 12 34 56', 'password' => 'secret1234'])
            ->assertOk()->assertJsonPath('user.nom', 'Paul');
    }

    public function test_inscription_refuse_doublon_et_donnees_invalides(): void
    {
        $this->inscrire(['email' => 'dup@example.com']);

        $this->postJson('/api/v1/auth/register', [
            'entreprise_nom' => 'X', 'nom' => 'Y', 'email' => 'dup@example.com',
            'password' => 'secret1234', 'password_confirmation' => 'secret1234',
        ])->assertUnprocessable()->assertJsonValidationErrors('email');

        $this->postJson('/api/v1/auth/register', [
            'entreprise_nom' => 'X', 'nom' => 'Y', 'password' => 'court', 'password_confirmation' => 'court',
        ])->assertUnprocessable()->assertJsonValidationErrors(['email', 'telephone', 'password']);
    }

    public function test_connexion_ok_et_mauvais_mot_de_passe(): void
    {
        $this->inscrire(['email' => 'gerant@example.com']);

        $this->postJson('/api/v1/auth/login', ['identifiant' => 'GERANT@example.com', 'password' => 'secret1234'])
            ->assertOk()
            ->assertJsonStructure(['token', 'user' => ['id', 'nom', 'role' => ['permissions']], 'entreprise', 'abonnement'])
            ->assertJsonPath('abonnement.statut', 'essai');

        $this->postJson('/api/v1/auth/login', ['identifiant' => 'gerant@example.com', 'password' => 'faux'])
            ->assertUnauthorized()->assertJsonPath('code', 'identifiants_invalides');

        $this->postJson('/api/v1/auth/login', ['identifiant' => 'inconnu@example.com', 'password' => 'secret1234'])
            ->assertUnauthorized();
    }

    public function test_routes_protegees_exigent_un_jeton_et_logout_le_revoque(): void
    {
        $this->getJson('/api/v1/auth/me')->assertUnauthorized();

        [$token] = $this->inscrire();
        $this->avec($token)->getJson('/api/v1/auth/me')->assertOk();

        $this->avec($token)->postJson('/api/v1/auth/logout')->assertOk();
        $this->avec($token)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_abonnement_expire_bloque_connexion_et_api(): void
    {
        [$token, $user] = $this->inscrire(['email' => 'exp@example.com']);
        $this->expirerAbonnement($user);

        $this->avec($token)->getJson('/api/v1/auth/me')->assertForbidden()->assertJsonPath('code', 'compte_inactif');
        $this->postJson('/api/v1/auth/login', ['identifiant' => 'exp@example.com', 'password' => 'secret1234'])
            ->assertForbidden();
    }

    public function test_entreprise_suspendue_est_bloquee(): void
    {
        [$token, $user] = $this->inscrire();
        $user->entreprise->update(['statut' => 'suspendue']);

        $this->avec($token)->getJson('/api/v1/auth/me')->assertForbidden();
    }

    public function test_le_mot_de_passe_n_est_jamais_expose(): void
    {
        [$token] = $this->inscrire();
        $json = $this->avec($token)->getJson('/api/v1/auth/me')->getContent();

        $this->assertStringNotContainsString('password', $json);
        $this->assertNotSame('secret1234', User::first()->password);
    }

    public function test_inscription_enregistre_le_type_d_activite_et_refuse_une_valeur_inconnue(): void
    {
        $base = ['entreprise_nom' => 'Pain Chaud', 'nom' => 'Awa', 'email' => 'awa@example.com', 'password' => 'secret1234', 'password_confirmation' => 'secret1234'];

        $this->postJson('/api/v1/auth/register', $base + ['type_activite' => 'usine'])->assertStatus(422)->assertJsonValidationErrors('type_activite');

        $this->postJson('/api/v1/auth/register', $base + ['type_activite' => 'boulangerie'])->assertCreated();
        $this->assertDatabaseHas('entreprises', ['nom' => 'Pain Chaud', 'type_activite' => 'boulangerie']);
    }
}
