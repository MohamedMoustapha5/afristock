<?php

namespace Database\Seeders;

use App\Models\Abonnement;
use App\Models\Categorie;
use App\Models\Client;
use App\Models\Entreprise;
use App\Models\MouvementStock;
use App\Models\PlanAbonnement;
use App\Models\Produit;
use App\Models\User;
use App\Services\InscriptionService;
use App\Services\StockService;
use App\Services\VenteService;
use Illuminate\Database\Seeder;
use RuntimeException;

/**
 * Entreprise de démonstration avec un compte par rôle et un catalogue d'exemple.
 * À lancer à la demande : `php artisan db:seed --class=DemoSeeder` (relançable : elle repart de zéro).
 */
class DemoSeeder extends Seeder
{
    public const NOM_ENTREPRISE = 'Boutique Démo Mama Ngo';

    public const MOT_DE_PASSE = 'demo12345';

    public const COMPTES = [
        'proprietaire' => ['gerant@demo.afristock.test', 'Mama Ngo'],
        'magasinier' => ['magasinier@demo.afristock.test', 'Paul Magasinier'],
        'vendeur' => ['vendeur@demo.afristock.test', 'Awa Vendeuse'],
        'comptable' => ['comptable@demo.afristock.test', 'Jean Comptable'],
    ];

    public function run(StockService $stock, InscriptionService $inscription, VenteService $ventes): void
    {
        if (app()->environment('production')) {
            throw new RuntimeException('DemoSeeder ne doit pas être exécuté en production.');
        }

        // Repart de zéro : supprime l'ancienne démo (les tables liées suivent en cascade).
        Entreprise::where('nom', self::NOM_ENTREPRISE)->delete();
        User::whereIn('email', array_column(self::COMPTES, 0))->delete();

        [$emailGerant, $nomGerant] = self::COMPTES['proprietaire'];
        $gerant = $inscription->creerEntreprise([
            'entreprise_nom' => self::NOM_ENTREPRISE,
            'niu' => 'M012345678901A',
            'nom' => $nomGerant,
            'email' => $emailGerant,
            'password' => self::MOT_DE_PASSE,
        ]);
        $entreprise = $gerant->entreprise;
        $entreprise->update(['adresse' => 'Rue Joss, Bonanjo, Douala', 'telephone' => '677000000']);

        // Plan Pro actif pour un an : 4 comptes et un catalogue sans limite gênante pendant les essais.
        Abonnement::where('entreprise_id', $entreprise->id)->update([
            'plan_id' => PlanAbonnement::where('code', 'pro')->value('id'),
            'statut' => 'actif',
            'date_fin' => today()->addYear(),
        ]);

        // Administrateur de la console /admin (développement uniquement : jamais en production, voir plus haut).
        User::updateOrCreate(['email' => 'admin@afristock.test'], [
            'nom' => 'Équipe AfriStock', 'password' => 'admin12345', 'is_platform_admin' => true, 'statut' => 'actif',
        ]);

        foreach (['magasinier', 'vendeur', 'comptable'] as $code) {
            [$email, $nom] = self::COMPTES[$code];
            User::create([
                'entreprise_id' => $entreprise->id,
                'role_id' => $entreprise->roles()->where('code', $code)->value('id'),
                'nom' => $nom,
                'email' => $email,
                'password' => self::MOT_DE_PASSE,
            ]);
        }
        $magasinier = User::where('email', self::COMPTES['magasinier'][0])->firstOrFail();

        $categories = [];
        foreach (['Céréales', 'Boissons', 'Épicerie', 'Quincaillerie'] as $nom) {
            $categories[$nom] = Categorie::create(['entreprise_id' => $entreprise->id, 'nom' => $nom])->id;
        }

        // [nom, référence, catégorie, unité, prix d'achat, prix de vente, seuil, stock de départ]
        $catalogue = [
            ['Riz 25kg', 'RIZ-25', 'Céréales', 'sac', 11000, 13500, 5, 20],
            ['Farine de blé 50kg', 'FAR-50', 'Céréales', 'sac', 18000, 22000, 5, 4],       // stock bas
            ['Maïs', 'MAI', 'Céréales', 'kg', 350, 500, 20, 60],
            ['Eau minérale 1,5L', 'EAU-15', 'Boissons', 'bouteille', 250, 400, 24, 120],
            ['Jus d\'ananas 1L', 'JUS-AN', 'Boissons', 'bouteille', 400, 600, 12, 0],        // rupture
            ['Huile végétale 5L', 'HUI-5', 'Épicerie', 'bidon', 5500, 6500, 5, 3],            // stock bas
            ['Sucre', 'SUC', 'Épicerie', 'kg', 600, 800, 10, 25],
            ['Sel fin 1kg', 'SEL-1', 'Épicerie', 'paquet', 100, 200, 10, 40],
            ['Ciment 50kg', 'CIM-50', 'Quincaillerie', 'sac', 4500, 5200, 20, 45],
            ['Clous 4 pouces', 'CLO-4', 'Quincaillerie', 'kg', 900, 1200, 10, 7.5],          // stock bas, décimal
        ];

        $produits = [];
        foreach ($catalogue as [$nom, $ref, $cat, $unite, $achat, $vente, $seuil, $depart]) {
            $produit = Produit::create([
                'entreprise_id' => $entreprise->id,
                'categorie_id' => $categories[$cat],
                'reference' => $ref,
                'nom' => $nom,
                'unite' => $unite,
                'prix_achat' => $achat,
                'prix_vente' => $vente,
                'seuil_alerte' => $seuil,
            ]);
            if ($depart > 0) {
                $stock->enregistrer($produit->id, MouvementStock::ENTREE, (float) $depart, $magasinier, 'Stock initial', $achat);
            }
            $produits[$ref] = $produit;
        }

        // Un produit archivé, pour voir la vue « archives ».
        Produit::create([
            'entreprise_id' => $entreprise->id, 'nom' => 'Savon ancien modèle', 'reference' => 'SAV-OLD',
            'unite' => 'pièce', 'prix_achat' => 150, 'prix_vente' => 250, 'actif' => false,
        ]);

        // Un peu d'historique pour la fiche produit.
        $stock->enregistrer($produits['RIZ-25']->id, MouvementStock::ENTREE, 10, $magasinier, 'Livraison Grossiste Akwa', 11500);
        $stock->enregistrer($produits['RIZ-25']->id, MouvementStock::CASSE, -1, $magasinier, 'Sac déchiré au transport');
        $stock->enregistrer($produits['MAI']->id, MouvementStock::CASSE, -2.5, $magasinier, 'Humidité, grains abîmés');
        $stock->enregistrer($produits['SUC']->id, MouvementStock::AJUSTEMENT, null, $magasinier, 'Inventaire du samedi', null, null, 23.5);

        $this->ventesDemo($entreprise, $produits, $ventes);
    }

    /** Quelques ventes du jour : payée en espèces, mixte Mobile Money, à crédit avec dette, et une annulée. */
    private function ventesDemo(Entreprise $entreprise, array $produits, VenteService $ventes): void
    {
        $vendeuse = User::where('email', self::COMPTES['vendeur'][0])->firstOrFail();
        $gerant = User::where('email', self::COMPTES['proprietaire'][0])->firstOrFail();

        $chantier = Client::create(['entreprise_id' => $entreprise->id, 'nom' => 'Chantier Bonabéri', 'telephone' => '699001122']);
        Client::create(['entreprise_id' => $entreprise->id, 'nom' => 'Mme Ngono', 'telephone' => '677334455']);

        $ligne = fn (string $ref, float $qte, int $remise = 0) => ['produit_id' => $produits[$ref]->id, 'quantite' => $qte, 'remise' => $remise];

        $ventes->enregistrer($vendeuse, [
            'lignes' => [$ligne('RIZ-25', 2), $ligne('EAU-15', 6)],
            'paiements' => [['mode' => 'especes', 'montant' => 29400]],
        ]);
        $ventes->enregistrer($vendeuse, [
            'lignes' => [$ligne('SUC', 2), $ligne('SEL-1', 3)],
            'paiements' => [['mode' => 'orange_money', 'montant' => 2200, 'reference' => 'OM-482913']],
        ]);
        $ventes->enregistrer($gerant, [
            'client_id' => $chantier->id,
            'lignes' => [$ligne('CIM-50', 10)],
            'paiements' => [['mode' => 'mtn_momo', 'montant' => 30000, 'reference' => 'MP-775201']],
        ]);
        [$aAnnuler] = $ventes->enregistrer($vendeuse, [
            'lignes' => [$ligne('HUI-5', 1)],
            'paiements' => [['mode' => 'especes', 'montant' => 6500]],
        ]);
        $ventes->annuler($gerant, $aAnnuler->id, 'Client a changé d\'avis');
    }
}
