<?php

/**
 * Mesure de performance (NF-01) : crée une entreprise « gros volume » dans une base dédiée puis chronomètre
 * les écrans principaux avec le vrai noyau HTTP.
 *
 * Usage (jamais sur la base de travail) :
 *   psql -U postgres -c "CREATE DATABASE afristock_perf"
 *   $env:DB_DATABASE='afristock_perf'; php artisan migrate --force; php artisan db:seed --class=PlanAbonnementSeeder
 *   $env:DB_DATABASE='afristock_perf'; php scripts/perf.php [ventes=20000] [produits=3000]
 */

use App\Models\User;
use App\Services\InscriptionService;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

if (DB::connection()->getDatabaseName() !== 'afristock_perf') {
    fwrite(STDERR, "Refus : DB_DATABASE doit valoir afristock_perf (base actuelle : ".DB::connection()->getDatabaseName().")\n");
    exit(1);
}

$nbVentes = (int) ($argv[1] ?? 20000);
$nbProduits = (int) ($argv[2] ?? 3000);

$proprio = User::where('email', 'perf@example.com')->first();
if (! $proprio) {
    $proprio = app(InscriptionService::class)->creerEntreprise([
        'entreprise_nom' => 'Perf SARL', 'nom' => 'Perf', 'email' => 'perf@example.com', 'password' => 'secret1234',
    ]);
    DB::table('abonnements')->where('entreprise_id', $proprio->entreprise_id)->update([
        'plan_id' => DB::table('plans_abonnement')->where('code', 'business')->value('id'), 'statut' => 'actif', 'date_fin' => now()->addYears(5),
    ]);
}
$e = $proprio->entreprise_id;

if (DB::table('produits')->where('entreprise_id', $e)->count() < $nbProduits) {
    echo "Génération de $nbProduits produits, 800 clients et $nbVentes ventes...\n";
    $t = microtime(true);

    DB::table('categories')->insert(array_map(fn ($i) => ['entreprise_id' => $e, 'nom' => "Catégorie $i", 'created_at' => now(), 'updated_at' => now()], range(1, 20)));
    $cats = DB::table('categories')->where('entreprise_id', $e)->pluck('id')->all();

    $lignes = [];
    for ($i = 1; $i <= $nbProduits; $i++) {
        $lignes[] = [
            'uuid' => (string) Str::uuid(), 'entreprise_id' => $e, 'categorie_id' => $cats[array_rand($cats)], 'reference' => "REF-$i",
            'nom' => "Produit numéro $i", 'unite' => 'pièce', 'prix_achat' => rand(300, 9000), 'prix_vente' => rand(500, 15000),
            'stock_actuel' => rand(0, 80), 'seuil_alerte' => 10, 'actif' => true, 'created_at' => now(), 'updated_at' => now(),
        ];
    }
    foreach (array_chunk($lignes, 500) as $lot) {
        DB::table('produits')->insert($lot);
    }
    $produits = DB::table('produits')->where('entreprise_id', $e)->get(['id', 'nom', 'prix_vente'])->all();

    $clients = [];
    for ($i = 1; $i <= 800; $i++) {
        $clients[] = ['uuid' => (string) Str::uuid(), 'entreprise_id' => $e, 'nom' => "Client $i", 'telephone' => '67'.rand(1000000, 9999999), 'created_at' => now(), 'updated_at' => now()];
    }
    DB::table('clients')->insert($clients);
    $idsClients = DB::table('clients')->where('entreprise_id', $e)->pluck('id')->all();

    for ($lot = 0; $lot < $nbVentes; $lot += 1000) {
        $ventes = [];
        for ($i = 1; $i <= min(1000, $nbVentes - $lot); $i++) {
            $n = $lot + $i;
            $date = now()->subDays(rand(0, 364))->subMinutes(rand(0, 1400));
            $total = rand(1000, 90000);
            $credit = $n % 12 === 0;
            $ventes[] = [
                'uuid' => (string) Str::uuid(), 'entreprise_id' => $e, 'client_id' => $credit ? $idsClients[array_rand($idsClients)] : null, 'user_id' => $proprio->id,
                'numero' => 'FAC-'.str_pad((string) $n, 5, '0', STR_PAD_LEFT), 'date' => $date, 'sous_total' => $total, 'remise' => 0, 'total' => $total,
                'taux_tva' => 19.25, 'tva' => (int) round($total * 19.25 / 119.25), 'montant_paye' => $credit ? (int) ($total / 2) : $total,
                'statut' => $credit ? 'partiellement_payee' : 'soldee', 'created_at' => $date, 'updated_at' => $date,
            ];
        }
        DB::table('ventes')->insert($ventes);
    }

    $idsVentes = DB::table('ventes')->where('entreprise_id', $e)->orderBy('id')->get(['id', 'total', 'date', 'client_id', 'montant_paye'])->all();
    foreach (array_chunk($idsVentes, 1000) as $lot) {
        $l = $p = $d = [];
        foreach ($lot as $v) {
            $prod = $produits[array_rand($produits)];
            $l[] = ['vente_id' => $v->id, 'produit_id' => $prod->id, 'designation' => $prod->nom, 'unite' => 'pièce', 'quantite' => 1, 'prix_unitaire' => $v->total, 'remise' => 0, 'total' => $v->total];
            $p[] = ['entreprise_id' => $e, 'vente_id' => $v->id, 'mode' => ['especes', 'mtn_momo', 'orange_money'][rand(0, 2)], 'montant' => $v->montant_paye, 'date' => $v->date, 'created_at' => $v->date, 'updated_at' => $v->date];
            if ($v->client_id) {
                $d[] = ['entreprise_id' => $e, 'client_id' => $v->client_id, 'vente_id' => $v->id, 'montant_initial' => $v->total, 'reste_a_payer' => $v->total - $v->montant_paye, 'statut' => 'ouverte', 'created_at' => $v->date, 'updated_at' => $v->date];
            }
        }
        DB::table('lignes_vente')->insert($l);
        DB::table('paiements')->insert($p);
        if ($d) {
            DB::table('dettes')->insert($d);
        }
    }
    DB::statement('ANALYZE');
    printf("Données prêtes en %.1f s\n", microtime(true) - $t);
}

printf("\nVolume : %d produits, %d ventes, %d lignes, %d dettes ouvertes\n",
    DB::table('produits')->where('entreprise_id', $e)->count(), DB::table('ventes')->where('entreprise_id', $e)->count(),
    DB::table('lignes_vente')->count(), DB::table('dettes')->where('entreprise_id', $e)->count());

$token = $proprio->createToken('perf')->plainTextToken;
$kernel = $app->make(Kernel::class);

function appel(string $url, string $token, Kernel $kernel, string $accept = 'application/json'): array
{
    app('auth')->forgetGuards();
    $debut = microtime(true);
    $requete = Request::create($url, 'GET', server: ['HTTP_AUTHORIZATION' => 'Bearer '.$token, 'HTTP_ACCEPT' => $accept]);
    DB::flushQueryLog();
    DB::enableQueryLog();
    $reponse = $kernel->handle($requete);
    $ms = (microtime(true) - $debut) * 1000;

    return [$reponse->getStatusCode(), $ms, count(DB::getQueryLog()), strlen($reponse->getContent())];
}

$du = now()->subYear()->toDateString();
$au = today()->toDateString();
$ecrans = [
    'Tableau de bord (7 j)' => '/api/v1/dashboard',
    'Tableau de bord (30 j)' => '/api/v1/dashboard?jours=30',
    'Liste des produits (page 1)' => '/api/v1/produits?per_page=30',
    'Recherche de produit' => '/api/v1/produits?q=numéro 1234',
    'Alertes de stock' => '/api/v1/produits/alertes',
    'Liste des ventes' => '/api/v1/ventes',
    'Détail d\'une vente' => '/api/v1/ventes/'.DB::table('ventes')->where('entreprise_id', $e)->value('id'),
    'Encaissements du jour' => '/api/v1/ventes/encaissements',
    'Liste des clients' => '/api/v1/clients',
    'Résumé des dettes' => '/api/v1/dettes/resume',
    'Rapport ventes (1 mois)' => '/api/v1/rapports/ventes',
    "Rapport ventes (1 an)" => "/api/v1/rapports/ventes?du=$du&au=$au",
    'Rapport stock' => '/api/v1/rapports/stock',
    'Rapport dettes' => "/api/v1/rapports/dettes?du=$du&au=$au",
    'Export Excel ventes (1 an)' => "/api/v1/rapports/ventes?du=$du&au=$au&format=xlsx",
    'Notifications (compteur)' => '/api/v1/notifications/compteur',
];

printf("\n%-34s %6s %8s %8s %10s\n", 'Écran', 'HTTP', 'ms', 'requêtes', 'octets');
foreach ($ecrans as $nom => $url) {
    // Deux appels : le premier chauffe l'autoload et le cache, le second est représentatif.
    appel($url, $token, $kernel);
    [$code, $ms, $nb, $taille] = appel($url, $token, $kernel);
    printf("%-34s %6d %8.0f %8d %10d%s\n", $nom, $code, $ms, $nb, $taille, $ms > 1500 ? '   <-- lent' : '');
}
