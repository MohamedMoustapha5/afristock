<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\NotificationApp;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** NOT-01 : centre de notifications de l'utilisateur connecté (il ne voit jamais celles des autres). */
class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate(['non_lues' => ['nullable', 'boolean'], 'per_page' => ['nullable', 'integer', 'between:1,100']]);

        $requete = $this->miennes($request)->orderByDesc('id');
        if ($request->boolean('non_lues')) {
            $requete->whereNull('lue_le');
        }

        $page = $requete->paginate((int) $request->query('per_page', 30));

        return response()->json([
            'data' => $page->getCollection()->map(fn (NotificationApp $n) => [
                'id' => $n->id,
                'type' => $n->type,
                'donnees' => $n->donnees,
                'lue' => $n->lue_le !== null,
                'date' => $n->created_at->toIso8601String(),
            ])->values(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
            'non_lues' => $this->miennes($request)->whereNull('lue_le')->count(),
        ]);
    }

    /** Nombre de notifications non lues (interrogé régulièrement par l'application pour le badge). */
    public function compteur(Request $request): JsonResponse
    {
        return response()->json(['non_lues' => $this->miennes($request)->whereNull('lue_le')->count()]);
    }

    public function lue(Request $request, int $id): JsonResponse
    {
        $this->miennes($request)->findOrFail($id)->update(['lue_le' => now()]);

        return response()->json(['non_lues' => $this->miennes($request)->whereNull('lue_le')->count()]);
    }

    public function toutesLues(Request $request): JsonResponse
    {
        $this->miennes($request)->whereNull('lue_le')->update(['lue_le' => now()]);

        return response()->json(['non_lues' => 0]);
    }

    private function miennes(Request $request)
    {
        return NotificationApp::query()->where('user_id', $request->user()->id);
    }
}
