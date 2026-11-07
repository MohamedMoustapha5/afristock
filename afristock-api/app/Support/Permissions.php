<?php

namespace App\Support;

/**
 * Catalogue des permissions et des rôles système (CDC §3.2, UTI-03).
 * Le Propriétaire possède la permission joker '*'.
 */
class Permissions
{
    public const ALL = '*';

    public const ROLES = [
        'proprietaire' => [
            'nom' => 'Propriétaire',
            'permissions' => [self::ALL],
        ],
        'vendeur' => [
            'nom' => 'Vendeur / Caissier',
            'permissions' => [
                'produits.voir', 'ventes.creer', 'ventes.voir', 'ventes.annuler',
                'clients.voir', 'clients.gerer', 'dettes.gerer',
            ],
        ],
        'magasinier' => [
            'nom' => 'Magasinier',
            'permissions' => ['produits.voir', 'produits.gerer', 'stock.gerer', 'fournisseurs.gerer'],
        ],
        'comptable' => [
            'nom' => 'Comptable',
            'permissions' => ['ventes.voir', 'ventes.voir_toutes', 'clients.voir', 'dettes.gerer', 'rapports.voir', 'rapports.exporter'],
        ],
    ];

    /** Rôles qu'un propriétaire peut attribuer à un employé. */
    public static function rolesAttribuables(): array
    {
        return ['vendeur', 'magasinier', 'comptable'];
    }
}
