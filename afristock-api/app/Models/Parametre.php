<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['entreprise_id', 'taux_tva', 'prefixe_facture', 'modele_facture', 'mentions_legales', 'seuil_alerte_defaut'])]
class Parametre extends Model
{
    protected function casts(): array
    {
        return [
            'taux_tva' => 'float',
            'seuil_alerte_defaut' => 'float',
        ];
    }
}
