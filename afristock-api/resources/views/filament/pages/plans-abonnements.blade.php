<x-filament-panels::page>
    @if (! $paiement->momo_numero && ! $paiement->orange_numero)
        <div class="af-carte" style="border-left:4px solid #f59e0b;">
            <strong>Aucun numéro de paiement n'est renseigné.</strong>
            Les entreprises ne savent pas où payer leur abonnement : cliquez sur « Moyens de paiement » en haut à droite.
        </div>
    @else
        <div class="af-carte">
            <strong>Paiement des abonnements :</strong>
            @if ($paiement->momo_numero) MTN MoMo {{ $paiement->momo_numero }} @endif
            @if ($paiement->momo_numero && $paiement->orange_numero) · @endif
            @if ($paiement->orange_numero) Orange Money {{ $paiement->orange_numero }} @endif
            @if ($paiement->whatsapp) · preuves par WhatsApp au {{ $paiement->whatsapp }} @endif
            <br><span style="color:#5a6b82;">Chaque entreprise indique sa référence (AFS-00042…) : recherchez-la dans « Entreprises », puis « Abonnement » pour prolonger.</span>
        </div>
    @endif

    <div class="af-grille-3">
        @foreach ($plans as $plan)
            <div class="af-carte af-plan {{ $plan->id === $populaire ? 'af-plan-populaire' : '' }}">
                <div class="af-plan-tete">
                    <h3 class="af-plan-nom">{{ $plan->nom }}</h3>
                    @if ($plan->id === $populaire)
                        <span class="af-pill">Populaire</span>
                    @endif
                </div>
                <div class="af-plan-prix">
                    <strong>{{ number_format($plan->prix_mensuel, 0, ',', ' ') }}</strong>
                    <span>FCFA / mois</span>
                </div>
                <ul class="af-plan-lignes">
                    <li>{{ $plan->max_utilisateurs ? 'Utilisateurs : '.$plan->max_utilisateurs : 'Utilisateurs illimités' }}</li>
                    <li>{{ $plan->max_produits ? 'Produits : '.number_format($plan->max_produits, 0, ',', ' ') : 'Produits illimités' }}</li>
                    @foreach (($plan->fonctionnalites ?? []) as $ligne)
                        <li>{{ $ligne }}</li>
                    @endforeach
                </ul>
                <div class="af-plan-action {{ $plan->id === $populaire ? 'af-plan-action-plein' : '' }}">
                    {{ ($this->modifierPlanAction)(['plan' => $plan->id]) }}
                </div>
            </div>
        @endforeach
    </div>

    <p class="af-lien-bas"><a href="{{ \App\Filament\Resources\PlanAbonnements\PlanAbonnementResource::getUrl() }}">Gérer tous les plans, dont l’essai gratuit</a></p>

    <h3 class="af-titre-section">Abonnements récents</h3>
    <div class="af-carte af-tableau">
        <table>
            <thead>
                <tr><th>Entreprise</th><th>Plan</th><th>Début</th><th>Fin</th><th>Paiement</th><th>Statut</th></tr>
            </thead>
            <tbody>
                @forelse ($recents as $a)
                    @php
                        $statut = \App\Filament\Resources\Entreprises\EntrepriseResource::libelleAbonnement($a);
                        $classe = match ($statut) { 'Actif' => 'af-badge-vert', 'Essai' => 'af-badge-bleu', 'En retard' => 'af-badge-jaune', default => 'af-badge-rouge' };
                    @endphp
                    <tr>
                        <td>{{ $a->entreprise?->nom }}</td>
                        <td>{{ $a->plan?->nom }}</td>
                        <td>{{ $a->date_debut?->format('d/m/Y') }}</td>
                        <td>{{ $a->date_fin?->format('d/m/Y') }}</td>
                        <td>{{ $a->mode_paiement ?: '—' }}</td>
                        <td><span class="af-badge {{ $classe }}">{{ $statut }}</span></td>
                    </tr>
                @empty
                    <tr><td colspan="6" class="af-vide">Aucun abonnement pour le moment.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</x-filament-panels::page>
