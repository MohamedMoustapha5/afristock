<?php

namespace Tests\Feature;

use App\Filament\Resources\Entreprises\EntrepriseResource;
use App\Filament\Resources\Entreprises\Pages\ManageEntreprises;
use App\Filament\Resources\PlanAbonnements\Pages\ManagePlanAbonnements;
use App\Filament\Widgets\ApercuPlateforme;
use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\JournalActivite;
use App\Models\PlanAbonnement;
use App\Models\User;
use Filament\Actions\Testing\TestAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class ConsoleAdminTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private User $admin;

    private string $proprio;

    private User $proprioUser;

    private Entreprise $entreprise;

    protected function setUp(): void
    {
        parent::setUp();
        $this->setUpPlans();
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        [$this->proprio, $this->proprioUser] = $this->inscrire(['entreprise_nom' => 'Boutique Mama']);
        $this->entreprise = Entreprise::findOrFail($this->proprioUser->entreprise_id);

        $this->admin = User::create([
            'nom' => 'Équipe AfriStock', 'email' => 'admin@afristock.test', 'password' => 'admin-12345', 'is_platform_admin' => true,
        ]);
    }

    private function enAdmin(): static
    {
        $this->app['auth']->forgetGuards();

        return $this->actingAs($this->admin, 'web');
    }

    private function apiProprio()
    {
        $this->app['auth']->forgetGuards();

        return $this->flushSession()->withToken($this->proprio)->getJson('/api/v1/auth/me');
    }

    // --- Accès ---

    public function test_la_console_exige_une_connexion(): void
    {
        $this->app['auth']->forgetGuards();
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->get('/admin/entreprises')->assertRedirect('/admin/login');
    }

    public function test_connexion_a_la_console_par_le_formulaire(): void
    {
        $this->app['auth']->forgetGuards();
        Livewire::test(\Filament\Auth\Pages\Login::class)
            ->fillForm(['email' => 'admin@afristock.test', 'password' => 'admin-12345'])
            ->call('authenticate')
            ->assertHasNoFormErrors()
            ->assertRedirect();
        $this->assertAuthenticatedAs($this->admin, 'web');
    }

    public function test_le_formulaire_refuse_un_compte_d_entreprise_et_un_mauvais_mot_de_passe(): void
    {
        $this->app['auth']->forgetGuards();
        Livewire::test(\Filament\Auth\Pages\Login::class)
            ->fillForm(['email' => $this->proprioUser->email, 'password' => 'secret1234'])
            ->call('authenticate');
        $this->assertGuest('web');

        Livewire::test(\Filament\Auth\Pages\Login::class)
            ->fillForm(['email' => 'admin@afristock.test', 'password' => 'faux-mot-de-passe'])
            ->call('authenticate')
            ->assertHasFormErrors(['email']);
        $this->assertGuest('web');
    }

    public function test_un_compte_d_entreprise_n_entre_jamais_dans_la_console(): void
    {
        $this->app['auth']->forgetGuards();
        $this->actingAs($this->proprioUser, 'web')->get('/admin/entreprises')->assertForbidden();
        $this->get('/admin')->assertForbidden();
    }

    public function test_un_administrateur_desactive_n_entre_pas(): void
    {
        $this->admin->forceFill(['statut' => 'desactive'])->save();
        $this->enAdmin()->get('/admin')->assertForbidden();
    }

    public function test_l_administrateur_voit_le_tableau_de_bord_et_les_listes(): void
    {
        $this->enAdmin()->get('/admin')->assertOk();
        $this->get('/admin/entreprises')->assertOk()->assertSee('Boutique Mama');
        $this->get('/admin/plan-abonnements')->assertOk()->assertSee('Essai gratuit');
    }

    public function test_un_administrateur_ne_peut_pas_utiliser_l_api_mobile(): void
    {
        $token = $this->admin->createToken('x')->plainTextToken;
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/v1/auth/me')->assertForbidden()->assertJsonPath('code', 'compte_inactif');
    }

    // --- ADM-01 : entreprises ---

    public function test_la_liste_montre_plan_abonnement_et_utilisateurs(): void
    {
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->assertCanSeeTableRecords(Entreprise::all())
            ->assertSee('Essai gratuit')
            ->assertSee('Essai')
            ->assertTableColumnStateSet('utilisateurs', '1 / 2', $this->entreprise);
    }

    public function test_recherche_par_nom(): void
    {
        $this->inscrire(['entreprise_nom' => 'Quincaillerie Douala', 'email' => 'q@example.com']);
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->searchTable('Quincaillerie')
            ->assertCanSeeTableRecords(Entreprise::where('nom', 'Quincaillerie Douala')->get())
            ->assertCanNotSeeTableRecords(Entreprise::where('nom', 'Boutique Mama')->get());
    }

    public function test_suspendre_bloque_aussitot_les_utilisateurs_puis_reactiver_les_libere(): void
    {
        $this->apiProprio()->assertOk();

        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->callAction(TestAction::make('suspendre')->table($this->entreprise))
            ->assertNotified('Entreprise suspendue');
        $this->assertTrue($this->entreprise->fresh()->estSuspendue());

        $this->apiProprio()->assertForbidden()->assertJsonPath('code', 'compte_inactif');

        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->assertActionHidden(TestAction::make('suspendre')->table($this->entreprise))
            ->callAction(TestAction::make('reactiver')->table($this->entreprise))
            ->assertNotified('Entreprise réactivée');

        $this->apiProprio()->assertOk();
    }

    public function test_les_actions_de_la_console_sont_journalisees(): void
    {
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)->callAction(TestAction::make('suspendre')->table($this->entreprise));

        $ligne = JournalActivite::withoutGlobalScopes()->where('action', 'entreprise_suspendue')->first();
        $this->assertSame($this->entreprise->id, $ligne->entreprise_id);
        $this->assertSame($this->admin->id, $ligne->user_id);
        $this->assertTrue($ligne->details['par_administrateur']);
    }

    public function test_une_entreprise_ne_se_supprime_pas_depuis_la_console(): void
    {
        $this->assertFalse(EntrepriseResource::canCreate());
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->assertActionDoesNotExist(TestAction::make('delete')->table($this->entreprise));
    }

    public function test_modifier_les_coordonnees_d_une_entreprise(): void
    {
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->callAction(TestAction::make('edit')->table($this->entreprise), ['nom' => 'Boutique Mama & Fils', 'telephone' => '699000111'])
            ->assertHasNoFormErrors();
        $this->assertSame('Boutique Mama & Fils', $this->entreprise->fresh()->nom);
    }

    // --- ADM-02 : abonnements ---

    public function test_changer_de_plan_et_prolonger_l_abonnement(): void
    {
        $business = PlanAbonnement::where('code', 'business')->first();
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->callAction(TestAction::make('abonnement')->table($this->entreprise), [
                'plan_id' => $business->id, 'statut' => 'actif', 'date_fin' => today()->addMonths(3)->toDateString(), 'mode_paiement' => 'MTN MoMo',
            ])
            ->assertHasNoFormErrors();

        $a = $this->entreprise->fresh()->abonnementCourant();
        $this->assertSame($business->id, $a->plan_id);
        $this->assertSame('actif', $a->statut);
        $this->assertSame('MTN MoMo', $a->mode_paiement);
        $this->assertSame(1, Abonnement::where('entreprise_id', $this->entreprise->id)->count(), 'on modifie l\'abonnement en cours, sans en créer un autre');
    }

    public function test_les_limites_du_plan_s_appliquent_aussitot(): void
    {
        $starter = PlanAbonnement::where('code', 'starter')->first();   // 1 utilisateur
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)->callAction(TestAction::make('abonnement')->table($this->entreprise), [
            'plan_id' => $starter->id, 'statut' => 'actif', 'date_fin' => today()->addMonth()->toDateString(),
        ]);

        $this->app['auth']->forgetGuards();
        $this->withToken($this->proprio)->postJson('/api/v1/employes', [
            'nom' => 'Awa', 'email' => 'awa@example.com', 'password' => 'secret1234', 'role' => 'vendeur',
        ])->assertUnprocessable()->assertJsonPath('code', 'limite_plan');
    }

    public function test_un_abonnement_expire_bloque_l_acces(): void
    {
        $plan = PlanAbonnement::where('code', 'pro')->first();
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)->callAction(TestAction::make('abonnement')->table($this->entreprise), [
            'plan_id' => $plan->id, 'statut' => 'actif', 'date_fin' => today()->subDay()->toDateString(),
        ]);

        $this->apiProprio()->assertForbidden();
    }

    public function test_la_date_de_fin_est_obligatoire(): void
    {
        $plan = PlanAbonnement::where('code', 'pro')->first();
        $this->enAdmin();
        Livewire::test(ManageEntreprises::class)
            ->callAction(TestAction::make('abonnement')->table($this->entreprise), ['plan_id' => $plan->id, 'statut' => 'actif', 'date_fin' => null])
            ->assertHasFormErrors(['date_fin' => 'required']);
    }

    // --- Plans (ADM-02) et essai (ADM-03) ---

    public function test_creer_un_plan_avec_limites_illimitees(): void
    {
        $this->enAdmin();
        Livewire::test(ManagePlanAbonnements::class)
            ->callAction('create', ['code' => 'gold', 'nom' => 'Gold', 'prix_mensuel' => 25000, 'max_utilisateurs' => null, 'max_produits' => 5000, 'actif' => true])
            ->assertHasNoFormErrors();

        $p = PlanAbonnement::where('code', 'gold')->first();
        $this->assertNull($p->max_utilisateurs);
        $this->assertSame(5000, $p->max_produits);
        $this->assertSame(25000, $p->prix_mensuel);
    }

    public function test_le_code_d_un_plan_est_unique_et_non_modifiable(): void
    {
        $this->enAdmin();
        Livewire::test(ManagePlanAbonnements::class)
            ->callAction('create', ['code' => 'pro', 'nom' => 'Doublon', 'prix_mensuel' => 0])
            ->assertHasFormErrors(['code' => 'unique']);

        $pro = PlanAbonnement::where('code', 'pro')->first();
        Livewire::test(ManagePlanAbonnements::class)
            ->callAction(TestAction::make('edit')->table($pro), ['code' => 'autre', 'nom' => 'Pro Plus', 'prix_mensuel' => 10000]);
        $pro->refresh();
        $this->assertSame('pro', $pro->code);
        $this->assertSame('Pro Plus', $pro->nom);
    }

    public function test_le_plan_d_essai_et_les_plans_utilises_ne_se_suppriment_pas(): void
    {
        $this->enAdmin();
        $essai = PlanAbonnement::where('code', 'essai')->first();   // utilisé par l'inscription
        $business = PlanAbonnement::where('code', 'business')->first();   // inutilisé

        Livewire::test(ManagePlanAbonnements::class)
            ->assertActionHidden(TestAction::make('delete')->table($essai))
            ->assertActionVisible(TestAction::make('delete')->table($business))
            ->callAction(TestAction::make('delete')->table($business));
        $this->assertNull(PlanAbonnement::where('code', 'business')->first());
    }

    public function test_la_duree_de_l_essai_gratuit_est_reglable(): void
    {
        $essai = PlanAbonnement::where('code', 'essai')->first();
        $this->enAdmin();
        Livewire::test(ManagePlanAbonnements::class)
            ->callAction(TestAction::make('edit')->table($essai), ['nom' => 'Essai gratuit', 'prix_mensuel' => 0, 'duree_essai_jours' => 30, 'max_utilisateurs' => 2, 'max_produits' => 50])
            ->assertHasNoFormErrors();

        $this->app['auth']->forgetGuards();
        [, $nouvelle] = $this->inscrire(['entreprise_nom' => 'Nouvelle', 'email' => 'nouvelle@example.com']);
        $a = Abonnement::where('entreprise_id', $nouvelle->entreprise_id)->first();
        $this->assertSame(today()->addDays(30)->toDateString(), $a->date_fin->toDateString());
    }

    // --- Tableau de bord et administrateurs ---

    public function test_le_tableau_de_bord_compte_les_entreprises(): void
    {
        $this->inscrire(['entreprise_nom' => 'Deux', 'email' => 'deux@example.com']);
        $this->entreprise->update(['statut' => 'suspendue']);
        $this->enAdmin();

        Livewire::test(ApercuPlateforme::class)->assertSee('Entreprises actives')->assertSee('1 suspendue(s)')->assertSee('2 en essai gratuit');
    }

    public function test_commande_de_creation_d_administrateur(): void
    {
        $this->artisan('afristock:creer-admin', ['email' => 'Nouveau@AfriStock.test', 'nom' => 'Nouveau', '--password' => 'motdepasse1'])->assertSuccessful();
        $u = User::where('email', 'nouveau@afristock.test')->first();
        $this->assertTrue($u->is_platform_admin);
        $this->assertNull($u->entreprise_id);

        $this->artisan('afristock:creer-admin', ['email' => 'x@afristock.test', 'nom' => 'X', '--password' => 'court'])->assertFailed();
        $this->artisan('afristock:creer-admin', ['email' => $this->proprioUser->email, 'nom' => 'X', '--password' => 'motdepasse1'])->assertFailed();
        $this->assertFalse($this->proprioUser->fresh()->is_platform_admin);
    }

    public function test_onglets_et_statut_affiche(): void
    {
        $this->inscrire(['entreprise_nom' => 'Boulangerie Retard', 'email' => 'r@example.com']);
        $retard = Entreprise::where('nom', 'Boulangerie Retard')->first();
        $retard->abonnementCourant()->update(['statut' => 'en_retard']);
        Entreprise::where('id', $this->entreprise->id)->update(['statut' => 'suspendue']);
        $this->enAdmin();

        Livewire::test(ManageEntreprises::class)
            ->assertTableColumnStateSet('statut_affiche', 'En retard', $retard)
            ->assertTableColumnStateSet('statut_affiche', 'Suspendu', $this->entreprise)
            ->set('activeTab', 'suspendues')
            ->assertCanSeeTableRecords(Entreprise::where('id', $this->entreprise->id)->get())
            ->assertCanNotSeeTableRecords(Entreprise::where('id', $retard->id)->get())
            ->set('activeTab', 'essai')
            ->assertCanNotSeeTableRecords(Entreprise::where('id', $retard->id)->get());
    }

    public function test_plans_et_statistiques_s_affichent_pour_l_administrateur(): void
    {
        $this->enAdmin()->get('/admin/plans')->assertOk()->assertSee('Plans et abonnements')->assertSee('Modifier le plan');
        $this->enAdmin()->get('/admin/statistiques')->assertOk()->assertSee('Fonctions les plus utilisées');
    }

    public function test_modifier_un_plan_depuis_l_ecran_plans(): void
    {
        $this->enAdmin();
        $plan = PlanAbonnement::where('code', 'pro')->firstOrFail();
        Livewire::test(\App\Filament\Pages\PlansEtAbonnements::class)
            ->callAction('modifierPlan', ['prix_mensuel' => 25000, 'nom' => 'Pro', 'max_utilisateurs' => 5, 'max_produits' => 2000, 'actif' => true], ['plan' => $plan->id])
            ->assertHasNoActionErrors();
        $this->assertSame(25000, (int) $plan->fresh()->prix_mensuel);
    }
}
