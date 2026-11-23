<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable(['nom', 'logo', 'adresse', 'telephone', 'niu', 'type_activite', 'devise', 'statut'])]
class Entreprise extends Model
{
    public function parametre(): HasOne
    {
        return $this->hasOne(Parametre::class);
    }

    public function users(): HasMany
    {
        return $this->hasMany(User::class);
    }

    public function roles(): HasMany
    {
        return $this->hasMany(Role::class);
    }

    public function abonnements(): HasMany
    {
        return $this->hasMany(Abonnement::class);
    }

    public function abonnementCourant(): ?Abonnement
    {
        return $this->abonnements()->latest('date_fin')->latest('id')->first();
    }

    public function estSuspendue(): bool
    {
        return $this->statut === 'suspendue';
    }

    /** Référence que l'entreprise indique en payant son abonnement : elle permet de retrouver qui a payé. */
    public function referencePaiement(): string
    {
        return sprintf('AFS-%05d', $this->id);
    }

    /** Inverse de {@see referencePaiement()} : « AFS-00042 », « afs42 » ou « 42 » donnent 42. */
    public static function idDepuisReference(string $saisie): ?int
    {
        return preg_match('/^\s*(?:afs[\s-]*)?0*(\d{1,9})\s*$/i', $saisie, $m) ? (int) $m[1] : null;
    }
}
