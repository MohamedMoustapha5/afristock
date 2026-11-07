<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['uuid', 'entreprise_id', 'produit_id', 'user_id', 'type', 'quantite', 'stock_apres', 'prix_achat', 'motif', 'date'])]
class MouvementStock extends Model
{
    use BelongsToEntreprise;

    public const ENTREE = 'entree';
    public const SORTIE_VENTE = 'sortie_vente';
    public const AJUSTEMENT = 'ajustement';
    public const RETOUR = 'retour';
    public const CASSE = 'casse';

    protected $table = 'mouvements_stock';

    protected function casts(): array
    {
        return [
            'quantite' => 'float',
            'stock_apres' => 'float',
            'date' => 'datetime',
        ];
    }

    public function produit(): BelongsTo
    {
        return $this->belongsTo(Produit::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
