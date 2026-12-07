<x-filament-panels::page>
    <div class="af-pill af-pill-fixe">30 jours</div>

    <div class="af-grille-4">
        @foreach ($cartes as $c)
            <div class="af-carte af-kpi">
                <div class="af-kpi-libelle">{{ $c['libelle'] }}</div>
                <div class="af-kpi-valeur">{{ $c['valeur'] }}</div>
                <div class="af-kpi-detail">{{ $c['detail'] }}</div>
            </div>
        @endforeach
    </div>

    <div class="af-grille-2">
        <div class="af-carte">
            @php
                $chartTotal = array_sum(array_column($semaines, 'valeur'));
                $chartMax = max(1, $maxSemaine);
                $chartLeft = 58;
                $chartRight = 742;
                $chartTop = 52;
                $chartBottom = 238;
                $chartHeight = $chartBottom - $chartTop;
                $chartStep = ($chartRight - $chartLeft) / max(1, count($semaines));
                $chartBarWidth = min(88, $chartStep * .48);
            @endphp
            <div class="af-chart-header">
                <div>
                    <h3 class="af-titre-carte">Ventes enregistrées par semaine</h3>
                    <p class="af-chart-description">Évolution sur les 4 dernières semaines</p>
                </div>
                <div class="af-chart-summary">
                    <span>Total récent</span>
                    <strong>{{ number_format($chartTotal, 0, ',', ' ') }}</strong>
                    <small>ventes</small>
                </div>
            </div>
            <div class="af-chart-viewport">
                <svg class="af-chart-svg" viewBox="0 0 760 286" role="img" aria-labelledby="af-ventes-chart-title af-ventes-chart-description">
                    <title id="af-ventes-chart-title">Ventes enregistrées par semaine</title>
                    <desc id="af-ventes-chart-description">Graphique en colonnes des ventes sur les quatre dernières semaines.</desc>
                    <defs>
                        <linearGradient id="af-chart-bar-gradient" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="0%" stop-color="#B9D7FF" />
                            <stop offset="100%" stop-color="#76A9F5" />
                        </linearGradient>
                        <linearGradient id="af-chart-bar-gradient-recent" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="0%" stop-color="#42A5FF" />
                            <stop offset="100%" stop-color="#0566D8" />
                        </linearGradient>
                    </defs>
                    @for ($ligne = 0; $ligne <= 4; $ligne++)
                        @php
                            $y = $chartBottom - ($chartHeight * $ligne / 4);
                            $valeurAxe = (int) round($chartMax * $ligne / 4);
                        @endphp
                        <line class="af-chart-gridline" x1="{{ $chartLeft }}" y1="{{ $y }}" x2="{{ $chartRight }}" y2="{{ $y }}" />
                        @if (in_array($ligne, [0, 2, 4], true) && ($ligne !== 2 || $chartMax > 1))
                            <text class="af-chart-axis-label" x="42" y="{{ $y + 4 }}" text-anchor="end">{{ $valeurAxe }}</text>
                        @endif
                    @endfor
                    <line class="af-chart-baseline" x1="{{ $chartLeft }}" y1="{{ $chartBottom }}" x2="{{ $chartRight }}" y2="{{ $chartBottom }}" />
                    @foreach ($semaines as $s)
                        @php
                            $centreX = $chartLeft + ($loop->index + .5) * $chartStep;
                            $barHeight = $s['valeur'] > 0 ? ($s['valeur'] / $chartMax) * $chartHeight : 0;
                            $barY = $chartBottom - $barHeight;
                        @endphp
                        @if ($s['valeur'] > 0)
                            <rect
                                class="af-chart-bar {{ $loop->last ? 'af-chart-bar-recent' : '' }}"
                                x="{{ $centreX - ($chartBarWidth / 2) }}"
                                y="{{ $barY }}"
                                width="{{ $chartBarWidth }}"
                                height="{{ $barHeight }}"
                                rx="10"
                                fill="{{ $loop->last ? 'url(#af-chart-bar-gradient-recent)' : 'url(#af-chart-bar-gradient)' }}"
                            >
                                <title>{{ $s['libelle'] }} : {{ $s['valeur'] }} ventes</title>
                            </rect>
                        @endif
                        <text class="af-chart-value-label" x="{{ $centreX }}" y="{{ max(34, $barY - 12) }}" text-anchor="middle">{{ number_format($s['valeur'], 0, ',', ' ') }}</text>
                        <text class="af-chart-week-label" x="{{ $centreX }}" y="276" text-anchor="middle">{{ $s['libelle'] }}</text>
                    @endforeach
                </svg>
            </div>
            <div class="af-chart-legend">
                <span><i class="af-chart-legend-dot"></i> Ventes enregistrées</span>
                <span><i class="af-chart-legend-dot af-chart-legend-dot-recent"></i> Période la plus récente</span>
            </div>
        </div>
        <div class="af-carte">
            <h3 class="af-titre-carte">Par type d'activité</h3>
            @foreach ($repartition as $r)
                <div class="af-prog">
                    <div class="af-prog-ligne"><span>{{ $r['libelle'] }}</span><strong>{{ $r['pct'] }} %</strong></div>
                    <div class="af-prog-piste"><div class="af-prog-plein" style="width: {{ $r['pct'] }}%"></div></div>
                </div>
            @endforeach
        </div>
    </div>

    <div class="af-carte">
        <h3 class="af-titre-carte">Fonctions les plus utilisées</h3>
        @foreach ($fonctions as $f)
            <div class="af-ligne-fonction"><span>{{ $f['libelle'] }}</span><strong>{{ $f['pct'] }} %</strong></div>
        @endforeach
    </div>
</x-filament-panels::page>
