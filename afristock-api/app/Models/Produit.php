<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

#[Fillable(['uuid', 'entreprise_id', 'categorie_id', 'reference', 'nom', 'unite', 'prix_achat', 'prix_vente', 'seuil_alerte', 'photo', 'actif'])]
class Produit extends Model
{
    use BelongsToEntreprise;

    protected function casts(): array
    {
        return [
            'prix_achat' => 'integer',
            'prix_vente' => 'integer',
            'stock_actuel' => 'float',
            'seuil_alerte' => 'float',
            'actif' => 'boolean',
        ];
    }

    protected static function booted(): void
    {
        static::creating(fn (Produit $p) => $p->uuid ??= (string) Str::uuid());
    }

    public function categorie(): BelongsTo
    {
        return $this->belongsTo(Categorie::class);
    }

    public function mouvements(): HasMany
    {
        return $this->hasMany(MouvementStock::class);
    }

    public function scopeActifs(Builder $query): Builder
    {
        return $query->where('actif', true);
    }

    public function estEnRupture(): bool
    {
        return $this->stock_actuel <= 0;
    }

    /** Stock bas : sous le seuil, mais pas encore en rupture (seuil 0 = pas d'alerte). */
    public function estSousSeuil(): bool
    {
        return ! $this->estEnRupture() && $this->seuil_alerte > 0 && $this->stock_actuel <= $this->seuil_alerte;
    }

    /** ok | bas | rupture */
    public function etat(): string
    {
        return $this->estEnRupture() ? 'rupture' : ($this->estSousSeuil() ? 'bas' : 'ok');
    }

    public function valeurStock(): int
    {
        return (int) round(max($this->stock_actuel, 0) * $this->prix_achat);
    }
}
