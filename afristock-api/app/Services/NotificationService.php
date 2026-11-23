<?php

namespace App\Services;

use App\Mail\RappelAbonnement;
use App\Models\Abonnement;
use App\Models\Dette;
use App\Models\Entreprise;
use App\Models\NotificationApp;
use App\Models\Parametre;
use App\Models\Produit;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;

/**
 * Crée les notifications (NOT-01) : stock bas, rupture, dette échue, fin d'abonnement proche.
 * Chaque destinataire reçoit sa propre ligne ; le texte est écrit par l'application dans sa langue.
 */
class NotificationService
{
    /** Une dette est « échue » quand sa vente date de plus de ce nombre de jours. */
    public const DELAI_DETTE_JOURS = 30;

    /** Appelé après chaque mouvement de stock : on ne notifie qu'au franchissement d'un seuil. */
    public function stockModifie(Produit $produit, float $avant, float $apres): void
    {
        $donnees = ['produit_id' => $produit->id, 'produit' => $produit->nom, 'stock' => $apres, 'unite' => $produit->unite, 'seuil' => (float) $produit->seuil_alerte];

        if ($apres <= 0 && $avant > 0) {
            $this->envoyer($produit->entreprise_id, ['produits.voir', 'produits.gerer', 'stock.gerer'], NotificationApp::RUPTURE, 'rupture:'.Str::uuid(), $donnees);
        } elseif ($apres > 0 && $produit->seuil_alerte > 0 && $apres <= $produit->seuil_alerte && $avant > $produit->seuil_alerte) {
            $this->envoyer($produit->entreprise_id, ['produits.voir', 'produits.gerer', 'stock.gerer'], NotificationApp::STOCK_BAS, 'stock_bas:'.Str::uuid(), $donnees);
        }
    }

    /**
     * Parcourt les dettes ouvertes de toutes les entreprises (tâche quotidienne). Retourne le nombre de notifications créées.
     * Chaque entreprise a son propre délai (Paramètres, 30 jours par défaut) ; `$delaiJours` impose le même délai à toutes (tests, commande).
     */
    public function dettesEchues(?int $delaiJours = null): int
    {
        $creees = 0;
        $delais = Parametre::query()->withoutGlobalScopes()->pluck('delai_dette_jours', 'entreprise_id');

        foreach ($delais as $entrepriseId => $delai) {
            $limite = now()->subDays($delaiJours ?? ($delai ?: self::DELAI_DETTE_JOURS));

            Dette::query()->withoutGlobalScopes()->where('entreprise_id', $entrepriseId)->where('statut', Dette::OUVERTE)
                ->whereHas('vente', fn ($q) => $q->withoutGlobalScopes()->where('date', '<=', $limite))
                ->with(['client' => fn ($q) => $q->withoutGlobalScopes(), 'vente' => fn ($q) => $q->withoutGlobalScopes()])
                ->orderBy('id')
                ->each(function (Dette $dette) use (&$creees) {
                    $creees += $this->envoyer($dette->entreprise_id, ['dettes.gerer', 'clients.voir'], NotificationApp::DETTE_ECHUE, 'dette:'.$dette->id, [
                        'client_id' => $dette->client_id,
                        'client' => $dette->client->nom,
                        'numero' => $dette->vente->numero,
                        'montant' => $dette->reste_a_payer,
                        'jours' => (int) $dette->vente->date->startOfDay()->diffInDays(today()),
                    ]);
                });
        }

        return $creees;
    }
    /** Rappels avant la fin de l'abonnement : 7, 3 et 1 jour(s) avant, puis le dernier jour. */
    public const PALIERS_ABONNEMENT = [7, 3, 1, 0];

    /**
     * Prévient le gérant de chaque entreprise dont l'abonnement (ou l'essai) se termine bientôt (tâche quotidienne) :
     * une notification dans l'application et un e-mail s'il en a un. Chaque palier n'est envoyé qu'une fois par échéance,
     * et une tâche manquée un jour est rattrapée le lendemain (on regarde le palier atteint, pas le jour exact).
     * Retourne le nombre de notifications créées.
     */
    public function abonnementsBientotFinis(): int
    {
        $creees = 0;

        Entreprise::query()->where('statut', '!=', 'suspendue')->orderBy('id')->each(function (Entreprise $entreprise) use (&$creees) {
            $abonnement = $entreprise->abonnementCourant()?->load('plan');
            if (! $abonnement || ! in_array($abonnement->statut, ['essai', 'actif', 'en_retard'], true)) {
                return;
            }

            $jours = AbonnementService::joursRestants($abonnement);
            if ($jours < 0 || $jours > max(self::PALIERS_ABONNEMENT)) {
                return;
            }
            $palier = collect(self::PALIERS_ABONNEMENT)->filter(fn (int $p) => $p >= $jours)->min();

            // La date de fin fait partie de la clé : après un renouvellement, la prochaine échéance a ses propres rappels.
            $cle = 'abonnement:'.$abonnement->id.':'.$abonnement->date_fin->toDateString().':'.$palier;
            $donnees = [
                'plan' => $abonnement->plan->nom,
                'statut' => $abonnement->statut,
                'date_fin' => $abonnement->date_fin->toDateString(),
                'jours' => $jours,
            ];

            $prevenus = $this->notifier($entreprise->id, ['parametres.gerer'], NotificationApp::ABONNEMENT_FIN, $cle, $donnees);
            $creees += $prevenus->count();
            $this->envoyerRappelParEmail($prevenus, $entreprise, $abonnement, $jours);
        });

        return $creees;
    }

    /** @param  Collection<int, User>  $destinataires */
    private function envoyerRappelParEmail(Collection $destinataires, Entreprise $entreprise, Abonnement $abonnement, int $jours): void
    {
        foreach ($destinataires->filter(fn (User $u) => filled($u->email)) as $user) {
            try {
                Mail::to($user->email)->send(new RappelAbonnement($user->nom, $entreprise, $abonnement, $jours));
            } catch (\Throwable $e) {
                // Un serveur d'e-mail en panne ne doit pas priver les autres entreprises de leur rappel : la notification est déjà créée.
                report($e);
            }
        }
    }

    /** Supprime les notifications de plus de 90 jours. */
    public function purger(): int
    {
        return NotificationApp::query()->withoutGlobalScopes()->where('created_at', '<', now()->subDays(90))->delete();
    }

    /**
     * Notifie les utilisateurs actifs de l'entreprise qui ont au moins une des permissions.
     * Retourne le nombre de notifications réellement créées (une clé déjà vue n'est jamais recréée).
     *
     * @param  list<string>  $permissions
     */
    private function envoyer(int $entrepriseId, array $permissions, string $type, string $cle, array $donnees): int
    {
        return $this->notifier($entrepriseId, $permissions, $type, $cle, $donnees)->count();
    }

    /**
     * Comme {@see envoyer()}, mais retourne les utilisateurs réellement notifiés cette fois-ci.
     *
     * @param  list<string>  $permissions
     * @return Collection<int, User>
     */
    private function notifier(int $entrepriseId, array $permissions, string $type, string $cle, array $donnees): Collection
    {
        return $this->destinataires($entrepriseId, $permissions)
            ->filter(fn (User $user) => NotificationApp::query()->withoutGlobalScopes()->firstOrCreate(
                ['user_id' => $user->id, 'cle' => $cle],
                ['entreprise_id' => $entrepriseId, 'type' => $type, 'donnees' => $donnees],
            )->wasRecentlyCreated)
            ->values();
    }

    /** @return Collection<int, User> */
    private function destinataires(int $entrepriseId, array $permissions): Collection
    {
        return User::query()->where('entreprise_id', $entrepriseId)->where('statut', 'actif')->with('role')->get()
            ->filter(fn (User $u) => collect($permissions)->contains(fn ($p) => $u->aPermission($p)))
            ->values();
    }
}
