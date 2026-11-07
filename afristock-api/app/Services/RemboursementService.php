<?php

namespace App\Services;

use App\Models\Client;
use App\Models\Dette;
use App\Models\JournalActivite;
use App\Models\Remboursement;
use App\Models\User;
use App\Models\Vente;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Remboursement d'une dette client, total ou partiel (CLI-04).
 *
 * Le client paie un montant global : il est réparti sur ses dettes ouvertes, de la plus ancienne à la plus
 * récente. Tout est mis à jour en une transaction : la dette, la vente d'origine (montant payé, statut),
 * le solde du client. Le solde du client reste égal à la somme des restes à payer de ses dettes ouvertes.
 */
class RemboursementService
{
    /**
     * @return array{0: Collection<int, Remboursement>, 1: bool} les lignes créées et `true` si l'opération est nouvelle
     *                                                         (`false` : rejeu d'une opération déjà enregistrée)
     */
    public function enregistrer(User $user, int $clientId, int $montant, string $mode, ?string $reference = null, ?string $operationUuid = null): array
    {
        return DB::transaction(function () use ($user, $clientId, $montant, $mode, $reference, $operationUuid) {
            if ($operationUuid !== null) {
                $existantes = Remboursement::where('operation_uuid', $operationUuid)->orderBy('id')->get();
                if ($existantes->isNotEmpty()) {
                    return [$existantes, false];
                }
            }

            $client = Client::lockForUpdate()->findOrFail($clientId);
            $dettes = Dette::where('client_id', $client->id)->where('statut', Dette::OUVERTE)
                ->orderBy('id')->lockForUpdate()->get();

            $totalDu = (int) $dettes->sum('reste_a_payer');
            if ($totalDu === 0) {
                throw ValidationException::withMessages(['montant' => __(':client n\'a aucune dette à rembourser.', ['client' => $client->nom])]);
            }
            if ($montant > $totalDu) {
                throw ValidationException::withMessages([
                    'montant' => __('Le montant dépasse la dette du client (:montant FCFA).', ['montant' => number_format($totalDu, 0, ',', ' ')]),
                ]);
            }

            $operation = $operationUuid ?? (string) Str::uuid();
            $date = now();
            $restant = $montant;
            $lignes = collect();

            foreach ($dettes as $dette) {
                if ($restant === 0) {
                    break;
                }
                $part = min($restant, $dette->reste_a_payer);

                $lignes->push(Remboursement::create([
                    'operation_uuid' => $operation,
                    'entreprise_id' => $user->entreprise_id,
                    'client_id' => $client->id,
                    'dette_id' => $dette->id,
                    'user_id' => $user->id,
                    'montant' => $part,
                    'mode' => $mode,
                    'reference' => $reference,
                    'date' => $date,
                ]));

                $dette->reste_a_payer -= $part;
                if ($dette->reste_a_payer === 0) {
                    $dette->statut = Dette::SOLDEE;
                }
                $dette->save();

                // La vente d'origine reflète l'encaissement : plus de « reste à payer » une fois soldée.
                $vente = Vente::lockForUpdate()->findOrFail($dette->vente_id);
                $vente->montant_paye += $part;
                $vente->statut = $vente->montant_paye >= $vente->total ? Vente::SOLDEE : Vente::PARTIELLE;
                $vente->save();

                $restant -= $part;
            }

            $client->decrement('solde_dette', $montant);

            JournalActivite::enregistrer($user, 'remboursement_enregistre', 'client', [
                'client_id' => $client->id, 'montant' => $montant, 'mode' => $mode,
            ]);

            return [$lignes, true];
        });
    }
}
