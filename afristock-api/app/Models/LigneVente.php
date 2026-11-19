<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['vente_id', 'produit_id', 'designation', 'unite', 'quantite', 'prix_unitaire', 'prix_achat', 'remise', 'total'])]
class LigneVente extends Model
{
    protected $table = 'lignes_vente';

    public $timestamps = false;

    protected function casts(): array
    {
        return [
            'quantite' => 'float',
            'prix_unitaire' => 'integer',
            'remise' => 'integer',
            'total' => 'integer',
        ];
    }

    public function vente(): BelongsTo
    {
        return $this->belongsTo(Vente::class);
    }

    public function produit(): BelongsTo
    {
        return $this->belongsTo(Produit::class);
    }
}
