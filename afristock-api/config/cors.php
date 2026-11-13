<?php

// CORS : ne concerne que l'application web (Flutter web) ; les applications mobiles n'en ont pas besoin.
// En production, listez les origines autorisées : CORS_ALLOWED_ORIGINS=https://app.afristock.example
return [
    'paths' => ['api/*'],
    'allowed_methods' => ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    'allowed_origins' => array_filter(array_map('trim', explode(',', env('CORS_ALLOWED_ORIGINS', '*')))),
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['Authorization', 'Content-Type', 'Accept', 'Accept-Language', 'X-Requested-With'],
    'exposed_headers' => ['Content-Language', 'Content-Disposition'],
    'max_age' => 600,
    'supports_credentials' => false,
];
