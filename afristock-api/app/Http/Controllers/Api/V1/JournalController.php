<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JournalActivite;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** UTI-05 : journal d'activité de l'entreprise (qui a fait quoi, quand), pour le propriétaire. */
class JournalController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'action' => ['nullable', 'string', 'max:60'],
            'user_id' => ['nullable', 'integer'],
            'per_page' => ['nullable', 'integer', 'between:1,100'],
        ]);

        $requete = JournalActivite::query()
            ->where('journal_activite.entreprise_id', $request->user()->entreprise_id)
            ->leftJoin('users', 'users.id', '=', 'journal_activite.user_id')
            ->select('journal_activite.*', 'users.nom as utilisateur')
            ->orderByDesc('journal_activite.id');

        if ($request->filled('action')) {
            $requete->where('journal_activite.action', $request->query('action'));
        }
        if ($request->filled('user_id')) {
            $requete->where('journal_activite.user_id', $request->query('user_id'));
        }

        $page = $requete->paginate((int) $request->query('per_page', 30));

        return response()->json([
            'data' => $page->getCollection()->map(fn ($l) => [
                'id' => $l->id,
                'action' => $l->action,
                'entite' => $l->entite,
                'details' => $l->details,
                'utilisateur' => $l->utilisateur,
                'date' => $l->date_heure->toIso8601String(),
            ])->values(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
        ]);
    }
}
