<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['code', 'nom', 'prix_mensuel', 'max_utilisateurs', 'max_produits', 'duree_essai_jours', 'fonctionnalites', 'actif'])]
class PlanAbonnement extends Model
{
    protected $table = 'plans_abonnement';

    protected function casts(): array
    {
        return ['fonctionnalites' => 'array', 'actif' => 'boolean'];
    }
}
