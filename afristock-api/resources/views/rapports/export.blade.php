@php
    $fmt = function ($v, $type) {
        if ($v === null || $v === '') return '';
        return match ($type) {
            'fcfa' => number_format((int) $v, 0, ',', ' ').' FCFA',
            'nombre' => rtrim(rtrim(number_format((float) $v, 3, ',', ' '), '0'), ','),
            default => $v,
        };
    };
@endphp
<!doctype html>
<html lang="{{ app()->getLocale() }}">
<head>
    <meta charset="utf-8">
    <title>{{ $rapport['titre'] }}</title>
    <style>
        @page { margin: 28px 30px; }
        body { font-family: 'DejaVu Sans', sans-serif; font-size: 9px; color: #0b1f3a; }
        .bandeau { background: #051a36; color: #fff; padding: 12px 16px; }
        .bandeau .nom { font-size: 15px; font-weight: bold; }
        .bandeau .sous { font-size: 9px; color: #b8c7de; margin-top: 3px; }
        h2 { font-size: 11px; color: #0057c2; margin: 16px 0 6px; }
        table { width: 100%; border-collapse: collapse; }
        th { background: #e8f1ff; color: #0057c2; text-align: left; padding: 5px 6px; font-size: 8px; }
        td { padding: 4px 6px; border-bottom: 1px solid #e1e8f2; }
        .d { text-align: right; }
        tr.total td { font-weight: bold; border-top: 2px solid #051a36; border-bottom: none; }
        .vide { color: #8a98ad; padding: 8px 0; }
        .pied { margin-top: 14px; color: #8a98ad; font-size: 8px; }
    </style>
</head>
<body>
    <div class="bandeau">
        <div class="nom">{{ $entreprise }}</div>
        <div class="sous">{{ $rapport['titre'] }} — {{ $rapport['periode'] }}</div>
    </div>
    @foreach ($rapport['sections'] as $section)
        <h2>{{ $section['titre'] }}</h2>
        @if (count($section['lignes']) === 0)
            <div class="vide">{{ __('Aucune donnée sur la période.') }}</div>
        @else
            <table>
                <thead><tr>
                    @foreach ($section['colonnes'] as [$libelle, $type])
                        <th class="{{ in_array($type, ['fcfa', 'nombre']) ? 'd' : '' }}">{{ $libelle }}</th>
                    @endforeach
                </tr></thead>
                <tbody>
                    @foreach ($section['lignes'] as $ligne)
                        <tr>
                            @foreach ($ligne as $i => $v)
                                @php $type = $section['colonnes'][$i][1]; @endphp
                                <td class="{{ in_array($type, ['fcfa', 'nombre']) ? 'd' : '' }}">{{ $fmt($v, $type) }}</td>
                            @endforeach
                        </tr>
                    @endforeach
                    @isset($section['total'])
                        <tr class="total">
                            @foreach ($section['total'] as $i => $v)
                                @php $type = $section['colonnes'][$i][1]; @endphp
                                <td class="{{ in_array($type, ['fcfa', 'nombre']) ? 'd' : '' }}">{{ $fmt($v, $type) }}</td>
                            @endforeach
                        </tr>
                    @endisset
                </tbody>
            </table>
        @endif
    @endforeach
    <div class="pied">{{ __('Édité le :date', ['date' => now()->format(app()->getLocale() === 'en' ? 'm/d/Y \a\t H:i' : 'd/m/Y à H:i')]) }} — AfriStock</div>
</body>
</html>
