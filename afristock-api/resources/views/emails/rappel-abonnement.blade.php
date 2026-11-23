@php($paiement = $infos['paiement'])
<!doctype html>
<html lang="{{ app()->getLocale() }}">
<body style="margin:0;padding:24px;background:#f3f6fb;font-family:Arial,Helvetica,sans-serif;color:#0b1f3a;">
    <div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:14px;overflow:hidden;">
        <div style="background:#051a36;color:#ffffff;padding:18px 24px;font-size:20px;font-weight:bold;">AfriStock</div>
        <div style="padding:24px;">
            <p>{{ __('Bonjour :nom,', ['nom' => $nom]) }}</p>
            <p>
                @if ($jours <= 0)
                    {{ __('L\'abonnement « :plan » de :entreprise se termine aujourd\'hui (:date).', ['plan' => $abonnement->plan->nom, 'entreprise' => $entreprise->nom, 'date' => $abonnement->date_fin->format('d/m/Y')]) }}
                @else
                    {{ __('L\'abonnement « :plan » de :entreprise se termine le :date, dans :jours jour(s).', ['plan' => $abonnement->plan->nom, 'entreprise' => $entreprise->nom, 'date' => $abonnement->date_fin->format('d/m/Y'), 'jours' => $jours]) }}
                @endif
                {{ __('Après cette date, votre équipe ne pourra plus se connecter. Vos données restent conservées.') }}
            </p>

            <p style="font-weight:bold;margin-top:20px;">{{ __('Pour renouveler') }}</p>
            <ol style="padding-left:20px;line-height:1.6;">
                @if ($paiement['momo'] || $paiement['orange'])
                    <li>
                        {{ __('Envoyez le montant de votre plan :') }}
                        @if ($paiement['momo'])
                            <br>MTN MoMo : <strong>{{ $paiement['momo']['numero'] }}</strong>{{ $paiement['momo']['titulaire'] ? ' ('.$paiement['momo']['titulaire'].')' : '' }}
                        @endif
                        @if ($paiement['orange'])
                            <br>Orange Money : <strong>{{ $paiement['orange']['numero'] }}</strong>{{ $paiement['orange']['titulaire'] ? ' ('.$paiement['orange']['titulaire'].')' : '' }}
                        @endif
                    </li>
                @endif
                <li>{{ __('Indiquez votre référence :') }} <strong style="color:#0073ff;">{{ $paiement['reference'] }}</strong></li>
                @if ($paiement['whatsapp'])
                    <li>{{ __('Envoyez la capture du paiement par WhatsApp au :numero.', ['numero' => $paiement['whatsapp']]) }}</li>
                @endif
            </ol>

            @if ($paiement['instructions'])
                <p style="color:#5a6b82;white-space:pre-line;">{{ $paiement['instructions'] }}</p>
            @endif
            <p style="color:#8a98ad;font-size:13px;">{{ __('Les plans et les numéros sont aussi dans l\'application : Réglages → Abonnement.') }}</p>
        </div>
    </div>
</body>
</html>
