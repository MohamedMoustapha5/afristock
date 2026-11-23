<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

/** Réglages de la plateforme (une seule ligne) : numéros auxquels les entreprises paient leur abonnement. */
#[Fillable(['momo_numero', 'momo_titulaire', 'orange_numero', 'orange_titulaire', 'whatsapp', 'instructions'])]
class ParametrePlateforme extends Model
{
    protected $table = 'parametres_plateforme';

    /** La ligne unique, créée vide au premier besoin. */
    public static function courant(): self
    {
        return self::query()->orderBy('id')->first() ?? self::create([]);
    }
}
