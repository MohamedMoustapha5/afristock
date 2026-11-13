<?php

namespace Tests\Feature;

use App\Mail\CodeReinitialisation;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use PhpOffice\PhpSpreadsheet\IOFactory;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class MotDePasseEtLangueTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private const EMAIL = 'mama@example.com';

    private string $proprio;

    private $proprioUser;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
        [$this->proprio, $this->proprioUser] = $this->inscrire(['email' => self::EMAIL, 'nom' => 'Mama Ngo']);
        $this->flushHeaders();
    }

    private function demander(string $identifiant = self::EMAIL)
    {
        $this->app['auth']->forgetGuards();

        return $this->postJson('/api/v1/auth/mot-de-passe-oublie', ['identifiant' => $identifiant]);
    }

    private function codeEnvoye(): string
    {
        $code = null;
        Mail::assertSent(CodeReinitialisation::class, function (CodeReinitialisation $m) use (&$code) {
            $code = $m->code;

            return $m->hasTo(self::EMAIL);
        });

        return $code;
    }

    private function reinitialiser(string $code, string $password = 'nouveau-mdp-1', string $identifiant = self::EMAIL)
    {
        $this->app['auth']->forgetGuards();

        return $this->postJson('/api/v1/auth/reinitialiser-mot-de-passe', [
            'identifiant' => $identifiant, 'code' => $code, 'password' => $password, 'password_confirmation' => $password,
        ]);
    }

    private function seConnecter(string $password)
    {
        $this->app['auth']->forgetGuards();

        return $this->postJson('/api/v1/auth/login', ['identifiant' => self::EMAIL, 'password' => $password]);
    }

    public function test_un_code_est_envoye_par_email_puis_le_mot_de_passe_change(): void
    {
        Mail::fake();
        $this->demander()->assertOk();
        $code = $this->codeEnvoye();
        $this->assertMatchesRegularExpression('/^\d{6}$/', $code);

        $this->reinitialiser($code)->assertOk();

        $this->seConnecter('nouveau-mdp-1')->assertOk();
        $this->seConnecter('secret1234')->assertStatus(401);
    }

    public function test_le_code_n_est_stocke_que_hache_et_ne_sert_qu_une_fois(): void
    {
        Mail::fake();
        $this->demander();
        $code = $this->codeEnvoye();
        $this->assertNotSame($code, DB::table('password_reset_tokens')->value('token'));

        $this->reinitialiser($code)->assertOk();
        $this->reinitialiser($code, 'autre-mdp-12')->assertStatus(422)->assertJsonPath('code', 'code_invalide');
        $this->assertSame(0, DB::table('password_reset_tokens')->count());
    }

    public function test_reponse_identique_pour_un_compte_inconnu_ou_sans_email(): void
    {
        Mail::fake();
        $connu = $this->demander()->assertOk()->json('message');
        $this->demander('inconnu@example.com')->assertOk()->assertJsonPath('message', $connu);

        // Un compte créé avec un téléphone seulement ne reçoit rien (pas de canal d'envoi).
        $this->inscrire(['email' => null, 'telephone' => '699111222', 'entreprise_nom' => 'Autre', 'nom' => 'Tel Seul']);
        $this->demander('699111222')->assertOk()->assertJsonPath('message', $connu);

        Mail::assertSent(CodeReinitialisation::class, 1); // seulement pour le compte connu avec e-mail
    }

    public function test_un_compte_desactive_ne_recoit_pas_de_code(): void
    {
        Mail::fake();
        $this->proprioUser->forceFill(['statut' => 'inactif'])->save();
        $this->demander()->assertOk();
        Mail::assertNothingSent();
    }

    public function test_mauvais_code_puis_destruction_apres_cinq_essais(): void
    {
        Mail::fake();
        $this->demander();
        $code = $this->codeEnvoye();
        $faux = $code === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->reinitialiser($faux)->assertStatus(422)->assertJsonPath('code', 'code_invalide');
        }
        // Même le bon code est désormais refusé : il faut en redemander un.
        $this->reinitialiser($code)->assertStatus(422);
        $this->seConnecter('secret1234')->assertOk();
    }

    public function test_un_code_expire_est_refuse(): void
    {
        Mail::fake();
        $this->demander();
        $code = $this->codeEnvoye();

        $this->travel(16)->minutes();
        $this->reinitialiser($code)->assertStatus(422)->assertJsonPath('code', 'code_invalide');
        $this->seConnecter('secret1234')->assertOk();
    }

    public function test_les_sessions_ouvertes_sont_fermees(): void
    {
        Mail::fake();
        $this->avec($this->proprio)->getJson('/api/v1/auth/me')->assertOk();

        $this->demander();
        $this->reinitialiser($this->codeEnvoye())->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($this->proprio)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_validation_du_nouveau_mot_de_passe(): void
    {
        Mail::fake();
        $this->demander();
        $code = $this->codeEnvoye();

        $this->reinitialiser($code, 'court')->assertStatus(422)->assertJsonValidationErrors('password');
        $this->reinitialiser('abc')->assertStatus(422)->assertJsonValidationErrors('code');
        $this->app['auth']->forgetGuards();
        $this->postJson('/api/v1/auth/reinitialiser-mot-de-passe', [
            'identifiant' => self::EMAIL, 'code' => $code, 'password' => 'nouveau-mdp-1', 'password_confirmation' => 'different-1',
        ])->assertStatus(422)->assertJsonValidationErrors('password');
    }

    public function test_le_mail_est_dans_la_langue_demandee(): void
    {
        Mail::fake();
        $this->app['auth']->forgetGuards();
        $this->withHeaders(['Accept-Language' => 'en'])->postJson('/api/v1/auth/mot-de-passe-oublie', ['identifiant' => self::EMAIL])->assertOk()
            ->assertJsonPath('message', "If an account is linked to this identifier, a reset code has just been sent to its email address.");

        Mail::assertSent(CodeReinitialisation::class, function (CodeReinitialisation $m) {
            $this->assertSame('Your AfriStock reset code', $m->envelope()->subject);
            $this->assertStringContainsString('Hello Mama Ngo,', $m->render());

            return true;
        });
    }

    // --- Langue des réponses ---

    public function test_francais_par_defaut_et_anglais_sur_demande(): void
    {
        $this->app['auth']->forgetGuards();
        $mauvais = ['identifiant' => 'nobody@example.com', 'password' => 'xxxxxxxx'];

        $this->postJson('/api/v1/auth/login', $mauvais)->assertStatus(401)
            ->assertJsonPath('message', 'Identifiants invalides.')->assertHeader('Content-Language', 'fr');

        $this->withHeaders(['Accept-Language' => 'en-US,en;q=0.9'])->postJson('/api/v1/auth/login', $mauvais)->assertStatus(401)
            ->assertJsonPath('message', 'Invalid credentials.')->assertHeader('Content-Language', 'en');

        // Langue non gérée : français.
        $this->withHeaders(['Accept-Language' => 'de'])->postJson('/api/v1/auth/login', $mauvais)
            ->assertJsonPath('message', 'Identifiants invalides.');
    }

    public function test_la_langue_ne_fuit_pas_d_une_requete_a_l_autre(): void
    {
        $this->app['auth']->forgetGuards();
        $mauvais = ['identifiant' => 'nobody@example.com', 'password' => 'xxxxxxxx'];
        $this->withHeaders(['Accept-Language' => 'en'])->postJson('/api/v1/auth/login', $mauvais)->assertJsonPath('message', 'Invalid credentials.');
        $this->flushHeaders();
        $this->postJson('/api/v1/auth/login', $mauvais)->assertJsonPath('message', 'Identifiants invalides.');
    }

    public function test_erreurs_de_validation_dans_la_langue_demandee(): void
    {
        $this->app['auth']->forgetGuards();
        $this->postJson('/api/v1/auth/login', [])->assertStatus(422)
            ->assertJsonPath('errors.identifiant.0', 'Le champ identifiant est obligatoire.');

        $this->withHeaders(['Accept-Language' => 'en'])->postJson('/api/v1/auth/login', [])->assertStatus(422)
            ->assertJsonPath('errors.identifiant.0', 'The identifiant field is required.');
    }

    public function test_les_rapports_exportes_suivent_la_langue(): void
    {
        $this->app['auth']->forgetGuards();
        $r = $this->withToken($this->proprio)->withHeaders(['Accept-Language' => 'en'])->get('/api/v1/rapports/ventes?format=xlsx')->assertOk();
        $fichier = tempnam(sys_get_temp_dir(), 'rap').'.xlsx';
        file_put_contents($fichier, $r->getContent());
        $classeur = IOFactory::load($fichier);
        unlink($fichier);

        $this->assertSame('Sales detail', $classeur->getSheet(0)->getTitle());
        $this->assertSame('Invoice', (string) $classeur->getSheet(0)->getCell('A4')->getValue());
        $this->assertSame('By product', $classeur->getSheet(1)->getTitle());
    }
}
