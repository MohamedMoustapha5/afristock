<!doctype html>
<html lang="{{ app()->getLocale() }}">
<body style="margin:0;padding:24px;background:#f3f6fb;font-family:Arial,Helvetica,sans-serif;color:#0b1f3a;">
    <div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:14px;overflow:hidden;">
        <div style="background:#051a36;color:#ffffff;padding:18px 24px;font-size:20px;font-weight:bold;">AfriStock</div>
        <div style="padding:24px;">
            <p>{{ __('Bonjour :nom,', ['nom' => $nom]) }}</p>
            <p>{{ __('Voici votre code pour réinitialiser votre mot de passe AfriStock :') }}</p>
            <p style="text-align:center;font-size:34px;letter-spacing:10px;font-weight:bold;color:#0073ff;margin:24px 0;">{{ $code }}</p>
            <p style="color:#5a6b82;">{{ __('Ce code est valable :minutes minutes. Ne le communiquez à personne.', ['minutes' => $minutes]) }}</p>
            <p style="color:#8a98ad;font-size:13px;">{{ __("Si vous n'avez pas demandé cette réinitialisation, ignorez ce message : votre mot de passe reste inchangé.") }}</p>
        </div>
    </div>
</body>
</html>
