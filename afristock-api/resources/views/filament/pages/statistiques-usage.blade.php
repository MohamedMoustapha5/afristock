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
            <h3 class="af-titre-carte">Ventes enregistrées par semaine</h3>
            <div class="af-barres">
                @foreach ($semaines as $i => $s)
                    <div class="af-barre-col">
                        <div class="af-barre {{ $loop->last ? 'af-barre-vive' : '' }}" style="height: {{ max(4, round($s['valeur'] / $maxSemaine * 100)) }}%"></div>
                        <div class="af-barre-label">{{ $s['libelle'] }}</div>
                    </div>
                @endforeach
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
