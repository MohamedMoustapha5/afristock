// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String abonnementCopie(String valeur) {
    return '$valeur copied';
  }

  @override
  String get abonnementCopier => 'Copy';

  @override
  String get abonnementEnvoyerWhatsapp => 'Send on WhatsApp';

  @override
  String get abonnementEtape1 =>
      'Send the amount of the chosen plan to one of these numbers:';

  @override
  String abonnementEtape1Montant(String montant, String plan) {
    return 'Send $montant ($plan plan) to one of these numbers:';
  }

  @override
  String get abonnementEtape2 =>
      'Write this reference in the transfer message:';

  @override
  String get abonnementEtape3 => 'Send the payment screenshot by WhatsApp.';

  @override
  String get abonnementEtape3SansWhatsapp =>
      'Keep the payment screenshot: it is your proof of payment.';

  @override
  String get abonnementEtape4 =>
      'Your subscription is extended as soon as the payment is verified.';

  @override
  String get abonnementExpireMessage =>
      'Your data is kept. Pay your subscription below: access is restored as soon as the payment is verified.';

  @override
  String get abonnementExpireTitre => 'Subscription expired';

  @override
  String abonnementMessageWhatsapp(
    String entreprise,
    String reference,
    String plan,
  ) {
    return 'Hello, here is my AfriStock subscription payment.\nCompany: $entreprise\nReference: $reference\nPlan: $plan';
  }

  @override
  String abonnementParMois(String montant) {
    return '$montant / month';
  }

  @override
  String get abonnementPasDeMoyen =>
      'Payment numbers are not available yet. Contact the AfriStock team to renew your subscription.';

  @override
  String get abonnementPasDeMoyenTitre => 'Payment coming soon';

  @override
  String get abonnementPayerTitre => 'How to pay';

  @override
  String get abonnementSaspayTitre => 'Secure payment with SasPay';

  @override
  String get abonnementSaspayDescription =>
      'Pay by Mobile Money or card. Your subscription is activated after payment confirmation.';

  @override
  String abonnementSaspayPayer(Object montant) {
    return 'Pay $montant with SasPay';
  }

  @override
  String get abonnementSaspayVerifier => 'I\'ve paid — verify';

  @override
  String get abonnementSaspayEnAttente =>
      'Payment pending. Approve the request on your phone, then check again.';

  @override
  String get abonnementSaspayConfirme =>
      'Payment confirmed. Your subscription is active.';

  @override
  String get abonnementSaspayExpire =>
      'This payment session expired. You can start a new one.';

  @override
  String get abonnementSaspayEchec =>
      'The payment did not go through. You can try again.';

  @override
  String get abonnementSaspayOuvertureErreur =>
      'Could not open the SasPay checkout page.';

  @override
  String get abonnementSaspayPrixTitre => 'Price not configured';

  @override
  String get abonnementSaspayPrix =>
      'This plan does not have a price yet. Contact the AfriStock team.';

  @override
  String get abonnementSaspayProprietaireTitre => 'Payment requires the owner';

  @override
  String get abonnementSaspayProprietaire =>
      'Ask your company owner to make or renew the payment.';

  @override
  String get abonnementSupportTitre => 'Need help?';

  @override
  String get abonnementSupportDescription =>
      'Having trouble with your subscription or payment? Contact us.';

  @override
  String get abonnementSupportWhatsapp => 'Message us on WhatsApp';

  @override
  String get abonnementSupportEmail => 'Send an email';

  @override
  String get abonnementSupportOuvertureErreur =>
      'Could not open your messaging app. Use the contact details shown.';

  @override
  String get abonnementSupportMessageWhatsapp =>
      'Hello, I need help with my AfriStock subscription.';

  @override
  String get abonnementSupportEmailSujet => 'AfriStock subscription support';

  @override
  String get abonnementSupportEmailMessage =>
      'Hello,\n\nI need help with my AfriStock subscription.\n\nThank you.';

  @override
  String get abonnementPlanActuel => 'Current';

  @override
  String get abonnementPlansTitre => 'Choose your plan';

  @override
  String get abonnementPrixSurDemande => 'Price on request';

  @override
  String abonnementProduits(String n) {
    return '$n products';
  }

  @override
  String get abonnementProduitsIllimites => 'Unlimited products';

  @override
  String get abonnementReference => 'Your reference';

  @override
  String get abonnementRetourConnexion => 'Back to sign in';

  @override
  String get abonnementStatutEnRetard => 'Payment overdue';

  @override
  String get abonnementStatutExpire => 'Expired';

  @override
  String abonnementTermineLe(String date) {
    return 'Ended on $date';
  }

  @override
  String get abonnementTitre => 'My subscription';

  @override
  String abonnementTitulaire(String nom) {
    return 'Account name: $nom';
  }

  @override
  String abonnementUtilisateurs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n users',
      one: '1 user',
    );
    return '$_temp0';
  }

  @override
  String get abonnementUtilisateursIllimites => 'Unlimited users';

  @override
  String abonnementValableJusquau(String date) {
    return 'Valid until $date';
  }

  @override
  String abonnementWhatsappImpossible(String numero) {
    return 'WhatsApp could not be opened. Write to $numero.';
  }

  @override
  String accueilAbonnementFin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Your subscription ends in $n days.',
      one: 'Your subscription ends tomorrow.',
      zero: 'Your subscription ends today.',
    );
    return '$_temp0';
  }

  @override
  String get accueilRenouveler => 'Renew';

  @override
  String get ajusterCasse => 'Breakage';

  @override
  String get ajusterEnregistrer => 'Save adjustment';

  @override
  String get ajusterInventaire => 'Stock count';

  @override
  String get ajusterMotif => 'Reason (required)';

  @override
  String get ajusterQuantitePerdue => 'Quantity lost or broken';

  @override
  String get ajusterStockCompte => 'Counted stock';

  @override
  String get ajusterTitre => 'Adjust stock';

  @override
  String alertesASurveiller(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products to watch',
      one: '1 product to watch',
    );
    return '$_temp0';
  }

  @override
  String get alertesAucune =>
      'No product is out of stock or below its threshold.';

  @override
  String alertesEnRupture(int n) {
    return '$n out of stock';
  }

  @override
  String get alertesIndisponibles => 'Stock alerts unavailable';

  @override
  String alertesStockBas(int n) {
    return '$n low stock';
  }

  @override
  String get alertesStockOk => 'Stock is fine';

  @override
  String get alertesVerification => 'Checking stock…';

  @override
  String get appNom => 'AfriStock';

  @override
  String get aucunMouvement => 'No movements.';

  @override
  String get authSlogan => 'Run your business, simply.';

  @override
  String get boutonCreerEntreprise => 'Create my business';

  @override
  String get boutonDejaUnCompte => 'I already have an account';

  @override
  String get boutonEssaiGratuit => 'Start the free trial';

  @override
  String get boutonRenouveler => 'Renew my subscription';

  @override
  String get boutonSeConnecter => 'Sign in';

  @override
  String get caisseAjouterPanier => 'Add to cart';

  @override
  String get caisseAucunProduit => 'No product to sell.';

  @override
  String get caisseAutreNom => 'Try another name or a reference.';

  @override
  String get caisseCreerProduits =>
      'First create your products in the Products tab.';

  @override
  String caisseDisponible(String stock) {
    return 'Available: $stock';
  }

  @override
  String get caissePrecisezProduits =>
      'Refine the search to see the other products.';

  @override
  String get caisseQuantite => 'Quantity';

  @override
  String get caisseRecherche => 'Search for a product';

  @override
  String caisseResteSeulement(String stock) {
    return 'Only $stock left';
  }

  @override
  String get caisseRuptureStock => 'Out of stock';

  @override
  String caisseStockDe(String stock) {
    return 'Stock: $stock';
  }

  @override
  String get caisseTitre => 'New sale';

  @override
  String get caisseVider => 'Clear';

  @override
  String get caisseVoirPanier => 'View cart';

  @override
  String get categorieBouton => 'Category';

  @override
  String get categorieNouvelle => 'New category';

  @override
  String categorieProduitsConserves(int n) {
    return 'The $n products in this category will be kept, without a category.';
  }

  @override
  String get categorieRenommer => 'Rename category';

  @override
  String categorieSupprimerTitre(String nom) {
    return 'Delete “$nom”?';
  }

  @override
  String get categorieVide => 'This category is empty.';

  @override
  String get categoriesAucune =>
      'No categories.\\nTap “Category” to create one.';

  @override
  String get champIdentifiant => 'Email or phone';

  @override
  String get champMotDePasse => 'Password';

  @override
  String get champMotDePasse8 => 'Password (8 characters minimum)';

  @override
  String get champNomEntreprise => 'Business name';

  @override
  String get champVotreNom => 'Your name';

  @override
  String get clientAdresse => 'Address (optional)';

  @override
  String get clientAdresseSimple => 'Address';

  @override
  String get clientAucunTrouve => 'No customer found.';

  @override
  String get clientBouton => 'Customer';

  @override
  String get clientChampNom => 'Name or business';

  @override
  String get clientChoisir => 'Choose a customer';

  @override
  String get clientCreer => 'Create customer';

  @override
  String get clientCreerEtChoisir => 'Create and select';

  @override
  String get clientDePassage => 'Walk-in customer';

  @override
  String clientDoit(String montant) {
    return 'Owes $montant';
  }

  @override
  String get clientModifier => 'Edit customer';

  @override
  String get clientNouveau => 'New customer';

  @override
  String get clientPickerNomManquant => 'Enter the customer\'s name.';

  @override
  String get clientRechercher => 'Search by name or phone';

  @override
  String get clientRetourListe => 'Back to the list';

  @override
  String get clientTelephoneAide => 'Useful to call them back in case of debt.';

  @override
  String get clientTelephoneFacultatif => 'Phone (optional)';

  @override
  String get clientTitreDefaut => 'Customer';

  @override
  String get clientsAPayer => 'to pay';

  @override
  String get clientsARecevoir => 'To receive';

  @override
  String get clientsAjouterPremier => 'Tap “Customer” to add the first one.';

  @override
  String get clientsAucun => 'No customers yet.';

  @override
  String get clientsAucuneDette => 'No debt outstanding';

  @override
  String get clientsDettesReglees => 'All debts are settled.';

  @override
  String get clientsFiltreDebiteurs => 'With debt';

  @override
  String get clientsPersonneNeDoit => 'No customer owes you money.';

  @override
  String get clientsPrecisez => 'Refine the search to see the other customers.';

  @override
  String clientsResume(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n customers',
      one: '1 customer',
    );
    String _temp1 = intl.Intl.pluralLogic(
      m,
      locale: localeName,
      other: '$m debts',
      one: '1 debt',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get clientsTotalIndispo => 'Total debts unavailable';

  @override
  String get communAnnuler => 'Cancel';

  @override
  String get communAucune => 'None';

  @override
  String get communChargementImpossible => 'Unable to load.';

  @override
  String get communConfirmer => 'Confirm';

  @override
  String get communEnregistrer => 'Save';

  @override
  String get communModifier => 'Edit';

  @override
  String get communNom => 'Name';

  @override
  String get communObligatoire => 'Required';

  @override
  String get communReessayer => 'Try again';

  @override
  String get communRetirer => 'Remove';

  @override
  String get communSupprimer => 'Delete';

  @override
  String get communValider => 'Confirm';

  @override
  String get connexionMotDePasseOublie => 'Forgot your password?';

  @override
  String get connexionSousTitre =>
      'Good to see you again. Enter your credentials.';

  @override
  String get connexionTitre => 'Sign in';

  @override
  String get dashboardAucuneVente => 'No sales in this period';

  @override
  String get dashboardCa => 'Revenue';

  @override
  String get dashboardIndisponible => 'Indicators unavailable';

  @override
  String dashboardJoursCourt(int n) {
    return '$n d';
  }

  @override
  String dashboardMeilleurs(int n) {
    return 'Top products · $n days';
  }

  @override
  String get dashboardMesVentes => 'My sales today';

  @override
  String dashboardPanierMoyen(String montant) {
    return 'Average basket $montant';
  }

  @override
  String dashboardVsAvant(int n) {
    return 'vs previous $n days';
  }

  @override
  String get dashboardVsHier => 'vs yesterday';

  @override
  String get deconnexionAttenteConfirmer => 'Sign out';

  @override
  String deconnexionAttenteMessage(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sales are kept',
      one: '1 sale is kept',
    );
    return '$_temp0 on this device and will be sent the next time you sign in with this account.';
  }

  @override
  String get deconnexionAttenteTitre => 'Some sales have not been sent';

  @override
  String dettesCarteARecevoir(String montant) {
    return 'To receive: $montant';
  }

  @override
  String dettesCarteDebiteurs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n customers owe you money',
      one: '1 customer owes you money',
    );
    return '$_temp0';
  }

  @override
  String get encaissementAjoutezProduits => 'Add products to sell.';

  @override
  String get encaissementArticles => 'Items';

  @override
  String get encaissementAucuneDette => 'No debt';

  @override
  String get encaissementClient => 'Customer';

  @override
  String get encaissementClientAide => 'Optional, required for credit';

  @override
  String get encaissementCreditManque =>
      'Choose a customer: a credit sale is a debt in their name.';

  @override
  String encaissementCreditMessage(String montant, String client) {
    return '$montant will be recorded as a debt of $client.';
  }

  @override
  String get encaissementCreditTitre => 'Credit sale';

  @override
  String encaissementDoitDeja(String montant) {
    return 'Already owes $montant';
  }

  @override
  String get encaissementEncaisserEn => 'Collect in';

  @override
  String get encaissementMixte => 'Split payment (several methods)';

  @override
  String get encaissementMontantPaye => 'Amount paid';

  @override
  String get encaissementMontantRecu => 'Amount received';

  @override
  String get encaissementPanier => 'Cart';

  @override
  String get encaissementPanierVide => 'The cart is empty.';

  @override
  String get encaissementReference => 'Transaction reference (optional)';

  @override
  String get encaissementRemiseAction => 'Discount on this line';

  @override
  String encaissementRemiseLigne(String montant) {
    return 'Discount: − $montant';
  }

  @override
  String encaissementRendu(String montant) {
    return 'Change due: $montant';
  }

  @override
  String encaissementResteAvecClient(String montant, String client) {
    return '$montant remaining: debt in the name of $client.';
  }

  @override
  String encaissementResteSansClient(String montant) {
    return '$montant remaining: choose a customer to record it as a debt.';
  }

  @override
  String get encaissementRetirerClient => 'Remove customer';

  @override
  String get encaissementTitre => 'Collect payment';

  @override
  String get encaissementTotalAPayer => 'Total to pay';

  @override
  String encaissementTotalAPayerDe(String montant) {
    return 'Total to pay: $montant';
  }

  @override
  String get encaissementValiderPartiel => 'Confirm (partial payment)';

  @override
  String get encaissementValiderVente => 'Confirm the sale';

  @override
  String get entreeEnregistrer => 'Save stock in';

  @override
  String get entreeNote => 'Note (supplier, delivery note…)';

  @override
  String get entreePrixAchatUnitaire => 'Unit purchase price';

  @override
  String get entreeQuantiteRecue => 'Quantity received';

  @override
  String get entreeTitre => 'Stock in';

  @override
  String get equipeBoutonEmploye => 'Employee';

  @override
  String get equipeCompteActif => 'Active account';

  @override
  String get equipeCreer => 'Create employee';

  @override
  String get equipeDesactive => 'Deactivated';

  @override
  String get equipeIdentifiantAide => 'Will be used as the sign-in identifier.';

  @override
  String equipeIdentifiantLigne(String identifiant) {
    return 'Identifier: $identifiant';
  }

  @override
  String equipeModifierNom(String nom) {
    return 'Edit $nom';
  }

  @override
  String get equipeNePeutPlus => 'Can no longer sign in';

  @override
  String get equipeNouveauMdp => 'New password (optional)';

  @override
  String get equipeNouvelEmploye => 'New employee';

  @override
  String get equipePeutSeConnecter => 'Can sign in';

  @override
  String get equipeRole => 'Role';

  @override
  String equipeRoleFixe(String role) {
    return 'Role: $role (cannot be changed)';
  }

  @override
  String get erreurConnexionTitre => 'Oops, a connection problem';

  @override
  String get erreurIdentifiant => 'Enter your email or phone';

  @override
  String get erreurIdentiqueStock => 'Same as current stock: nothing to adjust';

  @override
  String get erreurInconnue => 'An error occurred.';

  @override
  String get erreurMotDePasse => 'Enter your password';

  @override
  String get erreurMotDePasse8 => 'At least 8 characters';

  @override
  String get erreurNomEntreprise => 'Enter the business name';

  @override
  String get erreurNombre => 'Enter a number';

  @override
  String get erreurNombrePositif => 'Positive number';

  @override
  String get erreurQuantitePositive => 'Enter a quantity greater than 0';

  @override
  String get erreurReseau =>
      'Unable to reach the server. Check your Internet connection.';

  @override
  String erreurResteSeulement(String reste) {
    return 'Only $reste left';
  }

  @override
  String erreurServeurCode(String code) {
    return 'An error occurred ($code).';
  }

  @override
  String get erreurStockNegatif => 'Stock cannot be negative';

  @override
  String get erreurVotreNom => 'Enter your name';

  @override
  String get etatRupture => 'Out of stock';

  @override
  String get etatStockBas => 'Low stock';

  @override
  String get ficheAJour => 'All settled';

  @override
  String get ficheAchats => 'Purchases';

  @override
  String get ficheAucunAchat => 'No purchases yet.';

  @override
  String ficheDetteLigne(String date, String montant) {
    return '$date · of $montant';
  }

  @override
  String ficheDetteLignePayee(String date, String montant, String paye) {
    return '$date · of $montant · already paid $paye';
  }

  @override
  String get ficheDettesARegler => 'Debts to settle';

  @override
  String get ficheDoitEncore => 'Still owes';

  @override
  String get ficheEncaisserRemboursement => 'Collect a repayment';

  @override
  String get ficheHistoriqueAchats => 'Purchase history';

  @override
  String get ficheRemboursementsRecus => 'Repayments received';

  @override
  String get ficheSituation => 'Status';

  @override
  String get ficheTotalAchete => 'Total purchased';

  @override
  String get filtreASurveiller => 'Low stock';

  @override
  String get filtreEnRupture => 'Out of stock';

  @override
  String get filtreTous => 'All';

  @override
  String get historiqueIndisponible => 'History unavailable.';

  @override
  String get homeAbonnement => 'Subscription';

  @override
  String get homeAccesRapide => 'Quick access';

  @override
  String get homeActif => 'Active';

  @override
  String get homeAucunAbonnement => 'No subscription';

  @override
  String homeBonjour(String prenom) {
    return 'Hello $prenom';
  }

  @override
  String homeEncoreJours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get homeEssai => 'Trial';

  @override
  String get homeNouveau => 'New';

  @override
  String get homeRapportsSous => 'Sales, stock, debts · PDF and Excel export';

  @override
  String get homeRapportsTitre => 'Reports';

  @override
  String get homeRuptures => 'Out of stock';

  @override
  String get homeSeDeconnecter => 'Sign out';

  @override
  String get homeSeTermineAujourdhui => 'Ends today';

  @override
  String homeStatut(String statut) {
    return 'Status: $statut';
  }

  @override
  String get inscriptionSousTitre => 'Free trial, no credit card.';

  @override
  String get langueTitre => 'Language';

  @override
  String get logoAide => 'Shown on your PDF invoices (JPEG or PNG).';

  @override
  String get logoChanger => 'Change the logo';

  @override
  String get logoChoisir => 'Choose a logo';

  @override
  String get logoRetirer => 'Remove';

  @override
  String get logoTitre => 'Business logo';

  @override
  String get mdpOublieChampCode => '6-digit code';

  @override
  String get mdpOublieChampConfirmation => 'Confirm the password';

  @override
  String get mdpOublieChampNouveau => 'New password';

  @override
  String get mdpOublieChangerIdentifiant => 'Use another identifier';

  @override
  String get mdpOublieEnvoyerCode => 'Send the code';

  @override
  String get mdpOublieErreurCode => 'Enter the 6-digit code';

  @override
  String get mdpOublieErreurConfirmation => 'The two passwords do not match';

  @override
  String get mdpOublieReinitialiser => 'Change password';

  @override
  String get mdpOublieRenvoyer => 'Send a new code';

  @override
  String get mdpOublieRetour => 'Back to sign in';

  @override
  String get mdpOublieSansEmail =>
      'Account without an email? Ask your manager to reset your password from Settings › Team.';

  @override
  String get mdpOublieSousTitre =>
      'Enter the email or phone of your account. We email you a six-digit code.';

  @override
  String get mdpOublieSousTitreNouveau =>
      'Enter the code received by email (valid for 15 minutes), then choose a new password.';

  @override
  String get mdpOublieSucces => 'Password changed. Sign in with the new one.';

  @override
  String get mdpOublieTitre => 'Forgot password';

  @override
  String get mdpOublieTitreNouveau => 'New password';

  @override
  String get mixteAjouter => 'Add this payment';

  @override
  String get mixteSoldee => 'Everything is paid.';

  @override
  String get mixteTitre => 'Payment in several methods';

  @override
  String get modeEspeces => 'Cash';

  @override
  String get montantEntierFcfa => 'Whole amount in FCFA';

  @override
  String get mouvementAjustement => 'Adjustment';

  @override
  String get mouvementEntree => 'Stock in';

  @override
  String get mouvementRetour => 'Return';

  @override
  String get mouvementVente => 'Sale';

  @override
  String get navAccueil => 'Home';

  @override
  String get navClients => 'Customers';

  @override
  String get navProduits => 'Stock';

  @override
  String get navReglages => 'More';

  @override
  String get navVentes => 'Sales';

  @override
  String get notifALinstant => 'Just now';

  @override
  String notifAbonnementFin(int jours, String plan, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      jours,
      locale: localeName,
      other: 'Your $plan subscription ends in $jours days, on $date.',
      one: 'Your $plan subscription ends tomorrow.',
      zero: 'Your $plan subscription ends today.',
    );
    return '$_temp0';
  }

  @override
  String get notifAucune => 'No notifications';

  @override
  String get notifAucuneAide =>
      'Stock-outs, low stock and overdue debts will appear here.';

  @override
  String notifDetteEchue(
    String client,
    String montant,
    String numero,
    int jours,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      jours,
      locale: localeName,
      other: '$jours days',
      one: '1 day',
    );
    return '$client still owes $montant (invoice $numero) for $_temp0.';
  }

  @override
  String notifIlYaH(int n) {
    return '$n h ago';
  }

  @override
  String notifIlYaMin(int n) {
    return '$n min ago';
  }

  @override
  String notifRupture(String produit) {
    return '$produit is out of stock.';
  }

  @override
  String notifStockBas(String produit, String stock) {
    return '$produit: only $stock left.';
  }

  @override
  String get notifTitre => 'Notifications';

  @override
  String get notifTitreAbonnement => 'Subscription ending';

  @override
  String get notifTitreDette => 'Overdue debt';

  @override
  String get notifTitreRupture => 'Out of stock';

  @override
  String get notifTitreStockBas => 'Low stock';

  @override
  String get notifToutLu => 'Mark all as read';

  @override
  String get parametresDelaiAide => 'After that, you are notified.';

  @override
  String get parametresDelaiDette => 'Time before a debt is overdue';

  @override
  String get parametresDelaiEntre => 'A number of days between 1 and 365';

  @override
  String get parametresEnregistres => 'Settings saved.';

  @override
  String get parametresJours => 'days';

  @override
  String get parametresMentions => 'Invoice legal notices';

  @override
  String get parametresMentionsAide => 'E.g. “Thank you for your trust”.';

  @override
  String get parametresNiu => 'Tax ID (taxpayer number)';

  @override
  String get parametresPrefixe => 'Invoice prefix';

  @override
  String get parametresPrefixeAide =>
      'E.g. FAC gives FAC-0001. Letters, digits, dashes.';

  @override
  String get parametresPrefixeCaracteres => 'Letters, digits and dashes only';

  @override
  String get parametresPrefixeLongueur => '1 to 10 characters';

  @override
  String get parametresSectionEntreprise => 'Business';

  @override
  String get parametresSectionFacturation => 'Invoicing and taxes';

  @override
  String get parametresSeuilAide =>
      'Applied to new products without a threshold.';

  @override
  String get parametresTauxEntre => 'A rate between 0 and 100';

  @override
  String get parametresTauxTva => 'VAT rate';

  @override
  String get parametresTelephone => 'Phone';

  @override
  String get parametresTitre => 'Business settings';

  @override
  String get parametresTvaAide => '19.25% in Cameroon';

  @override
  String get periodeAnnulees => 'Cancelled';

  @override
  String get periodeAujourdhui => 'Today';

  @override
  String get periodeToutes => 'All';

  @override
  String get photoChanger => 'Change the photo';

  @override
  String get photoChoisir => 'Choose a photo';

  @override
  String photoNonEnvoyee(String message) {
    return 'Product saved, but the photo could not be uploaded: $message';
  }

  @override
  String get photoRetirer => 'Remove the photo';

  @override
  String produitAlerteA(String niveau) {
    return 'Alert at $niveau';
  }

  @override
  String get produitArchive => 'Archived product';

  @override
  String get produitArchiverBouton => 'Archive';

  @override
  String get produitArchiverLe => 'Archive the product';

  @override
  String get produitArchiverMessage =>
      'It will no longer appear in lists or sales. Its history is kept and you can restore it.';

  @override
  String get produitArchiverTitre => 'Archive this product?';

  @override
  String get produitBoutonAjuster => 'Adjust';

  @override
  String get produitBoutonEntree => 'Stock in';

  @override
  String get produitChampNom => 'Product name';

  @override
  String get produitChampReference => 'Reference';

  @override
  String get produitChampUnite => 'Unit';

  @override
  String get produitCreer => 'Create product';

  @override
  String get produitEnStock => 'in stock';

  @override
  String get produitHistorique => 'Movement history';

  @override
  String get produitModifier => 'Edit product';

  @override
  String get produitNouveau => 'New product';

  @override
  String get produitPrixAchat => 'Purchase price';

  @override
  String get produitPrixVente => 'Selling price';

  @override
  String get produitReference => 'Reference';

  @override
  String get produitRestaurerLe => 'Restore the product';

  @override
  String get produitSectionInfos => 'Information';

  @override
  String get produitSectionPrix => 'Prices';

  @override
  String get produitSectionStock => 'Stock';

  @override
  String get produitSeuilAide =>
      'Alert when stock drops to this level. Empty = default setting.';

  @override
  String get produitSeuilChamp => 'Alert threshold';

  @override
  String get produitSeuilDefaut => 'Default alert threshold';

  @override
  String get produitStockActuel => 'Current stock';

  @override
  String produitStockActuelDe(String nom, String stock) {
    return '$nom — current stock: $stock';
  }

  @override
  String get produitStockDepart => 'Initial stock';

  @override
  String get produitStockSuffisant => 'Enough stock';

  @override
  String get produitsAjouterPremier => 'Tap “+” to add your first product.';

  @override
  String get produitsAucunCorrespond => 'No product matches.';

  @override
  String get produitsAucunPourLeMoment => 'No products yet.';

  @override
  String get produitsBoutonProduit => 'Product';

  @override
  String get produitsCategories => 'Categories';

  @override
  String produitsCompte(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products',
      one: '1 product',
      zero: '0 products',
    );
    return '$_temp0';
  }

  @override
  String get produitsEssayerAutre => 'Try another search or remove a filter.';

  @override
  String get produitsFiltrerCategorie => 'Filter by category';

  @override
  String get produitsRecherche => 'Search for a product';

  @override
  String get produitsTitreArchives => 'Archived products';

  @override
  String get produitsToutesCategories => 'All categories';

  @override
  String get produitsVoirActifs => 'Show active products';

  @override
  String get produitsVoirArchives => 'Show archives';

  @override
  String get rapportsAReappro => 'To reorder';

  @override
  String get rapportsAnciennete0 => 'today';

  @override
  String get rapportsAnciennete1 => 'yesterday';

  @override
  String rapportsAncienneteN(int n) {
    return '$n days ago';
  }

  @override
  String get rapportsAnnulees => 'Cancelled sales';

  @override
  String get rapportsAucunDebiteur => 'No customer owes money.';

  @override
  String get rapportsAucuneVente => 'No sales in this period.';

  @override
  String get rapportsChoisir => 'Choose';

  @override
  String get rapportsClientsDoivent => 'Customers who owe';

  @override
  String rapportsDetteLigne(int n, String anciennete) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n debts',
      one: '1 debt',
    );
    return '$_temp0 · oldest: $anciennete';
  }

  @override
  String rapportsDontRemb(String montant) {
    return 'including $montant of debt repayments';
  }

  @override
  String rapportsDuAu(String du, String au) {
    return 'From $du to $au';
  }

  @override
  String get rapportsEncParMode => 'Collections by method';

  @override
  String get rapportsEncaisse => 'Collected in the period';

  @override
  String get rapportsExporter => 'Export';

  @override
  String rapportsExporterEn(String format) {
    return 'Export as $format';
  }

  @override
  String rapportsLe(String date) {
    return 'On $date';
  }

  @override
  String get rapportsMarge => 'Potential margin';

  @override
  String rapportsNbVentes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get rapportsOngletDettes => 'Debts';

  @override
  String get rapportsPanierMoyen => 'Average basket';

  @override
  String get rapportsParProduit => 'By product';

  @override
  String get rapportsParVendeur => 'By seller';

  @override
  String get rapportsPeriode7j => '7 days';

  @override
  String get rapportsPeriodeMois => 'This month';

  @override
  String get rapportsPeriodePerso => 'Custom';

  @override
  String get rapportsProduitsEnStock => 'Products in stock';

  @override
  String get rapportsRemises => 'Discounts given';

  @override
  String rapportsSeuil(String seuil) {
    return 'Threshold: $seuil';
  }

  @override
  String get rapportsStockOk => 'All stock is above the thresholds.';

  @override
  String get rapportsStocksBas => 'Low stock';

  @override
  String get rapportsValeurAchat => 'Purchase value';

  @override
  String get rapportsValeurVente => 'Sales value';

  @override
  String get recuPaiements => 'Payments';

  @override
  String get recuPartagerFacture => 'Share the invoice (PDF)';

  @override
  String get recuPartagerRecu => 'Share the receipt (PDF)';

  @override
  String get recuPaye => 'Paid';

  @override
  String get recuRemise => 'Discount';

  @override
  String get recuResteAPayer => 'Balance due';

  @override
  String get recuSousTotal => 'Subtotal';

  @override
  String get recuTotalHt => 'Total excl. VAT';

  @override
  String get recuTotalTtc => 'Total incl. VAT';

  @override
  String recuTva(String taux) {
    return 'VAT ($taux %)';
  }

  @override
  String get recuTvaIncluse => 'VAT included';

  @override
  String get reglagesCategories => 'Product categories';

  @override
  String get reglagesCategoriesSous => 'Organize your catalog';

  @override
  String get reglagesEquipe => 'Team';

  @override
  String get reglagesEquipeSous => 'Employees, roles and access';

  @override
  String get reglagesGestion => 'Business management';

  @override
  String get reglagesParametresSous => 'Profile, VAT and invoice';

  @override
  String remboursementClientDoit(String client, String montant) {
    return '$client owes $montant';
  }

  @override
  String remboursementEnregistreReste(String montant, String reste) {
    return 'Repayment of $montant recorded. Remaining balance: $reste.';
  }

  @override
  String remboursementEnregistreSolde(String montant) {
    return 'Repayment of $montant recorded. The customer owes nothing more.';
  }

  @override
  String get remboursementEnregistrer => 'Save the repayment';

  @override
  String remboursementIlRestera(String montant) {
    return '$montant will remain to be paid.';
  }

  @override
  String get remboursementModePaiement => 'Payment method';

  @override
  String get remboursementMontantInvalide => 'Enter a whole amount in FCFA';

  @override
  String get remboursementMontantPositif => 'The amount must be greater than 0';

  @override
  String remboursementPlusQueDette(String montant) {
    return 'More than the debt: $montant';
  }

  @override
  String get remboursementSoldeTout => 'This amount settles the whole debt.';

  @override
  String get remboursementTitre => 'Repayment';

  @override
  String get remboursementToutSolder => 'Settle in full';

  @override
  String get remiseLigneChamp => 'Discount amount';

  @override
  String remiseLigneMax(String montant) {
    return 'At most $montant';
  }

  @override
  String remiseLigneTitre(String produit) {
    return 'Discount on $produit';
  }

  @override
  String get roleComptable => 'Accountant';

  @override
  String get roleMagasinier => 'Storekeeper';

  @override
  String get roleProprietaire => 'Owner';

  @override
  String get roleVendeur => 'Seller / Cashier';

  @override
  String get statutAnnulee => 'Cancelled';

  @override
  String get statutImpayee => 'Unpaid';

  @override
  String get statutPartielle => 'Partly paid';

  @override
  String get statutPayee => 'Paid';

  @override
  String syncAEnvoyer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sales to send',
      one: '1 sale to send',
    );
    return '$_temp0';
  }

  @override
  String syncAVerifier(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sales to check',
      one: '1 sale to check',
    );
    return '$_temp0';
  }

  @override
  String get syncAbandonner => 'Abandon';

  @override
  String get syncAbandonnerMessage =>
      'It was not saved on the server: it disappears from this device and the stock is not changed.';

  @override
  String get syncAbandonnerTitre => 'Abandon this sale?';

  @override
  String get syncConflitExplication =>
      'The server refused this sale. Fix the cause (for example restock the item) then try again, or abandon it.';

  @override
  String get syncConnecte => 'Connected to the server';

  @override
  String syncCreeLe(String date) {
    return 'Made on $date';
  }

  @override
  String syncDerniere(String date) {
    return 'Last synchronization: $date';
  }

  @override
  String get syncEnCours => 'Synchronizing…';

  @override
  String get syncEtatAttente => 'Waiting';

  @override
  String get syncEtatConflit => 'To check';

  @override
  String get syncHorsLigne => 'Offline';

  @override
  String syncHorsLigneAttente(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sales waiting',
      one: '1 sale waiting',
    );
    return 'Offline · $_temp0';
  }

  @override
  String get syncJamais => 'Not synchronized yet';

  @override
  String get syncMaintenant => 'Synchronize now';

  @override
  String syncPaye(String paye) {
    return 'Paid: $paye';
  }

  @override
  String syncPayeReste(String paye, String reste) {
    return 'Paid: $paye · $reste remaining';
  }

  @override
  String get syncReessayer => 'Try again';

  @override
  String get syncTitre => 'Synchronization';

  @override
  String get syncToutAJour => 'Everything is synchronized';

  @override
  String get syncToutAJourAide =>
      'Sales made without a connection will appear here until they are sent.';

  @override
  String syncVenteTitre(String montant) {
    return 'Sale of $montant';
  }

  @override
  String get uniteBouteille => 'bottle';

  @override
  String get uniteCarton => 'carton';

  @override
  String get uniteLitre => 'liter';

  @override
  String get uniteMetre => 'meter';

  @override
  String get unitePaquet => 'pack';

  @override
  String get unitePiece => 'piece';

  @override
  String get uniteSac => 'bag';

  @override
  String get venteAnnulee => 'Sale cancelled';

  @override
  String venteAnnuleeMotif(String motif) {
    return 'Sale cancelled: $motif';
  }

  @override
  String get venteAnnulerBouton => 'Cancel the sale';

  @override
  String get venteAnnulerMessage =>
      'The items go back into stock and any debt is cancelled. The sale remains viewable.';

  @override
  String get venteAnnulerTitre => 'Cancel this sale?';

  @override
  String get venteEnregistree => 'Sale recorded';

  @override
  String get venteGarder => 'Keep the sale';

  @override
  String venteHorsLigneMessage(String montant) {
    return '$montant: the sale is kept on this device and will be sent as soon as the connection is back.';
  }

  @override
  String get venteHorsLigneOk => 'Got it';

  @override
  String get venteHorsLigneTitre => 'Sale saved offline';

  @override
  String get venteMotifCourt => 'Explain the reason (3 characters minimum)';

  @override
  String get venteTitreDefaut => 'Sale';

  @override
  String get ventesAEnvoyer => 'To send';

  @override
  String get ventesAEnvoyerAide => 'Made offline, not yet saved on the server';

  @override
  String get ventesAppuyerVendre => 'Tap “Sell” to record the first one.';

  @override
  String get ventesAucune => 'No sales yet.';

  @override
  String get ventesAucuneAnnulee => 'No cancelled sales.';

  @override
  String get ventesEncaisseAujourdhui => 'Collected today';

  @override
  String get ventesEncaissementsIndispo => 'Collections unavailable';

  @override
  String ventesRefRecu(String mode, String ref) {
    return '$mode · ref. $ref';
  }

  @override
  String ventesSeulesRecentes(int n) {
    return 'Only the $n most recent sales are shown.';
  }

  @override
  String get ventesVendre => 'Sell';

  @override
  String get connexionExemple => 'example@mail.com';

  @override
  String get connexionPasDeCompte => 'Don\'t have an account yet?';

  @override
  String get homeTableauDeBord => 'Dashboard';

  @override
  String get homeVentesDuJour => 'Today\'s sales';

  @override
  String get homeProduits => 'Products';

  @override
  String homeStockTotal(String n) {
    return 'Total stock: $n';
  }

  @override
  String get homeClients => 'Customers';

  @override
  String homeDettesARelancer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n debts to chase',
      one: '1 debt to chase',
    );
    return '$_temp0';
  }

  @override
  String get homeDettesEnCours => 'Outstanding debts';

  @override
  String homeNClients(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String alertesSousSeuil(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products below the alert threshold',
      one: '1 product below the alert threshold',
    );
    return '$_temp0';
  }

  @override
  String get reglagesProfil => 'Business profile';

  @override
  String get reglagesProfilSous => 'Name, logo, tax ID, address';

  @override
  String get reglagesEquipeRoles => 'Employees and roles';

  @override
  String get reglagesEquipeRolesSous => 'Seller, storekeeper, accountant';

  @override
  String get reglagesTaxes => 'Taxes and invoices';

  @override
  String get reglagesTaxesSous => 'VAT, numbering, template';

  @override
  String get reglagesLangue => 'Currency and language';

  @override
  String get reglagesAlertes => 'Stock alerts';

  @override
  String get reglagesAlertesSous => 'Default threshold, debt delay';

  @override
  String get reglagesAbonnement => 'My subscription';

  @override
  String get reglagesAbonnementSous => 'Plan, due date, payment';

  @override
  String get reglagesSauvegarde => 'Backup and export';

  @override
  String get reglagesSauvegardeSous => 'Download my data';

  @override
  String get communFermer => 'Close';

  @override
  String get reglagesTitre => 'Settings';

  @override
  String caisseClient(String nom) {
    return 'Customer: $nom';
  }

  @override
  String get caisseComptoir => 'walk-in';

  @override
  String caisseNArticles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String caisseRemiseMontant(String montant) {
    return 'Discount: $montant';
  }

  @override
  String get caisseTotal => 'Total';

  @override
  String get caisseMobileMoney => 'Mobile Money';

  @override
  String get caisseCredit => 'Credit';

  @override
  String get caisseEncaisser => 'Charge';

  @override
  String get produitsEntreeStock => 'Stock entry';

  @override
  String produitsValeur(String v) {
    return 'Value: $v';
  }

  @override
  String produitRef(String ref) {
    return 'Ref. $ref';
  }

  @override
  String get etatEnStock => 'In stock';

  @override
  String get clientsTitre => 'Customers and debts';

  @override
  String clientsResumeEcheances(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n customers',
      one: '1 customer',
    );
    String _temp1 = intl.Intl.pluralLogic(
      m,
      locale: localeName,
      other: '$m overdue dates',
      one: '1 overdue date',
      zero: 'no overdue date',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String clientDernierAchat(String quand) {
    return 'Last purchase: $quand';
  }

  @override
  String get clientAucunAchat => 'No purchase';

  @override
  String get quandAujourdhui => 'today';

  @override
  String get quandHier => 'yesterday';

  @override
  String quandJours(int n) {
    return '$n d';
  }

  @override
  String quandSemaines(int n) {
    return '$n wk';
  }

  @override
  String quandMois(int n) {
    return '$n mo';
  }

  @override
  String get statutEnRetard => 'Overdue';

  @override
  String get statutEcheanceProche => 'Due soon';

  @override
  String get statutEnCours => 'Ongoing';

  @override
  String get statutAJour => 'Up to date';

  @override
  String get communRetour => 'Back';

  @override
  String get ficheSoldeDette => 'Debt balance';

  @override
  String ficheDejaRembourse(String paye, String total) {
    return '$paye already repaid out of $total';
  }

  @override
  String get ficheRelancer => 'Remind';

  @override
  String get ficheRembourser => 'Repay';

  @override
  String get ficheOngletAchats => 'Purchases';

  @override
  String get ficheOngletDettes => 'Debts';

  @override
  String get ficheOngletPaiements => 'Payments';

  @override
  String get ficheAchatCredit => 'Credit purchase';

  @override
  String get ficheAchat => 'Purchase';

  @override
  String get ficheSoldee => 'Settled';

  @override
  String get ficheAucunPaiement => 'No payment recorded.';

  @override
  String ficheRelanceMessage(String nom, String montant, String entreprise) {
    return 'Hello $nom, you still owe $montant to $entreprise. Thank you!';
  }

  @override
  String get rapportsOngletMarges => 'Margins';

  @override
  String get rapportsOngletCaisse => 'Cash';

  @override
  String get rapportsExcel => 'Excel';

  @override
  String get rapportsExporterPdf => 'Export as PDF';

  @override
  String get rapportsVentesDuJour => 'Today\'s sales';

  @override
  String rapportsVentesSur(int n) {
    return 'Sales over $n days';
  }

  @override
  String get rapportsMeilleursProduits => 'Best products';

  @override
  String get rapportsCoutAchat => 'Purchase cost';

  @override
  String get rapportsTauxMarge => 'Margin rate';

  @override
  String rapportsTauxLigne(String t) {
    return 'Margin rate: $t%';
  }

  @override
  String get clotureTotalEncaisse => 'Total collected';

  @override
  String get clotureEspecesAttendues => 'Expected cash';

  @override
  String get clotureACredit => 'Credit sales';

  @override
  String get clotureEspecesComptees => 'Cash counted';

  @override
  String clotureEcart(String v) {
    return 'Difference: $v';
  }

  @override
  String get clotureEcartNul => 'Cash matches';

  @override
  String get reglagesCloture => 'Cash closing';

  @override
  String get reglagesClotureSous => 'What came into the till today';

  @override
  String get produitNomExemple => 'E.g. product name';

  @override
  String get produitReferenceAuto => 'Auto';

  @override
  String get produitChoisirCategorie => 'Choose a category';

  @override
  String get produitEnregistrerBouton => 'Save the product';

  @override
  String get photoAjouter => 'Add a photo';

  @override
  String get photoFacultatif => 'Optional';

  @override
  String recuFactureDate(String numero, String date) {
    return 'Invoice $numero · $date';
  }

  @override
  String recuDateHeure(String jour, String heure) {
    return '$jour at $heure';
  }

  @override
  String get recuVendeur => 'Seller';

  @override
  String get recuModePaiement => 'Payment method';

  @override
  String recuTvaIncluseLigne(String taux) {
    return 'VAT included ($taux%)';
  }

  @override
  String recuPaiementLigne(String mode) {
    return 'Payment: $mode';
  }

  @override
  String recuEcheance(String date) {
    return 'Due: $date';
  }

  @override
  String get recuPartagerWhatsapp => 'Share on WhatsApp';

  @override
  String get recuImprimer => 'Print / PDF';

  @override
  String get recuEncaisserReste => 'Collect the balance';

  @override
  String get recuPartager => 'Share';

  @override
  String get recuAnnulationInfo =>
      'Cancelling requires a reason and puts the items back in stock.';

  @override
  String get ajusterPerte => 'Loss';

  @override
  String get ajusterCorrection => 'Correction';

  @override
  String get ajusterTypeTitre => 'Adjustment type';

  @override
  String get ajusterQuantiteConstatee => 'Counted quantity';

  @override
  String ajusterEcart(String v) {
    return 'Difference: $v';
  }

  @override
  String get ajusterStockActuel => 'Current stock';

  @override
  String get ajusterMotifExemple => 'E.g. damaged item, counting error';

  @override
  String get ajusterTraceInfo =>
      'Saved with your name, the date and the time. The movement cannot be edited.';

  @override
  String get inscriptionNomExemple => 'E.g. your business name';

  @override
  String get inscriptionTypeActivite => 'Type of business';

  @override
  String get inscriptionTelephone => 'Phone or e-mail';

  @override
  String get inscriptionNomPrenom => 'First and last name';

  @override
  String get inscriptionMotDePasseAide => 'At least 8 characters';

  @override
  String get inscriptionConditions => 'I accept the terms of use';

  @override
  String get activiteBoutique => 'Shop';

  @override
  String get activiteBoulangerie => 'Bakery';

  @override
  String get activiteQuincaillerie => 'Hardware store';

  @override
  String get activiteAutre => 'Other';

  @override
  String get inscriptionTitre => 'Create your business';

  @override
  String get reglagesEssaiGratuit => 'Free trial';

  @override
  String get reglagesJournal => 'Activity log';

  @override
  String get reglagesJournalSous => 'Who did what, and when';

  @override
  String get journalTitre => 'Activity log';

  @override
  String get journalVide => 'No activity recorded yet.';

  @override
  String get journalChargerPlus => 'Show more';

  @override
  String get journalSysteme => 'AfriStock';

  @override
  String get journalParAdmin => 'AfriStock team';

  @override
  String journalVenteDetail(String numero, String montant) {
    return '$numero · $montant';
  }

  @override
  String journalMotif(String motif) {
    return 'Reason: $motif';
  }

  @override
  String get journalAction_inscription => 'Created the company account';

  @override
  String get journalAction_connexion => 'Signed in';

  @override
  String get journalAction_mot_de_passe_reinitialise => 'Password reset';

  @override
  String get journalAction_vente_creee => 'Sale recorded';

  @override
  String get journalAction_vente_annulee => 'Sale cancelled';

  @override
  String get journalAction_remboursement_enregistre =>
      'Debt repayment recorded';

  @override
  String get journalAction_client_cree => 'Customer added';

  @override
  String get journalAction_client_modifie => 'Customer updated';

  @override
  String get journalAction_produit_cree => 'Product added';

  @override
  String get journalAction_produit_modifie => 'Product updated';

  @override
  String get journalAction_produit_archive => 'Product archived';

  @override
  String get journalAction_produit_photo => 'Product photo changed';

  @override
  String get journalAction_logo_modifie => 'Company logo changed';

  @override
  String get journalAction_parametres_modifies => 'Company settings changed';

  @override
  String get journalAction_employe_cree => 'Employee added';

  @override
  String get journalAction_employe_modifie => 'Employee updated';

  @override
  String get journalAction_entreprise_suspendue => 'Account suspended';

  @override
  String get journalAction_entreprise_reactivee => 'Account reactivated';

  @override
  String get journalAction_abonnement_modifie => 'Subscription changed';

  @override
  String journalAction_autre(String code) {
    return 'Action: $code';
  }
}
