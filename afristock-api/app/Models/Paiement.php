<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['entreprise_id', 'vente_id', 'mode', 'montant', 'reference', 'date'])]
class Paiement extends Model
{
    use BelongsToEntreprise;

    public const ESPECES = 'especes';
    public const MTN_MOMO = 'mtn_momo';
    public const ORANGE_MONEY = 'orange_money';

    public const MODES = [self::ESPECES, self::MTN_MOMO, self::ORANGE_MONEY];

    /** Libellé affiché (factures, rapports), dans la langue de la requête. */
    public static function libelle(string $mode): string
    {
        return match ($mode) {
            self::ESPECES => __('Espèces'),
            self::MTN_MOMO => 'MTN MoMo',
            self::ORANGE_MONEY => 'Orange Money',
            default => $mode,
        };
    }

    protected function casts(): array
    {
        return ['date' => 'datetime', 'montant' => 'integer'];
    }

    public function vente(): BelongsTo
    {
        return $this->belongsTo(Vente::class);
    }
}
