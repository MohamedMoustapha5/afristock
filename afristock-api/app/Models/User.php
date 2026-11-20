<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Filament\Auth\MultiFactor\App\Contracts\HasAppAuthentication;
use Filament\Auth\MultiFactor\App\Contracts\HasAppAuthenticationRecovery;
use Filament\Models\Contracts\FilamentUser;
use Filament\Models\Contracts\HasName;
use Filament\Panel;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['entreprise_id', 'role_id', 'nom', 'email', 'telephone', 'password', 'statut', 'is_platform_admin'])]
#[Hidden(['password', 'remember_token', 'app_authentication_secret', 'app_authentication_recovery_codes'])]
class User extends Authenticatable implements FilamentUser, HasAppAuthentication, HasAppAuthenticationRecovery, HasName
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /** Reflète les valeurs par défaut de la base : sans cela, un utilisateur tout juste créé n'a pas de `statut`. */
    protected $attributes = ['statut' => 'actif', 'is_platform_admin' => false];

    protected function casts(): array
    {
        return [
            'password' => 'hashed',
            'is_platform_admin' => 'boolean',
            'derniere_connexion' => 'datetime',
            'app_authentication_secret' => 'encrypted',
            'app_authentication_recovery_codes' => 'encrypted:array',
        ];
    }

    public function getAppAuthenticationSecret(): ?string
    {
        return $this->app_authentication_secret;
    }

    public function saveAppAuthenticationSecret(?string $secret): void
    {
        $this->app_authentication_secret = $secret;
        $this->save();
    }

    public function getAppAuthenticationHolderName(): string
    {
        return $this->email ?? $this->nom;
    }

    public function getAppAuthenticationRecoveryCodes(): ?array
    {
        return $this->app_authentication_recovery_codes;
    }

    public function saveAppAuthenticationRecoveryCodes(?array $codes): void
    {
        $this->app_authentication_recovery_codes = $codes;
        $this->save();
    }

    public function entreprise(): BelongsTo
    {
        return $this->belongsTo(Entreprise::class);
    }

    public function role(): BelongsTo
    {
        return $this->belongsTo(Role::class);
    }

    /** La console /admin est réservée à l'équipe AfriStock : jamais aux comptes d'entreprise. */
    public function canAccessPanel(Panel $panel): bool
    {
        return $this->is_platform_admin && $this->estActif();
    }

    /** Nom affiché dans la console (la colonne s'appelle « nom », pas « name »). */
    public function getFilamentName(): string
    {
        return $this->nom;
    }

    public function estActif(): bool
    {
        return $this->statut === 'actif';
    }

    public function aPermission(string $code): bool
    {
        return $this->role?->aPermission($code) ?? false;
    }

    /** Retire les espaces, points et tirets d'un numéro de téléphone saisi librement. */
    public static function normaliserTelephone(?string $telephone): ?string
    {
        if ($telephone === null || trim($telephone) === '') {
            return null;
        }

        return preg_replace('/[\s.\-()]/', '', $telephone);
    }
}
