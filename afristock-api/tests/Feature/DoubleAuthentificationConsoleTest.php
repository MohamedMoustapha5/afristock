<?php

namespace Tests\Feature;

use App\Models\User;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** La console /admin propose la double authentification ; elle est obligatoire en production. */
class DoubleAuthentificationConsoleTest extends TestCase
{
    use RefreshDatabase;

    public function test_le_panneau_propose_l_application_d_authentification_avec_codes_de_secours(): void
    {
        $panel = Filament::getPanel('admin');

        $this->assertTrue($panel->hasMultiFactorAuthentication());
        $this->assertTrue($panel->hasProfile());
        $this->assertCount(1, $panel->getMultiFactorAuthenticationProviders());
    }

    public function test_obligatoire_uniquement_en_production(): void
    {
        $panel = Filament::getPanel('admin');
        $this->assertFalse($panel->isMultiFactorAuthenticationRequired(), 'environnement de test : facultative');

        $this->app['env'] = 'production';
        $this->assertTrue($panel->isMultiFactorAuthenticationRequired());
    }

    public function test_le_secret_et_les_codes_de_secours_sont_chiffres_en_base_et_jamais_exposes(): void
    {
        $admin = User::create(['nom' => 'Admin', 'email' => 'a@afristock.test', 'password' => 'admin-12345', 'is_platform_admin' => true]);
        $admin->saveAppAuthenticationSecret('JBSWY3DPEHPK3PXP');
        $admin->saveAppAuthenticationRecoveryCodes(['abcd-1234', 'efgh-5678']);

        $brut = \DB::table('users')->where('id', $admin->id)->first();
        $this->assertNotSame('JBSWY3DPEHPK3PXP', $brut->app_authentication_secret);
        $this->assertStringNotContainsString('abcd-1234', $brut->app_authentication_recovery_codes);

        $relu = $admin->fresh();
        $this->assertSame('JBSWY3DPEHPK3PXP', $relu->getAppAuthenticationSecret());
        $this->assertSame(['abcd-1234', 'efgh-5678'], $relu->getAppAuthenticationRecoveryCodes());
        $this->assertArrayNotHasKey('app_authentication_secret', $relu->toArray());
        $this->assertArrayNotHasKey('app_authentication_recovery_codes', $relu->toArray());
    }
}
