<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

#[Fillable(['uuid', 'entreprise_id', 'nom', 'telephone', 'adresse'])]
class Client extends Model
{
    use BelongsToEntreprise;

    protected function casts(): array
    {
        return ['solde_dette' => 'integer'];
    }

    protected static function booted(): void
    {
        static::creating(fn (Client $c) => $c->uuid ??= (string) Str::uuid());
    }

    public function ventes(): HasMany
    {
        return $this->hasMany(Vente::class);
    }

    public function dettes(): HasMany
    {
        return $this->hasMany(Dette::class);
    }
}
