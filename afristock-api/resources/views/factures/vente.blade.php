@php
    // Montants en FCFA entiers, milliers séparés par une espace.
    $f = fn ($v) => number_format((int) $v, 0, ',', ' ').' FCFA';
    $q = fn ($v) => rtrim(rtrim(number_format((float) $v, 3, ',', ' '), '0'), ',');
    $titre = $vente->resteAPayer() > 0 || $vente->estAnnulee() ? __('FACTURE') : __('REÇU');
@endphp
<!doctype html>
<html lang="{{ app()->getLocale() }}">
<head>
    <meta charset="utf-8">
    <title>{{ $vente->numero }}</title>
    <style>
        @page { margin: 32px 36px; }
        body { font-family: 'DejaVu Sans', sans-serif; font-size: 11px; color: #0b1f3a; }
        .bandeau { background: #051a36; color: #fff; padding: 18px 20px; }
        .bandeau .nom { font-size: 20px; font-weight: bold; }
        .bandeau .sous { font-size: 10px; color: #b8c7de; margin-top: 4px; }
        .meta { width: 100%; margin: 18px 0 14px; }
        .meta td { vertical-align: top; }
        .doc { font-size: 22px; font-weight: bold; color: #0073ff; text-align: right; }
        .num { text-align: right; color: #5a6b82; margin-top: 4px; }
        h4 { margin: 0 0 4px; font-size: 9px; color: #8a98ad; text-transform: uppercase; letter-spacing: 1px; }
        table.lignes { width: 100%; border-collapse: collapse; margin-top: 8px; }
        table.lignes th { background: #e8f1ff; color: #0057c2; text-align: left; padding: 7px 8px; font-size: 10px; }
        table.lignes td { padding: 7px 8px; border-bottom: 1px solid #e1e8f2; }
        table.lignes th.d, table.lignes td.d, table.totaux td.d { text-align: right; }
        table.totaux { width: 46%; margin: 14px 0 0 54%; border-collapse: collapse; }
        table.totaux td { padding: 5px 8px; }
        table.totaux tr.fort td { font-size: 13px; font-weight: bold; border-top: 2px solid #051a36; padding-top: 8px; }
        .reste td { color: #dc2626; font-weight: bold; }
        .paiements { margin-top: 18px; }
        .mentions { margin-top: 28px; padding-top: 10px; border-top: 1px solid #e1e8f2; color: #5a6b82; font-size: 10px; }
        .annulee { margin: 14px 0; padding: 10px; border: 2px solid #dc2626; color: #dc2626; text-align: center; font-weight: bold; font-size: 13px; }
        .pied { margin-top: 24px; text-align: center; color: #8a98ad; font-size: 9px; }
    </style>
</head>
<body>
    <div class="bandeau">
        @if(!empty($logo))<img src="{{ $logo }}" style="height:46px;float:right;background:#fff;padding:4px;border-radius:6px;" alt="">@endif
        <div class="nom">{{ $entreprise->nom }}</div>
        <div class="sous">
            {{ $entreprise->adresse }}@if($entreprise->adresse && $entreprise->telephone) · @endif{{ $entreprise->telephone }}
            @if($entreprise->niu)<br>{{ __('NIU') }} : {{ $entreprise->niu }}@endif
        </div>
    </div>

    <table class="meta">
        <tr>
            <td style="width:55%">
                <h4>{{ __('Client') }}</h4>
                @if($vente->client)
                    <strong>{{ $vente->client->nom }}</strong>@if($vente->client->telephone)<br>{{ $vente->client->telephone }}@endif
                @else
                    {{ __('Client de passage') }}
                @endif
            </td>
            <td>
                <div class="doc">{{ $titre }}</div>
                <div class="num">{{ __('N°') }} {{ $vente->numero }}<br>{{ $vente->date->format('d/m/Y H:i') }}
                    @if($vente->vendeur)<br>{{ __('Vendeur') }} : {{ $vente->vendeur->nom }}@endif
                </div>
            </td>
        </tr>
    </table>

    @if($vente->estAnnulee())
        <div class="annulee">{{ __('VENTE ANNULÉE') }} — {{ $vente->motif_annulation }}</div>
    @endif

    <table class="lignes">
        <thead>
            <tr><th>{{ __('Désignation') }}</th><th class="d">{{ __('Qté') }}</th><th class="d">{{ __('Prix unitaire') }}</th><th class="d">{{ __('Remise') }}</th><th class="d">{{ __('Total') }}</th></tr>
        </thead>
        <tbody>
        @foreach($vente->lignes as $l)
            <tr>
                <td>{{ $l->designation }}</td>
                <td class="d">{{ $q($l->quantite) }} {{ $l->unite }}</td>
                <td class="d">{{ $f($l->prix_unitaire) }}</td>
                <td class="d">{{ $l->remise > 0 ? '- '.$f($l->remise) : '' }}</td>
                <td class="d">{{ $f($l->total) }}</td>
            </tr>
        @endforeach
        </tbody>
    </table>

    <table class="totaux">
        @if($vente->remise > 0)
            <tr><td>{{ __('Sous-total') }}</td><td class="d">{{ $f($vente->sous_total) }}</td></tr>
            <tr><td>{{ __('Remise') }}</td><td class="d">- {{ $f($vente->remise) }}</td></tr>
        @endif
        <tr><td>{{ __('Total HT') }}</td><td class="d">{{ $f($vente->totalHt()) }}</td></tr>
        <tr><td>{{ __('TVA') }} ({{ rtrim(rtrim(number_format($vente->taux_tva, 2, ',', ''), '0'), ',') }} %)</td><td class="d">{{ $f($vente->tva) }}</td></tr>
        <tr class="fort"><td>{{ __('Total TTC') }}</td><td class="d">{{ $f($vente->total) }}</td></tr>
        <tr><td>{{ __('Payé') }}</td><td class="d">{{ $f($vente->montant_paye) }}</td></tr>
        @if($vente->resteAPayer() > 0)
            <tr class="reste"><td>{{ __('Reste à payer') }}</td><td class="d">{{ $f($vente->resteAPayer()) }}</td></tr>
        @endif
    </table>

    @if($vente->paiements->isNotEmpty())
        <div class="paiements">
            <h4>{{ __('Paiements') }}</h4>
            @foreach($vente->paiements as $p)
                {{ \App\Models\Paiement::libelle($p->mode) }} : {{ $f($p->montant) }}@if($p->reference) ({{ __('réf.') }} {{ $p->reference }})@endif<br>
            @endforeach
        </div>
    @endif

    @if($entreprise->parametre?->mentions_legales)
        <div class="mentions">{{ $entreprise->parametre->mentions_legales }}</div>
    @endif

    <div class="pied">{{ __('Document généré par AfriStock') }}</div>
</body>
</html>
