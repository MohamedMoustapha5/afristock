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
}
