<?php

// Messages de validation en français. L'application affiche d'abord les erreurs de ses propres formulaires ;
// ces messages couvrent ce que le serveur refuse en dernier recours.
return [
    'accepted' => 'Le champ :attribute doit être accepté.',
    'array' => 'Le champ :attribute doit être une liste.',
    'between' => [
        'array' => 'Le champ :attribute doit contenir entre :min et :max éléments.',
        'numeric' => 'Le champ :attribute doit être compris entre :min et :max.',
        'string' => 'Le champ :attribute doit contenir entre :min et :max caractères.',
    ],
    'boolean' => 'Le champ :attribute doit être vrai ou faux.',
    'confirmed' => 'La confirmation du champ :attribute ne correspond pas.',
    'date' => "Le champ :attribute n'est pas une date valide.",
    'digits' => 'Le champ :attribute doit contenir :digits chiffres.',
    'email' => 'Le champ :attribute doit être une adresse e-mail valide.',
    'exists' => 'La valeur choisie pour :attribute est invalide.',
    'gt' => [
        'numeric' => 'Le champ :attribute doit être supérieur à :value.',
        'string' => 'Le champ :attribute doit contenir plus de :value caractères.',
    ],
    'in' => 'La valeur choisie pour :attribute est invalide.',
    'integer' => 'Le champ :attribute doit être un nombre entier.',
    'max' => [
        'array' => 'Le champ :attribute ne peut pas contenir plus de :max éléments.',
        'numeric' => 'Le champ :attribute ne peut pas dépasser :max.',
        'string' => 'Le champ :attribute ne peut pas dépasser :max caractères.',
    ],
    'min' => [
        'array' => 'Le champ :attribute doit contenir au moins :min éléments.',
        'numeric' => 'Le champ :attribute doit être au moins :min.',
        'string' => 'Le champ :attribute doit contenir au moins :min caractères.',
    ],
    'numeric' => 'Le champ :attribute doit être un nombre.',
    'required' => 'Le champ :attribute est obligatoire.',
    'required_without' => 'Le champ :attribute est obligatoire quand :values est absent.',
    'string' => 'Le champ :attribute doit être un texte.',
    'unique' => 'La valeur de :attribute est déjà utilisée.',
    'uuid' => 'Le champ :attribute doit être un identifiant valide.',
    'custom' => [],
    'attributes' => [
        'nom' => 'nom',
        'email' => 'e-mail',
        'telephone' => 'téléphone',
        'password' => 'mot de passe',
        'identifiant' => 'identifiant',
        'code' => 'code',
        'montant' => 'montant',
        'quantite' => 'quantité',
        'motif' => 'motif',
        'prix_vente' => 'prix de vente',
        'prix_achat' => 'prix d\'achat',
    ],
];
