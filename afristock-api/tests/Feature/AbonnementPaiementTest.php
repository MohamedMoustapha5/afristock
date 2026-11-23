<?php

namespace Tests\Feature;

use App\Filament\Pages\PlansEtAbonnements;
use App\Filament\Resources\Entreprises\Pages\ManageEntreprises;
use App\Mail\RappelAbonnement;
use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\NotificationApp;
use App\Models\ParametrePlateforme;
use App\Models\User;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Livewire\Livewire;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

/** Écran « Abonnement », renouvellement quand l'abonnement a expiré, rappels avant la fin, réglages de la console. */
class AbonnementPaiementTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $token;

    private User $proprio;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
        Mail::fake();
        [$this->token, $this->proprio] = $this->inscrire(['entreprise_nom' => 'Boutique Mama', 'email' => 'mama@example.com']);
    }

    private function configurerPaiement(): void
    {
        ParametrePlateforme::courant()->update([
            'momo_numero' => '677000111', 'momo_titulaire' => 'AfriStock SARL',
            'orange_numero' => '699000222', 'orange_titulaire' => 'AfriStock SARL',
            'whatsapp' => '237677000111', 'instructions' => 'Abonnement prolongé sous 24 h.',
        ]);
    }

    private function finDans(int $jours, string $statut = 'actif'): void
    {
        Abonnement::where('entreprise_id', $this->proprio->entreprise_id)->update(['date_fin' => today()->addDays($jours), 'statut' => $statut]);
    }

    private function rappels(): int
    {
        return NotificationApp::query()->withoutGlobalScopes()->where('type', NotificationApp::ABONNEMENT_FIN)->count();
    }

    public function test_l_ecran_abonnement_donne_l_etat_les_plans_et_la_reference(): void
    {
        $reference = sprintf('AFS-%05d', $this->proprio->entreprise_id);

        $this->avec($this->token)->getJson('/api/v1/abonnement')
            ->assertOk()
            ->assertJsonPath('abonnement.statut', 'essai')
            ->assertJsonPath('abonnement.plan_code', 'essai')
            ->assertJsonPath('abonnement.jours_restants', 14)
            ->assertJsonPath('abonnement.actif', true)
            ->assertJsonCount(3, 'plans')                       // l'essai n'est pas un plan qu'on achète
            ->assertJsonMissing(['code' => 'essai'])
            ->assertJsonPath('paiement.reference', $reference)
            ->assertJsonPath('paiement.entreprise', 'Boutique Mama')
            ->assertJsonPath('paiement.momo', null)             // rien de configuré : l'application le dit
            ->assertJsonPath('paiement.orange', null);

        $this->configurerPaiement();
        $this->avec($this->token)->getJson('/api/v1/abonnement')
            ->assertJsonPath('paiement.momo.numero', '677000111')
            ->assertJsonPath('paiement.orange.titulaire', 'AfriStock SARL')
            ->assertJsonPath('paiement.whatsapp', '237677000111')
            ->assertJsonPath('paiement.instructions', 'Abonnement prolongé sous 24 h.');
    }

    public function test_un_employe_voit_aussi_l_ecran_abonnement(): void
    {
        [$vendeur] = $this->creerEmploye($this->token, 'vendeur');

        $this->avec($vendeur)->getJson('/api/v1/abonnement')->assertOk()->assertJsonStructure(['abonnement', 'plans', 'paiement']);
    }

    public function test_abonnement_expire_la_connexion_explique_comment_payer(): void
    {
        $this->configurerPaiement();
        $this->expirerAbonnement($this->proprio);

        $this->postJson('/api/v1/auth/login', ['identifiant' => 'mama@example.com', 'password' => 'secret1234'])
            ->assertForbidden()
            ->assertJsonPath('code', 'compte_inactif')                // l'application ancienne continue de comprendre
            ->assertJsonPath('motif', 'abonnement_expire')
            ->assertJsonPath('abonnement.abonnement.actif', false)
            ->assertJsonPath('abonnement.abonnement.jours_restants', -1)
            ->assertJsonPath('abonnement.paiement.momo.numero', '677000111')
            ->assertJsonPath('abonnement.paiement.reference', sprintf('AFS-%05d', $this->proprio->entreprise_id))
            ->assertJsonMissingPath('token');
    }

    public function test_abonnement_expire_en_cours_d_utilisation_meme_reponse(): void
    {
        $this->expirerAbonnement($this->proprio);

        $this->avec($this->token)->getJson('/api/v1/abonnement')
            ->assertForbidden()
            ->assertJsonPath('motif', 'abonnement_expire')
            ->assertJsonStructure(['abonnement' => ['plans', 'paiement']]);
    }

    public function test_mauvais_mot_de_passe_ou_compte_suspendu_rien_sur_le_paiement(): void
    {
        $this->expirerAbonnement($this->proprio);
        $this->postJson('/api/v1/auth/login', ['identifiant' => 'mama@example.com', 'password' => 'mauvais'])
            ->assertUnauthorized()->assertJsonMissingPath('abonnement');

        // Suspendue par AfriStock : payer ne suffit pas, il faut nous contacter.
        Entreprise::whereKey($this->proprio->entreprise_id)->update(['statut' => 'suspendue']);
        $this->postJson('/api/v1/auth/login', ['identifiant' => 'mama@example.com', 'password' => 'secret1234'])
            ->assertForbidden()->assertJsonMissingPath('motif')->assertJsonMissingPath('abonnement');
    }

    public function test_rappels_aux_paliers_7_3_1_0_une_seule_fois_chacun(): void
    {
        $this->passerAuPlan($this->proprio, 'pro');
        $this->creerEmploye($this->token, 'vendeur');                     // le vendeur n'est pas prévenu

        $this->finDans(10);
        $this->artisan('afristock:rappels-abonnement')->assertSuccessful();
        $this->assertSame(0, $this->rappels());

        $this->finDans(5);                                                // palier 7
        $this->artisan('afristock:rappels-abonnement');
        $this->artisan('afristock:rappels-abonnement');                   // relancée le même jour : pas de doublon
        $this->assertSame(1, $this->rappels());
        $notification = NotificationApp::query()->withoutGlobalScopes()->where('type', NotificationApp::ABONNEMENT_FIN)->first();
        $this->assertSame($this->proprio->id, $notification->user_id);
        $this->assertSame(['plan' => 'Pro', 'statut' => 'actif', 'date_fin' => today()->addDays(5)->toDateString(), 'jours' => 5], $notification->donnees);
        Mail::assertSent(RappelAbonnement::class, fn (RappelAbonnement $m) => $m->hasTo('mama@example.com') && $m->jours === 5);

        $this->finDans(2);                                                // palier 3
        $this->artisan('afristock:rappels-abonnement');
        $this->finDans(1);                                                // palier 1
        $this->artisan('afristock:rappels-abonnement');
        $this->finDans(0);                                                // dernier jour
        $this->artisan('afristock:rappels-abonnement');
        $this->assertSame(4, $this->rappels());
        Mail::assertSentCount(4);

        $this->finDans(-1);                                               // expiré : il ne peut plus se connecter, plus de rappel
        $this->artisan('afristock:rappels-abonnement');
        $this->assertSame(4, $this->rappels());
    }

    public function test_un_jour_manque_est_rattrape_sans_rafale(): void
    {
        $this->finDans(1, 'essai');   // aucun rappel envoyé avant : un seul (palier 1), pas trois d'un coup
        $this->artisan('afristock:rappels-abonnement');

        $this->assertSame(1, $this->rappels());
    }

    public function test_apres_renouvellement_la_nouvelle_echeance_a_ses_propres_rappels(): void
    {
        $this->finDans(3);
        $this->artisan('afristock:rappels-abonnement');
        $this->finDans(33);                                               // payé : prolongé d'un mois
        $this->artisan('afristock:rappels-abonnement');
        $this->assertSame(1, $this->rappels());

        $this->travelTo(now()->addDays(30));
        $this->artisan('afristock:rappels-abonnement');                   // 3 jours avant la nouvelle date de fin
        $this->assertSame(2, $this->rappels());
    }

    public function test_pas_de_rappel_pour_un_abonnement_resilie_ou_une_entreprise_suspendue(): void
    {
        $this->finDans(2, 'resilie');
        $this->artisan('afristock:rappels-abonnement');

        $this->finDans(2);
        Entreprise::whereKey($this->proprio->entreprise_id)->update(['statut' => 'suspendue']);
        $this->artisan('afristock:rappels-abonnement');

        $this->assertSame(0, $this->rappels());
        Mail::assertNothingSent();
    }

    public function test_sans_email_le_gerant_a_quand_meme_la_notification(): void
    {
        [, $proprio] = $this->inscrire(['entreprise_nom' => 'Boulangerie', 'email' => null, 'telephone' => '690000333']);
        Abonnement::where('entreprise_id', $proprio->entreprise_id)->update(['date_fin' => today()->addDays(3)]);
        $this->finDans(30);

        $this->artisan('afristock:rappels-abonnement');

        $this->assertSame(1, $this->rappels());
        Mail::assertNothingSent();
    }

    public function test_console_enregistre_les_moyens_de_paiement_et_retrouve_une_entreprise_par_sa_reference(): void
    {
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $admin = User::create(['nom' => 'Équipe', 'email' => 'admin@afristock.test', 'password' => 'admin-12345', 'is_platform_admin' => true]);
        $this->app['auth']->forgetGuards();
        $this->actingAs($admin, 'web');

        Livewire::test(PlansEtAbonnements::class)
            ->assertSee('Aucun numéro de paiement')
            ->callAction('moyensPaiement', ['momo_numero' => '677000111', 'momo_titulaire' => 'AfriStock', 'whatsapp' => '237677000111'])
            ->assertHasNoFormErrors();
        $this->assertSame('677000111', ParametrePlateforme::courant()->momo_numero);

        [, $autre] = $this->inscrire(['entreprise_nom' => 'Quincaillerie Douala']);
        $maman = Entreprise::findOrFail($this->proprio->entreprise_id);

        Livewire::test(ManageEntreprises::class)
            ->searchTable($maman->referencePaiement())
            ->assertCanSeeTableRecords([$maman])
            ->assertCanNotSeeTableRecords([Entreprise::findOrFail($autre->entreprise_id)])
            ->searchTable('quincaillerie')
            ->assertCanSeeTableRecords([Entreprise::findOrFail($autre->entreprise_id)]);
    }

    public function test_l_email_de_rappel_contient_les_numeros_et_la_reference(): void
    {
        $this->configurerPaiement();
        $this->finDans(3);
        $entreprise = Entreprise::findOrFail($this->proprio->entreprise_id);
        $abonnement = $entreprise->abonnementCourant()->load('plan');

        $mail = new RappelAbonnement('Mama', $entreprise, $abonnement, 3);
        $html = $mail->render();

        $this->assertSame('Votre abonnement AfriStock se termine dans 3 jours', $mail->envelope()->subject);
        $this->assertStringContainsString('677000111', $html);
        $this->assertStringContainsString('699000222', $html);
        $this->assertStringContainsString($entreprise->referencePaiement(), $html);
        $this->assertStringContainsString('Abonnement prolongé sous 24 h.', $html);

        app()->setLocale('en');
        $this->assertSame('Your AfriStock subscription ends tomorrow', (new RappelAbonnement('Mama', $entreprise, $abonnement, 1))->envelope()->subject);
        $this->assertStringContainsString('To renew', (new RappelAbonnement('Mama', $entreprise, $abonnement, 0))->render());
    }

    public function test_reference_de_paiement_lue_dans_tous_les_formats(): void
    {
        $this->assertSame(42, Entreprise::idDepuisReference('AFS-00042'));
        $this->assertSame(42, Entreprise::idDepuisReference(' afs 42 '));
        $this->assertSame(42, Entreprise::idDepuisReference('42'));
        $this->assertNull(Entreprise::idDepuisReference('Boutique'));
    }
}
