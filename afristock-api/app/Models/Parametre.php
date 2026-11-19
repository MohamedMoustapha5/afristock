<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['entreprise_id', 'taux_tva', 'prefixe_facture', 'modele_facture', 'mentions_legales', 'seuil_alerte_defaut', 'delai_dette_jours'])]
class Parametre extends Model
{
    protected function casts(): array
    {
        return [
            'taux_tva' => 'float',
            'seuil_alerte_defaut' => 'float',
        ];
    }

    /** Délai (en jours) avant qu'une dette soit considérée comme échue, pour l'entreprise de l'utilisateur connecté. */
    public static function delaiDette(): int
    {
        $id = \Illuminate\Support\Facades\Auth::user()?->entreprise_id;

        return (int) (static::query()->where('entreprise_id', $id)->value('delai_dette_jours') ?: 30);
    }
}
