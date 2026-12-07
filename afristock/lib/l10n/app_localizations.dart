import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @abonnementCopie.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} copié'**
  String abonnementCopie(String valeur);

  /// No description provided for @abonnementCopier.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get abonnementCopier;

  /// No description provided for @abonnementEnvoyerWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer sur WhatsApp'**
  String get abonnementEnvoyerWhatsapp;

  /// No description provided for @abonnementEtape1.
  ///
  /// In fr, this message translates to:
  /// **'Envoyez le montant du plan choisi à l\'un de ces numéros :'**
  String get abonnementEtape1;

  /// No description provided for @abonnementEtape1Montant.
  ///
  /// In fr, this message translates to:
  /// **'Envoyez {montant} (plan {plan}) à l\'un de ces numéros :'**
  String abonnementEtape1Montant(String montant, String plan);

  /// No description provided for @abonnementEtape2.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez cette référence dans le message du transfert :'**
  String get abonnementEtape2;

  /// No description provided for @abonnementEtape3.
  ///
  /// In fr, this message translates to:
  /// **'Envoyez la capture du paiement par WhatsApp.'**
  String get abonnementEtape3;

  /// No description provided for @abonnementEtape3SansWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Gardez la capture du paiement : elle sert de preuve.'**
  String get abonnementEtape3SansWhatsapp;

  /// No description provided for @abonnementEtape4.
  ///
  /// In fr, this message translates to:
  /// **'Votre abonnement est prolongé dès que le paiement est vérifié.'**
  String get abonnementEtape4;

  /// No description provided for @abonnementExpireMessage.
  ///
  /// In fr, this message translates to:
  /// **'Vos données sont conservées. Payez votre abonnement ci-dessous : l\'accès revient dès que le paiement est vérifié.'**
  String get abonnementExpireMessage;

  /// No description provided for @abonnementExpireTitre.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement expiré'**
  String get abonnementExpireTitre;

  /// No description provided for @abonnementMessageWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, voici mon paiement d\'abonnement AfriStock.\nEntreprise : {entreprise}\nRéférence : {reference}\nPlan : {plan}'**
  String abonnementMessageWhatsapp(
    String entreprise,
    String reference,
    String plan,
  );

  /// No description provided for @abonnementParMois.
  ///
  /// In fr, this message translates to:
  /// **'{montant} / mois'**
  String abonnementParMois(String montant);

  /// No description provided for @abonnementPasDeMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Les numéros de paiement ne sont pas encore renseignés. Contactez l\'équipe AfriStock pour renouveler votre abonnement.'**
  String get abonnementPasDeMoyen;

  /// No description provided for @abonnementPasDeMoyenTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paiement bientôt disponible'**
  String get abonnementPasDeMoyenTitre;

  /// No description provided for @abonnementPayerTitre.
  ///
  /// In fr, this message translates to:
  /// **'Comment payer'**
  String get abonnementPayerTitre;

  /// No description provided for @abonnementSaspayTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paiement sécurisé avec SasPay'**
  String get abonnementSaspayTitre;

  /// No description provided for @abonnementSaspayDescription.
  ///
  /// In fr, this message translates to:
  /// **'Payez par Mobile Money ou carte. Votre abonnement est activé après confirmation du paiement.'**
  String get abonnementSaspayDescription;

  /// No description provided for @abonnementSaspayPayer.
  ///
  /// In fr, this message translates to:
  /// **'Payer {montant} avec SasPay'**
  String abonnementSaspayPayer(Object montant);

  /// No description provided for @abonnementSaspayVerifier.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai payé — vérifier'**
  String get abonnementSaspayVerifier;

  /// No description provided for @abonnementSaspayEnAttente.
  ///
  /// In fr, this message translates to:
  /// **'Paiement en attente. Validez la demande sur votre téléphone puis vérifiez à nouveau.'**
  String get abonnementSaspayEnAttente;

  /// No description provided for @abonnementSaspayConfirme.
  ///
  /// In fr, this message translates to:
  /// **'Paiement confirmé. Votre abonnement est activé.'**
  String get abonnementSaspayConfirme;

  /// No description provided for @abonnementSaspayExpire.
  ///
  /// In fr, this message translates to:
  /// **'Cette session de paiement a expiré. Vous pouvez en démarrer une nouvelle.'**
  String get abonnementSaspayExpire;

  /// No description provided for @abonnementSaspayEchec.
  ///
  /// In fr, this message translates to:
  /// **'Le paiement n\'a pas abouti. Vous pouvez réessayer.'**
  String get abonnementSaspayEchec;

  /// No description provided for @abonnementSaspayOuvertureErreur.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir la page de paiement SasPay.'**
  String get abonnementSaspayOuvertureErreur;

  /// No description provided for @abonnementSaspayPrixTitre.
  ///
  /// In fr, this message translates to:
  /// **'Tarif à configurer'**
  String get abonnementSaspayPrixTitre;

  /// No description provided for @abonnementSaspayPrix.
  ///
  /// In fr, this message translates to:
  /// **'Le prix de ce plan n\'est pas encore défini. Contactez l\'équipe AfriStock.'**
  String get abonnementSaspayPrix;

  /// No description provided for @abonnementSaspayProprietaireTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paiement réservé au propriétaire'**
  String get abonnementSaspayProprietaireTitre;

  /// No description provided for @abonnementSaspayProprietaire.
  ///
  /// In fr, this message translates to:
  /// **'Demandez au propriétaire de l\'entreprise d\'effectuer ou de renouveler le paiement.'**
  String get abonnementSaspayProprietaire;

  /// No description provided for @abonnementSupportTitre.
  ///
  /// In fr, this message translates to:
  /// **'Besoin d\'aide ?'**
  String get abonnementSupportTitre;

  /// No description provided for @abonnementSupportDescription.
  ///
  /// In fr, this message translates to:
  /// **'Un souci avec votre abonnement ou votre paiement ? Contactez-nous.'**
  String get abonnementSupportDescription;

  /// No description provided for @abonnementSupportWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Écrire sur WhatsApp'**
  String get abonnementSupportWhatsapp;

  /// No description provided for @abonnementSupportEmail.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un e-mail'**
  String get abonnementSupportEmail;

  /// No description provided for @abonnementSupportOuvertureErreur.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir l\'application de messagerie. Utilisez les coordonnées affichées.'**
  String get abonnementSupportOuvertureErreur;

  /// No description provided for @abonnementSupportMessageWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, j\'ai besoin d\'aide concernant mon abonnement AfriStock.'**
  String get abonnementSupportMessageWhatsapp;

  /// No description provided for @abonnementSupportEmailSujet.
  ///
  /// In fr, this message translates to:
  /// **'Assistance abonnement AfriStock'**
  String get abonnementSupportEmailSujet;

  /// No description provided for @abonnementSupportEmailMessage.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour,\n\nJ\'ai besoin d\'aide concernant mon abonnement AfriStock.\n\nMerci.'**
  String get abonnementSupportEmailMessage;

  /// No description provided for @abonnementPlanActuel.
  ///
  /// In fr, this message translates to:
  /// **'Actuel'**
  String get abonnementPlanActuel;

  /// No description provided for @abonnementPlansTitre.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre plan'**
  String get abonnementPlansTitre;

  /// No description provided for @abonnementPrixSurDemande.
  ///
  /// In fr, this message translates to:
  /// **'Prix sur demande'**
  String get abonnementPrixSurDemande;

  /// No description provided for @abonnementProduits.
  ///
  /// In fr, this message translates to:
  /// **'{n} produits'**
  String abonnementProduits(String n);

  /// No description provided for @abonnementProduitsIllimites.
  ///
  /// In fr, this message translates to:
  /// **'Produits illimités'**
  String get abonnementProduitsIllimites;

  /// No description provided for @abonnementReference.
  ///
  /// In fr, this message translates to:
  /// **'Votre référence'**
  String get abonnementReference;

  /// No description provided for @abonnementRetourConnexion.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get abonnementRetourConnexion;

  /// No description provided for @abonnementStatutEnRetard.
  ///
  /// In fr, this message translates to:
  /// **'En retard de paiement'**
  String get abonnementStatutEnRetard;

  /// No description provided for @abonnementStatutExpire.
  ///
  /// In fr, this message translates to:
  /// **'Expiré'**
  String get abonnementStatutExpire;

  /// No description provided for @abonnementTermineLe.
  ///
  /// In fr, this message translates to:
  /// **'Terminé le {date}'**
  String abonnementTermineLe(String date);

  /// No description provided for @abonnementTitre.
  ///
  /// In fr, this message translates to:
  /// **'Mon abonnement'**
  String get abonnementTitre;

  /// No description provided for @abonnementTitulaire.
  ///
  /// In fr, this message translates to:
  /// **'Au nom de {nom}'**
  String abonnementTitulaire(String nom);

  /// No description provided for @abonnementUtilisateurs.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 utilisateur} other{{n} utilisateurs}}'**
  String abonnementUtilisateurs(int n);

  /// No description provided for @abonnementUtilisateursIllimites.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs illimités'**
  String get abonnementUtilisateursIllimites;

  /// No description provided for @abonnementValableJusquau.
  ///
  /// In fr, this message translates to:
  /// **'Valable jusqu\'au {date}'**
  String abonnementValableJusquau(String date);

  /// No description provided for @abonnementWhatsappImpossible.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp n\'a pas pu s\'ouvrir. Écrivez au {numero}.'**
  String abonnementWhatsappImpossible(String numero);

  /// No description provided for @accueilAbonnementFin.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =0{Votre abonnement se termine aujourd\'hui.} =1{Votre abonnement se termine demain.} other{Votre abonnement se termine dans {n} jours.}}'**
  String accueilAbonnementFin(int n);

  /// No description provided for @accueilRenouveler.
  ///
  /// In fr, this message translates to:
  /// **'Renouveler'**
  String get accueilRenouveler;

  /// No description provided for @ajusterCasse.
  ///
  /// In fr, this message translates to:
  /// **'Casse'**
  String get ajusterCasse;

  /// No description provided for @ajusterEnregistrer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer l\'ajustement'**
  String get ajusterEnregistrer;

  /// No description provided for @ajusterInventaire.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire'**
  String get ajusterInventaire;

  /// No description provided for @ajusterMotif.
  ///
  /// In fr, this message translates to:
  /// **'Motif (obligatoire)'**
  String get ajusterMotif;

  /// No description provided for @ajusterQuantitePerdue.
  ///
  /// In fr, this message translates to:
  /// **'Quantité perdue ou cassée'**
  String get ajusterQuantitePerdue;

  /// No description provided for @ajusterStockCompte.
  ///
  /// In fr, this message translates to:
  /// **'Stock réellement compté'**
  String get ajusterStockCompte;

  /// No description provided for @ajusterTitre.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster le stock'**
  String get ajusterTitre;

  /// No description provided for @alertesASurveiller.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 produit à surveiller} other{{n} produits à surveiller}}'**
  String alertesASurveiller(int n);

  /// No description provided for @alertesAucune.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit en rupture ou sous le seuil.'**
  String get alertesAucune;

  /// No description provided for @alertesEnRupture.
  ///
  /// In fr, this message translates to:
  /// **'{n} en rupture'**
  String alertesEnRupture(int n);

  /// No description provided for @alertesIndisponibles.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de stock indisponibles'**
  String get alertesIndisponibles;

  /// No description provided for @alertesStockBas.
  ///
  /// In fr, this message translates to:
  /// **'{n} stock bas'**
  String alertesStockBas(int n);

  /// No description provided for @alertesStockOk.
  ///
  /// In fr, this message translates to:
  /// **'Stock en ordre'**
  String get alertesStockOk;

  /// No description provided for @alertesVerification.
  ///
  /// In fr, this message translates to:
  /// **'Vérification du stock…'**
  String get alertesVerification;

  /// No description provided for @appNom.
  ///
  /// In fr, this message translates to:
  /// **'AfriStock'**
  String get appNom;

  /// No description provided for @aucunMouvement.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement.'**
  String get aucunMouvement;

  /// No description provided for @authSlogan.
  ///
  /// In fr, this message translates to:
  /// **'Gérez votre commerce, simplement.'**
  String get authSlogan;

  /// No description provided for @boutonCreerEntreprise.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon entreprise'**
  String get boutonCreerEntreprise;

  /// No description provided for @boutonDejaUnCompte.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai déjà un compte'**
  String get boutonDejaUnCompte;

  /// No description provided for @boutonEssaiGratuit.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer l\'essai gratuit'**
  String get boutonEssaiGratuit;

  /// No description provided for @boutonRenouveler.
  ///
  /// In fr, this message translates to:
  /// **'Renouveler mon abonnement'**
  String get boutonRenouveler;

  /// No description provided for @boutonSeConnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get boutonSeConnecter;

  /// No description provided for @caisseAjouterPanier.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter au panier'**
  String get caisseAjouterPanier;

  /// No description provided for @caisseAucunProduit.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit à vendre.'**
  String get caisseAucunProduit;

  /// No description provided for @caisseAutreNom.
  ///
  /// In fr, this message translates to:
  /// **'Essayez un autre nom ou une référence.'**
  String get caisseAutreNom;

  /// No description provided for @caisseCreerProduits.
  ///
  /// In fr, this message translates to:
  /// **'Créez d\'abord vos produits dans l\'onglet Produits.'**
  String get caisseCreerProduits;

  /// No description provided for @caisseDisponible.
  ///
  /// In fr, this message translates to:
  /// **'Disponible : {stock}'**
  String caisseDisponible(String stock);

  /// No description provided for @caissePrecisezProduits.
  ///
  /// In fr, this message translates to:
  /// **'Précisez la recherche pour voir les autres produits.'**
  String get caissePrecisezProduits;

  /// No description provided for @caisseQuantite.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get caisseQuantite;

  /// No description provided for @caisseRecherche.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un produit'**
  String get caisseRecherche;

  /// No description provided for @caisseResteSeulement.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'en reste que {stock}'**
  String caisseResteSeulement(String stock);

  /// No description provided for @caisseRuptureStock.
  ///
  /// In fr, this message translates to:
  /// **'Rupture de stock'**
  String get caisseRuptureStock;

  /// No description provided for @caisseStockDe.
  ///
  /// In fr, this message translates to:
  /// **'Stock : {stock}'**
  String caisseStockDe(String stock);

  /// No description provided for @caisseTitre.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle vente'**
  String get caisseTitre;

  /// No description provided for @caisseVider.
  ///
  /// In fr, this message translates to:
  /// **'Vider'**
  String get caisseVider;

  /// No description provided for @caisseVoirPanier.
  ///
  /// In fr, this message translates to:
  /// **'Voir le panier'**
  String get caisseVoirPanier;

  /// No description provided for @categorieBouton.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get categorieBouton;

  /// No description provided for @categorieNouvelle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get categorieNouvelle;

  /// No description provided for @categorieProduitsConserves.
  ///
  /// In fr, this message translates to:
  /// **'Les {n} produits de cette catégorie seront conservés, sans catégorie.'**
  String categorieProduitsConserves(int n);

  /// No description provided for @categorieRenommer.
  ///
  /// In fr, this message translates to:
  /// **'Renommer la catégorie'**
  String get categorieRenommer;

  /// No description provided for @categorieSupprimerTitre.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {nom} » ?'**
  String categorieSupprimerTitre(String nom);

  /// No description provided for @categorieVide.
  ///
  /// In fr, this message translates to:
  /// **'Cette catégorie est vide.'**
  String get categorieVide;

  /// No description provided for @categoriesAucune.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie.\\nAppuyez sur « Catégorie » pour en créer une.'**
  String get categoriesAucune;

  /// No description provided for @champIdentifiant.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou téléphone'**
  String get champIdentifiant;

  /// No description provided for @champMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get champMotDePasse;

  /// No description provided for @champMotDePasse8.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe (8 caractères minimum)'**
  String get champMotDePasse8;

  /// No description provided for @champNomEntreprise.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'entreprise'**
  String get champNomEntreprise;

  /// No description provided for @champVotreNom.
  ///
  /// In fr, this message translates to:
  /// **'Votre nom'**
  String get champVotreNom;

  /// No description provided for @clientAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Adresse (facultatif)'**
  String get clientAdresse;

  /// No description provided for @clientAdresseSimple.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get clientAdresseSimple;

  /// No description provided for @clientAucunTrouve.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client trouvé.'**
  String get clientAucunTrouve;

  /// No description provided for @clientBouton.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get clientBouton;

  /// No description provided for @clientChampNom.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou entreprise'**
  String get clientChampNom;

  /// No description provided for @clientChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un client'**
  String get clientChoisir;

  /// No description provided for @clientCreer.
  ///
  /// In fr, this message translates to:
  /// **'Créer le client'**
  String get clientCreer;

  /// No description provided for @clientCreerEtChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Créer et choisir'**
  String get clientCreerEtChoisir;

  /// No description provided for @clientDePassage.
  ///
  /// In fr, this message translates to:
  /// **'Client de passage'**
  String get clientDePassage;

  /// No description provided for @clientDoit.
  ///
  /// In fr, this message translates to:
  /// **'Doit {montant}'**
  String clientDoit(String montant);

  /// No description provided for @clientModifier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le client'**
  String get clientModifier;

  /// No description provided for @clientNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau client'**
  String get clientNouveau;

  /// No description provided for @clientPickerNomManquant.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom du client.'**
  String get clientPickerNomManquant;

  /// No description provided for @clientRechercher.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par nom ou téléphone'**
  String get clientRechercher;

  /// No description provided for @clientRetourListe.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la liste'**
  String get clientRetourListe;

  /// No description provided for @clientTelephoneAide.
  ///
  /// In fr, this message translates to:
  /// **'Utile pour le rappeler en cas de dette.'**
  String get clientTelephoneAide;

  /// No description provided for @clientTelephoneFacultatif.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone (facultatif)'**
  String get clientTelephoneFacultatif;

  /// No description provided for @clientTitreDefaut.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get clientTitreDefaut;

  /// No description provided for @clientsAPayer.
  ///
  /// In fr, this message translates to:
  /// **'à payer'**
  String get clientsAPayer;

  /// No description provided for @clientsARecevoir.
  ///
  /// In fr, this message translates to:
  /// **'À recevoir'**
  String get clientsARecevoir;

  /// No description provided for @clientsAjouterPremier.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur « Client » pour ajouter le premier.'**
  String get clientsAjouterPremier;

  /// No description provided for @clientsAucun.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client pour le moment.'**
  String get clientsAucun;

  /// No description provided for @clientsAucuneDette.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dette en cours'**
  String get clientsAucuneDette;

  /// No description provided for @clientsDettesReglees.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les dettes sont réglées.'**
  String get clientsDettesReglees;

  /// No description provided for @clientsFiltreDebiteurs.
  ///
  /// In fr, this message translates to:
  /// **'Avec dette'**
  String get clientsFiltreDebiteurs;

  /// No description provided for @clientsPersonneNeDoit.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client ne vous doit d\'argent.'**
  String get clientsPersonneNeDoit;

  /// No description provided for @clientsPrecisez.
  ///
  /// In fr, this message translates to:
  /// **'Précisez la recherche pour voir les autres clients.'**
  String get clientsPrecisez;

  /// No description provided for @clientsResume.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 client} other{{n} clients}} · {m, plural, =1{1 dette} other{{m} dettes}}'**
  String clientsResume(int n, int m);

  /// No description provided for @clientsTotalIndispo.
  ///
  /// In fr, this message translates to:
  /// **'Total des dettes indisponible'**
  String get clientsTotalIndispo;

  /// No description provided for @communAnnuler.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get communAnnuler;

  /// No description provided for @communAucune.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get communAucune;

  /// No description provided for @communChargementImpossible.
  ///
  /// In fr, this message translates to:
  /// **'Chargement impossible.'**
  String get communChargementImpossible;

  /// No description provided for @communConfirmer.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get communConfirmer;

  /// No description provided for @communEnregistrer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get communEnregistrer;

  /// No description provided for @communModifier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get communModifier;

  /// No description provided for @communNom.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get communNom;

  /// No description provided for @communObligatoire.
  ///
  /// In fr, this message translates to:
  /// **'Obligatoire'**
  String get communObligatoire;

  /// No description provided for @communReessayer.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get communReessayer;

  /// No description provided for @communRetirer.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get communRetirer;

  /// No description provided for @communSupprimer.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get communSupprimer;

  /// No description provided for @communValider.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get communValider;

  /// No description provided for @connexionMotDePasseOublie.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get connexionMotDePasseOublie;

  /// No description provided for @connexionSousTitre.
  ///
  /// In fr, this message translates to:
  /// **'Heureux de vous revoir. Entrez vos identifiants.'**
  String get connexionSousTitre;

  /// No description provided for @connexionTitre.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get connexionTitre;

  /// No description provided for @dashboardAucuneVente.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente sur la période'**
  String get dashboardAucuneVente;

  /// No description provided for @dashboardCa.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d\'affaires'**
  String get dashboardCa;

  /// No description provided for @dashboardIndisponible.
  ///
  /// In fr, this message translates to:
  /// **'Indicateurs indisponibles'**
  String get dashboardIndisponible;

  /// No description provided for @dashboardJoursCourt.
  ///
  /// In fr, this message translates to:
  /// **'{n} j'**
  String dashboardJoursCourt(int n);

  /// No description provided for @dashboardMeilleurs.
  ///
  /// In fr, this message translates to:
  /// **'Meilleurs produits · {n} jours'**
  String dashboardMeilleurs(int n);

  /// No description provided for @dashboardMesVentes.
  ///
  /// In fr, this message translates to:
  /// **'Mes ventes aujourd\'hui'**
  String get dashboardMesVentes;

  /// No description provided for @dashboardPanierMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Panier moyen {montant}'**
  String dashboardPanierMoyen(String montant);

  /// No description provided for @dashboardVsAvant.
  ///
  /// In fr, this message translates to:
  /// **'vs {n} jours avant'**
  String dashboardVsAvant(int n);

  /// No description provided for @dashboardVsHier.
  ///
  /// In fr, this message translates to:
  /// **'vs hier'**
  String get dashboardVsHier;

  /// No description provided for @deconnexionAttenteConfirmer.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get deconnexionAttenteConfirmer;

  /// No description provided for @deconnexionAttenteMessage.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 vente est gardée} other{{n} ventes sont gardées}} sur cet appareil et sera envoyée à votre prochaine connexion avec ce compte.'**
  String deconnexionAttenteMessage(int n);

  /// No description provided for @deconnexionAttenteTitre.
  ///
  /// In fr, this message translates to:
  /// **'Des ventes n\'ont pas été envoyées'**
  String get deconnexionAttenteTitre;

  /// No description provided for @dettesCarteARecevoir.
  ///
  /// In fr, this message translates to:
  /// **'À recevoir : {montant}'**
  String dettesCarteARecevoir(String montant);

  /// No description provided for @dettesCarteDebiteurs.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 client vous doit de l\'argent} other{{n} clients vous doivent de l\'argent}}'**
  String dettesCarteDebiteurs(int n);

  /// No description provided for @encaissementAjoutezProduits.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez des produits pour vendre.'**
  String get encaissementAjoutezProduits;

  /// No description provided for @encaissementArticles.
  ///
  /// In fr, this message translates to:
  /// **'Articles'**
  String get encaissementArticles;

  /// No description provided for @encaissementAucuneDette.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dette'**
  String get encaissementAucuneDette;

  /// No description provided for @encaissementClient.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get encaissementClient;

  /// No description provided for @encaissementClientAide.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif, obligatoire pour un crédit'**
  String get encaissementClientAide;

  /// No description provided for @encaissementCreditManque.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un client : une vente à crédit est une dette à son nom.'**
  String get encaissementCreditManque;

  /// No description provided for @encaissementCreditMessage.
  ///
  /// In fr, this message translates to:
  /// **'{montant} seront enregistrés comme dette de {client}.'**
  String encaissementCreditMessage(String montant, String client);

  /// No description provided for @encaissementCreditTitre.
  ///
  /// In fr, this message translates to:
  /// **'Vente à crédit'**
  String get encaissementCreditTitre;

  /// No description provided for @encaissementDoitDeja.
  ///
  /// In fr, this message translates to:
  /// **'Doit déjà {montant}'**
  String encaissementDoitDeja(String montant);

  /// No description provided for @encaissementEncaisserEn.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser en'**
  String get encaissementEncaisserEn;

  /// No description provided for @encaissementMixte.
  ///
  /// In fr, this message translates to:
  /// **'Paiement mixte (plusieurs modes)'**
  String get encaissementMixte;

  /// No description provided for @encaissementMontantPaye.
  ///
  /// In fr, this message translates to:
  /// **'Montant payé'**
  String get encaissementMontantPaye;

  /// No description provided for @encaissementMontantRecu.
  ///
  /// In fr, this message translates to:
  /// **'Montant reçu'**
  String get encaissementMontantRecu;

  /// No description provided for @encaissementPanier.
  ///
  /// In fr, this message translates to:
  /// **'Panier'**
  String get encaissementPanier;

  /// No description provided for @encaissementPanierVide.
  ///
  /// In fr, this message translates to:
  /// **'Le panier est vide.'**
  String get encaissementPanierVide;

  /// No description provided for @encaissementReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence de la transaction (facultatif)'**
  String get encaissementReference;

  /// No description provided for @encaissementRemiseAction.
  ///
  /// In fr, this message translates to:
  /// **'Remise sur cette ligne'**
  String get encaissementRemiseAction;

  /// No description provided for @encaissementRemiseLigne.
  ///
  /// In fr, this message translates to:
  /// **'Remise : − {montant}'**
  String encaissementRemiseLigne(String montant);

  /// No description provided for @encaissementRendu.
  ///
  /// In fr, this message translates to:
  /// **'Rendu de monnaie : {montant}'**
  String encaissementRendu(String montant);

  /// No description provided for @encaissementResteAvecClient.
  ///
  /// In fr, this message translates to:
  /// **'Reste {montant} : dette au nom de {client}.'**
  String encaissementResteAvecClient(String montant, String client);

  /// No description provided for @encaissementResteSansClient.
  ///
  /// In fr, this message translates to:
  /// **'Reste {montant} : choisissez un client pour l\'enregistrer en dette.'**
  String encaissementResteSansClient(String montant);

  /// No description provided for @encaissementRetirerClient.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le client'**
  String get encaissementRetirerClient;

  /// No description provided for @encaissementTitre.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser'**
  String get encaissementTitre;

  /// No description provided for @encaissementTotalAPayer.
  ///
  /// In fr, this message translates to:
  /// **'Total à payer'**
  String get encaissementTotalAPayer;

  /// No description provided for @encaissementTotalAPayerDe.
  ///
  /// In fr, this message translates to:
  /// **'Total à payer : {montant}'**
  String encaissementTotalAPayerDe(String montant);

  /// No description provided for @encaissementValiderPartiel.
  ///
  /// In fr, this message translates to:
  /// **'Valider (paiement partiel)'**
  String get encaissementValiderPartiel;

  /// No description provided for @encaissementValiderVente.
  ///
  /// In fr, this message translates to:
  /// **'Valider la vente'**
  String get encaissementValiderVente;

  /// No description provided for @entreeEnregistrer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer l\'entrée'**
  String get entreeEnregistrer;

  /// No description provided for @entreeNote.
  ///
  /// In fr, this message translates to:
  /// **'Note (fournisseur, bon de livraison…)'**
  String get entreeNote;

  /// No description provided for @entreePrixAchatUnitaire.
  ///
  /// In fr, this message translates to:
  /// **'Prix d\'achat unitaire'**
  String get entreePrixAchatUnitaire;

  /// No description provided for @entreeQuantiteRecue.
  ///
  /// In fr, this message translates to:
  /// **'Quantité reçue'**
  String get entreeQuantiteRecue;

  /// No description provided for @entreeTitre.
  ///
  /// In fr, this message translates to:
  /// **'Entrée de stock'**
  String get entreeTitre;

  /// No description provided for @equipeBoutonEmploye.
  ///
  /// In fr, this message translates to:
  /// **'Employé'**
  String get equipeBoutonEmploye;

  /// No description provided for @equipeCompteActif.
  ///
  /// In fr, this message translates to:
  /// **'Compte actif'**
  String get equipeCompteActif;

  /// No description provided for @equipeCreer.
  ///
  /// In fr, this message translates to:
  /// **'Créer l\'employé'**
  String get equipeCreer;

  /// No description provided for @equipeDesactive.
  ///
  /// In fr, this message translates to:
  /// **'Désactivé'**
  String get equipeDesactive;

  /// No description provided for @equipeIdentifiantAide.
  ///
  /// In fr, this message translates to:
  /// **'Servira d\'identifiant de connexion.'**
  String get equipeIdentifiantAide;

  /// No description provided for @equipeIdentifiantLigne.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant : {identifiant}'**
  String equipeIdentifiantLigne(String identifiant);

  /// No description provided for @equipeModifierNom.
  ///
  /// In fr, this message translates to:
  /// **'Modifier {nom}'**
  String equipeModifierNom(String nom);

  /// No description provided for @equipeNePeutPlus.
  ///
  /// In fr, this message translates to:
  /// **'Ne peut plus se connecter'**
  String get equipeNePeutPlus;

  /// No description provided for @equipeNouveauMdp.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe (facultatif)'**
  String get equipeNouveauMdp;

  /// No description provided for @equipeNouvelEmploye.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel employé'**
  String get equipeNouvelEmploye;

  /// No description provided for @equipePeutSeConnecter.
  ///
  /// In fr, this message translates to:
  /// **'Peut se connecter'**
  String get equipePeutSeConnecter;

  /// No description provided for @equipeRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get equipeRole;

  /// No description provided for @equipeRoleFixe.
  ///
  /// In fr, this message translates to:
  /// **'Rôle : {role} (non modifiable)'**
  String equipeRoleFixe(String role);

  /// No description provided for @erreurConnexionTitre.
  ///
  /// In fr, this message translates to:
  /// **'Oups, un souci de connexion'**
  String get erreurConnexionTitre;

  /// No description provided for @erreurIdentifiant.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre e-mail ou téléphone'**
  String get erreurIdentifiant;

  /// No description provided for @erreurIdentiqueStock.
  ///
  /// In fr, this message translates to:
  /// **'Identique au stock actuel : rien à ajuster'**
  String get erreurIdentiqueStock;

  /// No description provided for @erreurInconnue.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue.'**
  String get erreurInconnue;

  /// No description provided for @erreurMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre mot de passe'**
  String get erreurMotDePasse;

  /// No description provided for @erreurMotDePasse8.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères'**
  String get erreurMotDePasse8;

  /// No description provided for @erreurNomEntreprise.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom de l\'entreprise'**
  String get erreurNomEntreprise;

  /// No description provided for @erreurNombre.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un nombre'**
  String get erreurNombre;

  /// No description provided for @erreurNombrePositif.
  ///
  /// In fr, this message translates to:
  /// **'Nombre positif'**
  String get erreurNombrePositif;

  /// No description provided for @erreurQuantitePositive.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une quantité supérieure à 0'**
  String get erreurQuantitePositive;

  /// No description provided for @erreurReseau.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de joindre le serveur. Vérifiez votre connexion Internet.'**
  String get erreurReseau;

  /// No description provided for @erreurResteSeulement.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'en reste que {reste}'**
  String erreurResteSeulement(String reste);

  /// No description provided for @erreurServeurCode.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue ({code}).'**
  String erreurServeurCode(String code);

  /// No description provided for @erreurStockNegatif.
  ///
  /// In fr, this message translates to:
  /// **'Le stock ne peut pas être négatif'**
  String get erreurStockNegatif;

  /// No description provided for @erreurVotreNom.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre nom'**
  String get erreurVotreNom;

  /// No description provided for @etatRupture.
  ///
  /// In fr, this message translates to:
  /// **'Rupture'**
  String get etatRupture;

  /// No description provided for @etatStockBas.
  ///
  /// In fr, this message translates to:
  /// **'Stock bas'**
  String get etatStockBas;

  /// No description provided for @ficheAJour.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get ficheAJour;

  /// No description provided for @ficheAchats.
  ///
  /// In fr, this message translates to:
  /// **'Achats'**
  String get ficheAchats;

  /// No description provided for @ficheAucunAchat.
  ///
  /// In fr, this message translates to:
  /// **'Aucun achat pour le moment.'**
  String get ficheAucunAchat;

  /// No description provided for @ficheDetteLigne.
  ///
  /// In fr, this message translates to:
  /// **'{date} · sur {montant}'**
  String ficheDetteLigne(String date, String montant);

  /// No description provided for @ficheDetteLignePayee.
  ///
  /// In fr, this message translates to:
  /// **'{date} · sur {montant} · déjà payé {paye}'**
  String ficheDetteLignePayee(String date, String montant, String paye);

  /// No description provided for @ficheDettesARegler.
  ///
  /// In fr, this message translates to:
  /// **'Dettes à régler'**
  String get ficheDettesARegler;

  /// No description provided for @ficheDoitEncore.
  ///
  /// In fr, this message translates to:
  /// **'Doit encore'**
  String get ficheDoitEncore;

  /// No description provided for @ficheEncaisserRemboursement.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser un remboursement'**
  String get ficheEncaisserRemboursement;

  /// No description provided for @ficheHistoriqueAchats.
  ///
  /// In fr, this message translates to:
  /// **'Historique des achats'**
  String get ficheHistoriqueAchats;

  /// No description provided for @ficheRemboursementsRecus.
  ///
  /// In fr, this message translates to:
  /// **'Remboursements reçus'**
  String get ficheRemboursementsRecus;

  /// No description provided for @ficheSituation.
  ///
  /// In fr, this message translates to:
  /// **'Situation'**
  String get ficheSituation;

  /// No description provided for @ficheTotalAchete.
  ///
  /// In fr, this message translates to:
  /// **'Total acheté'**
  String get ficheTotalAchete;

  /// No description provided for @filtreASurveiller.
  ///
  /// In fr, this message translates to:
  /// **'Stock bas'**
  String get filtreASurveiller;

  /// No description provided for @filtreEnRupture.
  ///
  /// In fr, this message translates to:
  /// **'Rupture'**
  String get filtreEnRupture;

  /// No description provided for @filtreTous.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get filtreTous;

  /// No description provided for @historiqueIndisponible.
  ///
  /// In fr, this message translates to:
  /// **'Historique indisponible.'**
  String get historiqueIndisponible;

  /// No description provided for @homeAbonnement.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement'**
  String get homeAbonnement;

  /// No description provided for @homeAccesRapide.
  ///
  /// In fr, this message translates to:
  /// **'Accès rapide'**
  String get homeAccesRapide;

  /// No description provided for @homeActif.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get homeActif;

  /// No description provided for @homeAucunAbonnement.
  ///
  /// In fr, this message translates to:
  /// **'Aucun abonnement'**
  String get homeAucunAbonnement;

  /// No description provided for @homeBonjour.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {prenom}'**
  String homeBonjour(String prenom);

  /// No description provided for @homeEncoreJours.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{Encore 1 jour} other{Encore {n} jours}}'**
  String homeEncoreJours(int n);

  /// No description provided for @homeEssai.
  ///
  /// In fr, this message translates to:
  /// **'Essai'**
  String get homeEssai;

  /// No description provided for @homeNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get homeNouveau;

  /// No description provided for @homeRapportsSous.
  ///
  /// In fr, this message translates to:
  /// **'Ventes, stock, dettes · export PDF et Excel'**
  String get homeRapportsSous;

  /// No description provided for @homeRapportsTitre.
  ///
  /// In fr, this message translates to:
  /// **'Rapports'**
  String get homeRapportsTitre;

  /// No description provided for @homeRuptures.
  ///
  /// In fr, this message translates to:
  /// **'Ruptures'**
  String get homeRuptures;

  /// No description provided for @homeSeDeconnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get homeSeDeconnecter;

  /// No description provided for @homeSeTermineAujourdhui.
  ///
  /// In fr, this message translates to:
  /// **'Se termine aujourd\'hui'**
  String get homeSeTermineAujourdhui;

  /// No description provided for @homeStatut.
  ///
  /// In fr, this message translates to:
  /// **'Statut : {statut}'**
  String homeStatut(String statut);

  /// No description provided for @inscriptionSousTitre.
  ///
  /// In fr, this message translates to:
  /// **'Essai gratuit, sans carte bancaire.'**
  String get inscriptionSousTitre;

  /// No description provided for @langueTitre.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get langueTitre;

  /// No description provided for @logoAide.
  ///
  /// In fr, this message translates to:
  /// **'Affiché sur vos factures PDF (JPEG ou PNG).'**
  String get logoAide;

  /// No description provided for @logoChanger.
  ///
  /// In fr, this message translates to:
  /// **'Changer le logo'**
  String get logoChanger;

  /// No description provided for @logoChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un logo'**
  String get logoChoisir;

  /// No description provided for @logoRetirer.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get logoRetirer;

  /// No description provided for @logoTitre.
  ///
  /// In fr, this message translates to:
  /// **'Logo de l\'entreprise'**
  String get logoTitre;

  /// No description provided for @mdpOublieChampCode.
  ///
  /// In fr, this message translates to:
  /// **'Code à 6 chiffres'**
  String get mdpOublieChampCode;

  /// No description provided for @mdpOublieChampConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez le mot de passe'**
  String get mdpOublieChampConfirmation;

  /// No description provided for @mdpOublieChampNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get mdpOublieChampNouveau;

  /// No description provided for @mdpOublieChangerIdentifiant.
  ///
  /// In fr, this message translates to:
  /// **'Changer d\'identifiant'**
  String get mdpOublieChangerIdentifiant;

  /// No description provided for @mdpOublieEnvoyerCode.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get mdpOublieEnvoyerCode;

  /// No description provided for @mdpOublieErreurCode.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le code à 6 chiffres'**
  String get mdpOublieErreurCode;

  /// No description provided for @mdpOublieErreurConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Les deux mots de passe sont différents'**
  String get mdpOublieErreurConfirmation;

  /// No description provided for @mdpOublieReinitialiser.
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get mdpOublieReinitialiser;

  /// No description provided for @mdpOublieRenvoyer.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer un code'**
  String get mdpOublieRenvoyer;

  /// No description provided for @mdpOublieRetour.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get mdpOublieRetour;

  /// No description provided for @mdpOublieSansEmail.
  ///
  /// In fr, this message translates to:
  /// **'Compte sans e-mail ? Demandez à votre responsable de réinitialiser votre mot de passe depuis Réglages › Équipe.'**
  String get mdpOublieSansEmail;

  /// No description provided for @mdpOublieSousTitre.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez l\'e-mail ou le téléphone de votre compte. Nous vous envoyons un code à six chiffres par e-mail.'**
  String get mdpOublieSousTitre;

  /// No description provided for @mdpOublieSousTitreNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le code reçu par e-mail (valable 15 minutes) puis choisissez un nouveau mot de passe.'**
  String get mdpOublieSousTitreNouveau;

  /// No description provided for @mdpOublieSucces.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe modifié. Connectez-vous avec le nouveau.'**
  String get mdpOublieSucces;

  /// No description provided for @mdpOublieTitre.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié'**
  String get mdpOublieTitre;

  /// No description provided for @mdpOublieTitreNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get mdpOublieTitreNouveau;

  /// No description provided for @mixteAjouter.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ce paiement'**
  String get mixteAjouter;

  /// No description provided for @mixteSoldee.
  ///
  /// In fr, this message translates to:
  /// **'Tout est payé.'**
  String get mixteSoldee;

  /// No description provided for @mixteTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paiement en plusieurs modes'**
  String get mixteTitre;

  /// No description provided for @modeEspeces.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get modeEspeces;

  /// No description provided for @montantEntierFcfa.
  ///
  /// In fr, this message translates to:
  /// **'Montant entier en FCFA'**
  String get montantEntierFcfa;

  /// No description provided for @mouvementAjustement.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement'**
  String get mouvementAjustement;

  /// No description provided for @mouvementEntree.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get mouvementEntree;

  /// No description provided for @mouvementRetour.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get mouvementRetour;

  /// No description provided for @mouvementVente.
  ///
  /// In fr, this message translates to:
  /// **'Vente'**
  String get mouvementVente;

  /// No description provided for @navAccueil.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navAccueil;

  /// No description provided for @navClients.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get navClients;

  /// No description provided for @navProduits.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get navProduits;

  /// No description provided for @navReglages.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get navReglages;

  /// No description provided for @navVentes.
  ///
  /// In fr, this message translates to:
  /// **'Ventes'**
  String get navVentes;

  /// No description provided for @notifALinstant.
  ///
  /// In fr, this message translates to:
  /// **'À l\'instant'**
  String get notifALinstant;

  /// No description provided for @notifAbonnementFin.
  ///
  /// In fr, this message translates to:
  /// **'{jours, plural, =0{Votre abonnement {plan} se termine aujourd\'hui.} =1{Votre abonnement {plan} se termine demain.} other{Votre abonnement {plan} se termine dans {jours} jours, le {date}.}}'**
  String notifAbonnementFin(int jours, String plan, String date);

  /// No description provided for @notifAucune.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification'**
  String get notifAucune;

  /// No description provided for @notifAucuneAide.
  ///
  /// In fr, this message translates to:
  /// **'Les ruptures, les stocks bas et les dettes échues apparaîtront ici.'**
  String get notifAucuneAide;

  /// No description provided for @notifDetteEchue.
  ///
  /// In fr, this message translates to:
  /// **'{client} doit encore {montant} (facture {numero}) depuis {jours, plural, =1{1 jour} other{{jours} jours}}.'**
  String notifDetteEchue(
    String client,
    String montant,
    String numero,
    int jours,
  );

  /// No description provided for @notifIlYaH.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {n} h'**
  String notifIlYaH(int n);

  /// No description provided for @notifIlYaMin.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {n} min'**
  String notifIlYaMin(int n);

  /// No description provided for @notifRupture.
  ///
  /// In fr, this message translates to:
  /// **'{produit} est en rupture de stock.'**
  String notifRupture(String produit);

  /// No description provided for @notifStockBas.
  ///
  /// In fr, this message translates to:
  /// **'{produit} : il n\'en reste que {stock}.'**
  String notifStockBas(String produit, String stock);

  /// No description provided for @notifTitre.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notifTitre;

  /// No description provided for @notifTitreAbonnement.
  ///
  /// In fr, this message translates to:
  /// **'Fin d\'abonnement'**
  String get notifTitreAbonnement;

  /// No description provided for @notifTitreDette.
  ///
  /// In fr, this message translates to:
  /// **'Dette échue'**
  String get notifTitreDette;

  /// No description provided for @notifTitreRupture.
  ///
  /// In fr, this message translates to:
  /// **'Rupture de stock'**
  String get notifTitreRupture;

  /// No description provided for @notifTitreStockBas.
  ///
  /// In fr, this message translates to:
  /// **'Stock bas'**
  String get notifTitreStockBas;

  /// No description provided for @notifToutLu.
  ///
  /// In fr, this message translates to:
  /// **'Tout marquer comme lu'**
  String get notifToutLu;

  /// No description provided for @parametresDelaiAide.
  ///
  /// In fr, this message translates to:
  /// **'Au-delà, vous êtes prévenu par une notification.'**
  String get parametresDelaiAide;

  /// No description provided for @parametresDelaiDette.
  ///
  /// In fr, this message translates to:
  /// **'Délai avant qu\'une dette soit échue'**
  String get parametresDelaiDette;

  /// No description provided for @parametresDelaiEntre.
  ///
  /// In fr, this message translates to:
  /// **'Un nombre de jours entre 1 et 365'**
  String get parametresDelaiEntre;

  /// No description provided for @parametresEnregistres.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres enregistrés.'**
  String get parametresEnregistres;

  /// No description provided for @parametresJours.
  ///
  /// In fr, this message translates to:
  /// **'jours'**
  String get parametresJours;

  /// No description provided for @parametresMentions.
  ///
  /// In fr, this message translates to:
  /// **'Mentions légales de la facture'**
  String get parametresMentions;

  /// No description provided for @parametresMentionsAide.
  ///
  /// In fr, this message translates to:
  /// **'Ex. « Merci de votre confiance ».'**
  String get parametresMentionsAide;

  /// No description provided for @parametresNiu.
  ///
  /// In fr, this message translates to:
  /// **'NIU (numéro de contribuable)'**
  String get parametresNiu;

  /// No description provided for @parametresPrefixe.
  ///
  /// In fr, this message translates to:
  /// **'Préfixe des factures'**
  String get parametresPrefixe;

  /// No description provided for @parametresPrefixeAide.
  ///
  /// In fr, this message translates to:
  /// **'Ex. FAC donnera FAC-0001. Lettres, chiffres, tirets.'**
  String get parametresPrefixeAide;

  /// No description provided for @parametresPrefixeCaracteres.
  ///
  /// In fr, this message translates to:
  /// **'Lettres, chiffres, tirets uniquement'**
  String get parametresPrefixeCaracteres;

  /// No description provided for @parametresPrefixeLongueur.
  ///
  /// In fr, this message translates to:
  /// **'1 à 10 caractères'**
  String get parametresPrefixeLongueur;

  /// No description provided for @parametresSectionEntreprise.
  ///
  /// In fr, this message translates to:
  /// **'Entreprise'**
  String get parametresSectionEntreprise;

  /// No description provided for @parametresSectionFacturation.
  ///
  /// In fr, this message translates to:
  /// **'Facturation et taxes'**
  String get parametresSectionFacturation;

  /// No description provided for @parametresSeuilAide.
  ///
  /// In fr, this message translates to:
  /// **'Appliqué aux nouveaux produits sans seuil.'**
  String get parametresSeuilAide;

  /// No description provided for @parametresTauxEntre.
  ///
  /// In fr, this message translates to:
  /// **'Un taux entre 0 et 100'**
  String get parametresTauxEntre;

  /// No description provided for @parametresTauxTva.
  ///
  /// In fr, this message translates to:
  /// **'Taux de TVA'**
  String get parametresTauxTva;

  /// No description provided for @parametresTelephone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get parametresTelephone;

  /// No description provided for @parametresTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres de l\'entreprise'**
  String get parametresTitre;

  /// No description provided for @parametresTvaAide.
  ///
  /// In fr, this message translates to:
  /// **'19,25 % au Cameroun'**
  String get parametresTvaAide;

  /// No description provided for @periodeAnnulees.
  ///
  /// In fr, this message translates to:
  /// **'Annulées'**
  String get periodeAnnulees;

  /// No description provided for @periodeAujourdhui.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get periodeAujourdhui;

  /// No description provided for @periodeToutes.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get periodeToutes;

  /// No description provided for @photoChanger.
  ///
  /// In fr, this message translates to:
  /// **'Changer la photo'**
  String get photoChanger;

  /// No description provided for @photoChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une photo'**
  String get photoChoisir;

  /// No description provided for @photoNonEnvoyee.
  ///
  /// In fr, this message translates to:
  /// **'Produit enregistré, mais la photo n\'a pas pu être envoyée : {message}'**
  String photoNonEnvoyee(String message);

  /// No description provided for @photoRetirer.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo'**
  String get photoRetirer;

  /// No description provided for @produitAlerteA.
  ///
  /// In fr, this message translates to:
  /// **'Alerte à {niveau}'**
  String produitAlerteA(String niveau);

  /// No description provided for @produitArchive.
  ///
  /// In fr, this message translates to:
  /// **'Produit archivé'**
  String get produitArchive;

  /// No description provided for @produitArchiverBouton.
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get produitArchiverBouton;

  /// No description provided for @produitArchiverLe.
  ///
  /// In fr, this message translates to:
  /// **'Archiver le produit'**
  String get produitArchiverLe;

  /// No description provided for @produitArchiverMessage.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'apparaîtra plus dans les listes ni dans les ventes. Son historique est conservé et vous pourrez le restaurer.'**
  String get produitArchiverMessage;

  /// No description provided for @produitArchiverTitre.
  ///
  /// In fr, this message translates to:
  /// **'Archiver ce produit ?'**
  String get produitArchiverTitre;

  /// No description provided for @produitBoutonAjuster.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster'**
  String get produitBoutonAjuster;

  /// No description provided for @produitBoutonEntree.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get produitBoutonEntree;

  /// No description provided for @produitChampNom.
  ///
  /// In fr, this message translates to:
  /// **'Nom du produit'**
  String get produitChampNom;

  /// No description provided for @produitChampReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence'**
  String get produitChampReference;

  /// No description provided for @produitChampUnite.
  ///
  /// In fr, this message translates to:
  /// **'Unité'**
  String get produitChampUnite;

  /// No description provided for @produitCreer.
  ///
  /// In fr, this message translates to:
  /// **'Créer le produit'**
  String get produitCreer;

  /// No description provided for @produitEnStock.
  ///
  /// In fr, this message translates to:
  /// **'en stock'**
  String get produitEnStock;

  /// No description provided for @produitHistorique.
  ///
  /// In fr, this message translates to:
  /// **'Historique des mouvements'**
  String get produitHistorique;

  /// No description provided for @produitModifier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le produit'**
  String get produitModifier;

  /// No description provided for @produitNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau produit'**
  String get produitNouveau;

  /// No description provided for @produitPrixAchat.
  ///
  /// In fr, this message translates to:
  /// **'Prix d\'achat'**
  String get produitPrixAchat;

  /// No description provided for @produitPrixVente.
  ///
  /// In fr, this message translates to:
  /// **'Prix de vente'**
  String get produitPrixVente;

  /// No description provided for @produitReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence'**
  String get produitReference;

  /// No description provided for @produitRestaurerLe.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer le produit'**
  String get produitRestaurerLe;

  /// No description provided for @produitSectionInfos.
  ///
  /// In fr, this message translates to:
  /// **'Informations'**
  String get produitSectionInfos;

  /// No description provided for @produitSectionPrix.
  ///
  /// In fr, this message translates to:
  /// **'Prix'**
  String get produitSectionPrix;

  /// No description provided for @produitSectionStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get produitSectionStock;

  /// No description provided for @produitSeuilAide.
  ///
  /// In fr, this message translates to:
  /// **'Alerte quand le stock descend à ce niveau. Vide = réglage par défaut.'**
  String get produitSeuilAide;

  /// No description provided for @produitSeuilChamp.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d\'alerte'**
  String get produitSeuilChamp;

  /// No description provided for @produitSeuilDefaut.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d\'alerte par défaut'**
  String get produitSeuilDefaut;

  /// No description provided for @produitStockActuel.
  ///
  /// In fr, this message translates to:
  /// **'Stock actuel'**
  String get produitStockActuel;

  /// No description provided for @produitStockActuelDe.
  ///
  /// In fr, this message translates to:
  /// **'{nom} — stock actuel : {stock}'**
  String produitStockActuelDe(String nom, String stock);

  /// No description provided for @produitStockDepart.
  ///
  /// In fr, this message translates to:
  /// **'Stock initial'**
  String get produitStockDepart;

  /// No description provided for @produitStockSuffisant.
  ///
  /// In fr, this message translates to:
  /// **'Stock suffisant'**
  String get produitStockSuffisant;

  /// No description provided for @produitsAjouterPremier.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur « + » pour ajouter votre premier produit.'**
  String get produitsAjouterPremier;

  /// No description provided for @produitsAucunCorrespond.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit ne correspond.'**
  String get produitsAucunCorrespond;

  /// No description provided for @produitsAucunPourLeMoment.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit pour le moment.'**
  String get produitsAucunPourLeMoment;

  /// No description provided for @produitsBoutonProduit.
  ///
  /// In fr, this message translates to:
  /// **'Produit'**
  String get produitsBoutonProduit;

  /// No description provided for @produitsCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get produitsCategories;

  /// No description provided for @produitsCompte.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =0{0 produit} =1{1 produit} other{{n} produits}}'**
  String produitsCompte(int n);

  /// No description provided for @produitsEssayerAutre.
  ///
  /// In fr, this message translates to:
  /// **'Essayez une autre recherche ou retirez un filtre.'**
  String get produitsEssayerAutre;

  /// No description provided for @produitsFiltrerCategorie.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par catégorie'**
  String get produitsFiltrerCategorie;

  /// No description provided for @produitsRecherche.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un produit'**
  String get produitsRecherche;

  /// No description provided for @produitsTitreArchives.
  ///
  /// In fr, this message translates to:
  /// **'Produits archivés'**
  String get produitsTitreArchives;

  /// No description provided for @produitsToutesCategories.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get produitsToutesCategories;

  /// No description provided for @produitsVoirActifs.
  ///
  /// In fr, this message translates to:
  /// **'Voir les produits actifs'**
  String get produitsVoirActifs;

  /// No description provided for @produitsVoirArchives.
  ///
  /// In fr, this message translates to:
  /// **'Voir les archives'**
  String get produitsVoirArchives;

  /// No description provided for @rapportsAReappro.
  ///
  /// In fr, this message translates to:
  /// **'À réapprovisionner'**
  String get rapportsAReappro;

  /// No description provided for @rapportsAnciennete0.
  ///
  /// In fr, this message translates to:
  /// **'aujourd\'hui'**
  String get rapportsAnciennete0;

  /// No description provided for @rapportsAnciennete1.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get rapportsAnciennete1;

  /// No description provided for @rapportsAncienneteN.
  ///
  /// In fr, this message translates to:
  /// **'il y a {n} jours'**
  String rapportsAncienneteN(int n);

  /// No description provided for @rapportsAnnulees.
  ///
  /// In fr, this message translates to:
  /// **'Ventes annulées'**
  String get rapportsAnnulees;

  /// No description provided for @rapportsAucunDebiteur.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client ne doit d\'argent.'**
  String get rapportsAucunDebiteur;

  /// No description provided for @rapportsAucuneVente.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente sur la période.'**
  String get rapportsAucuneVente;

  /// No description provided for @rapportsChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get rapportsChoisir;

  /// No description provided for @rapportsClientsDoivent.
  ///
  /// In fr, this message translates to:
  /// **'Clients qui doivent'**
  String get rapportsClientsDoivent;

  /// No description provided for @rapportsDetteLigne.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 dette} other{{n} dettes}} · la plus ancienne : {anciennete}'**
  String rapportsDetteLigne(int n, String anciennete);

  /// No description provided for @rapportsDontRemb.
  ///
  /// In fr, this message translates to:
  /// **'dont {montant} de remboursements de dettes'**
  String rapportsDontRemb(String montant);

  /// No description provided for @rapportsDuAu.
  ///
  /// In fr, this message translates to:
  /// **'Du {du} au {au}'**
  String rapportsDuAu(String du, String au);

  /// No description provided for @rapportsEncParMode.
  ///
  /// In fr, this message translates to:
  /// **'Encaissements par mode'**
  String get rapportsEncParMode;

  /// No description provided for @rapportsEncaisse.
  ///
  /// In fr, this message translates to:
  /// **'Encaissé sur la période'**
  String get rapportsEncaisse;

  /// No description provided for @rapportsExporter.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get rapportsExporter;

  /// No description provided for @rapportsExporterEn.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en {format}'**
  String rapportsExporterEn(String format);

  /// No description provided for @rapportsLe.
  ///
  /// In fr, this message translates to:
  /// **'Le {date}'**
  String rapportsLe(String date);

  /// No description provided for @rapportsMarge.
  ///
  /// In fr, this message translates to:
  /// **'Marge potentielle'**
  String get rapportsMarge;

  /// No description provided for @rapportsNbVentes.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 vente} other{{n} ventes}}'**
  String rapportsNbVentes(int n);

  /// No description provided for @rapportsOngletDettes.
  ///
  /// In fr, this message translates to:
  /// **'Dettes'**
  String get rapportsOngletDettes;

  /// No description provided for @rapportsPanierMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Panier moyen'**
  String get rapportsPanierMoyen;

  /// No description provided for @rapportsParProduit.
  ///
  /// In fr, this message translates to:
  /// **'Par produit'**
  String get rapportsParProduit;

  /// No description provided for @rapportsParVendeur.
  ///
  /// In fr, this message translates to:
  /// **'Par vendeur'**
  String get rapportsParVendeur;

  /// No description provided for @rapportsPeriode7j.
  ///
  /// In fr, this message translates to:
  /// **'7 jours'**
  String get rapportsPeriode7j;

  /// No description provided for @rapportsPeriodeMois.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois'**
  String get rapportsPeriodeMois;

  /// No description provided for @rapportsPeriodePerso.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisée'**
  String get rapportsPeriodePerso;

  /// No description provided for @rapportsProduitsEnStock.
  ///
  /// In fr, this message translates to:
  /// **'Produits en stock'**
  String get rapportsProduitsEnStock;

  /// No description provided for @rapportsRemises.
  ///
  /// In fr, this message translates to:
  /// **'Remises accordées'**
  String get rapportsRemises;

  /// No description provided for @rapportsSeuil.
  ///
  /// In fr, this message translates to:
  /// **'Seuil : {seuil}'**
  String rapportsSeuil(String seuil);

  /// No description provided for @rapportsStockOk.
  ///
  /// In fr, this message translates to:
  /// **'Tout le stock est au-dessus des seuils.'**
  String get rapportsStockOk;

  /// No description provided for @rapportsStocksBas.
  ///
  /// In fr, this message translates to:
  /// **'Stocks bas'**
  String get rapportsStocksBas;

  /// No description provided for @rapportsValeurAchat.
  ///
  /// In fr, this message translates to:
  /// **'Valeur d\'achat'**
  String get rapportsValeurAchat;

  /// No description provided for @rapportsValeurVente.
  ///
  /// In fr, this message translates to:
  /// **'Valeur de vente'**
  String get rapportsValeurVente;

  /// No description provided for @recuPaiements.
  ///
  /// In fr, this message translates to:
  /// **'Paiements'**
  String get recuPaiements;

  /// No description provided for @recuPartagerFacture.
  ///
  /// In fr, this message translates to:
  /// **'Partager la facture (PDF)'**
  String get recuPartagerFacture;

  /// No description provided for @recuPartagerRecu.
  ///
  /// In fr, this message translates to:
  /// **'Partager le reçu (PDF)'**
  String get recuPartagerRecu;

  /// No description provided for @recuPaye.
  ///
  /// In fr, this message translates to:
  /// **'Payé'**
  String get recuPaye;

  /// No description provided for @recuRemise.
  ///
  /// In fr, this message translates to:
  /// **'Remise'**
  String get recuRemise;

  /// No description provided for @recuResteAPayer.
  ///
  /// In fr, this message translates to:
  /// **'Reste à payer'**
  String get recuResteAPayer;

  /// No description provided for @recuSousTotal.
  ///
  /// In fr, this message translates to:
  /// **'Sous-total'**
  String get recuSousTotal;

  /// No description provided for @recuTotalHt.
  ///
  /// In fr, this message translates to:
  /// **'Total HT'**
  String get recuTotalHt;

  /// No description provided for @recuTotalTtc.
  ///
  /// In fr, this message translates to:
  /// **'Total TTC'**
  String get recuTotalTtc;

  /// No description provided for @recuTva.
  ///
  /// In fr, this message translates to:
  /// **'TVA ({taux} %)'**
  String recuTva(String taux);

  /// No description provided for @recuTvaIncluse.
  ///
  /// In fr, this message translates to:
  /// **'TVA incluse'**
  String get recuTvaIncluse;

  /// No description provided for @reglagesCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories de produits'**
  String get reglagesCategories;

  /// No description provided for @reglagesCategoriesSous.
  ///
  /// In fr, this message translates to:
  /// **'Organiser votre catalogue'**
  String get reglagesCategoriesSous;

  /// No description provided for @reglagesEquipe.
  ///
  /// In fr, this message translates to:
  /// **'Équipe'**
  String get reglagesEquipe;

  /// No description provided for @reglagesEquipeSous.
  ///
  /// In fr, this message translates to:
  /// **'Employés, rôles et accès'**
  String get reglagesEquipeSous;

  /// No description provided for @reglagesGestion.
  ///
  /// In fr, this message translates to:
  /// **'Gestion de l\'entreprise'**
  String get reglagesGestion;

  /// No description provided for @reglagesParametresSous.
  ///
  /// In fr, this message translates to:
  /// **'Profil, TVA et facture'**
  String get reglagesParametresSous;

  /// No description provided for @remboursementClientDoit.
  ///
  /// In fr, this message translates to:
  /// **'{client} doit {montant}'**
  String remboursementClientDoit(String client, String montant);

  /// No description provided for @remboursementEnregistreReste.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement de {montant} enregistré. Reste dû : {reste}.'**
  String remboursementEnregistreReste(String montant, String reste);

  /// No description provided for @remboursementEnregistreSolde.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement de {montant} enregistré. Le client ne doit plus rien.'**
  String remboursementEnregistreSolde(String montant);

  /// No description provided for @remboursementEnregistrer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le remboursement'**
  String get remboursementEnregistrer;

  /// No description provided for @remboursementIlRestera.
  ///
  /// In fr, this message translates to:
  /// **'Il restera {montant} à payer.'**
  String remboursementIlRestera(String montant);

  /// No description provided for @remboursementModePaiement.
  ///
  /// In fr, this message translates to:
  /// **'Mode de paiement'**
  String get remboursementModePaiement;

  /// No description provided for @remboursementMontantInvalide.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant entier en FCFA'**
  String get remboursementMontantInvalide;

  /// No description provided for @remboursementMontantPositif.
  ///
  /// In fr, this message translates to:
  /// **'Le montant doit être supérieur à 0'**
  String get remboursementMontantPositif;

  /// No description provided for @remboursementPlusQueDette.
  ///
  /// In fr, this message translates to:
  /// **'Plus que la dette : {montant}'**
  String remboursementPlusQueDette(String montant);

  /// No description provided for @remboursementSoldeTout.
  ///
  /// In fr, this message translates to:
  /// **'Cette somme solde toute la dette.'**
  String get remboursementSoldeTout;

  /// No description provided for @remboursementTitre.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement'**
  String get remboursementTitre;

  /// No description provided for @remboursementToutSolder.
  ///
  /// In fr, this message translates to:
  /// **'Tout solder'**
  String get remboursementToutSolder;

  /// No description provided for @remiseLigneChamp.
  ///
  /// In fr, this message translates to:
  /// **'Montant de la remise'**
  String get remiseLigneChamp;

  /// No description provided for @remiseLigneMax.
  ///
  /// In fr, this message translates to:
  /// **'Au plus {montant}'**
  String remiseLigneMax(String montant);

  /// No description provided for @remiseLigneTitre.
  ///
  /// In fr, this message translates to:
  /// **'Remise sur {produit}'**
  String remiseLigneTitre(String produit);

  /// No description provided for @roleComptable.
  ///
  /// In fr, this message translates to:
  /// **'Comptable'**
  String get roleComptable;

  /// No description provided for @roleMagasinier.
  ///
  /// In fr, this message translates to:
  /// **'Magasinier'**
  String get roleMagasinier;

  /// No description provided for @roleProprietaire.
  ///
  /// In fr, this message translates to:
  /// **'Propriétaire'**
  String get roleProprietaire;

  /// No description provided for @roleVendeur.
  ///
  /// In fr, this message translates to:
  /// **'Vendeur / Caissier'**
  String get roleVendeur;

  /// No description provided for @statutAnnulee.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get statutAnnulee;

  /// No description provided for @statutImpayee.
  ///
  /// In fr, this message translates to:
  /// **'Impayée'**
  String get statutImpayee;

  /// No description provided for @statutPartielle.
  ///
  /// In fr, this message translates to:
  /// **'Partielle'**
  String get statutPartielle;

  /// No description provided for @statutPayee.
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get statutPayee;

  /// No description provided for @syncAEnvoyer.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 vente à envoyer} other{{n} ventes à envoyer}}'**
  String syncAEnvoyer(int n);

  /// No description provided for @syncAVerifier.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 vente à vérifier} other{{n} ventes à vérifier}}'**
  String syncAVerifier(int n);

  /// No description provided for @syncAbandonner.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner'**
  String get syncAbandonner;

  /// No description provided for @syncAbandonnerMessage.
  ///
  /// In fr, this message translates to:
  /// **'Elle n\'a pas été enregistrée sur le serveur : elle disparaît de cet appareil et le stock n\'est pas modifié.'**
  String get syncAbandonnerMessage;

  /// No description provided for @syncAbandonnerTitre.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner cette vente ?'**
  String get syncAbandonnerTitre;

  /// No description provided for @syncConflitExplication.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur a refusé cette vente. Corrigez la cause (par exemple réapprovisionnez le stock) puis réessayez, ou abandonnez-la.'**
  String get syncConflitExplication;

  /// No description provided for @syncConnecte.
  ///
  /// In fr, this message translates to:
  /// **'Connecté au serveur'**
  String get syncConnecte;

  /// No description provided for @syncCreeLe.
  ///
  /// In fr, this message translates to:
  /// **'Faite le {date}'**
  String syncCreeLe(String date);

  /// No description provided for @syncDerniere.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchronisation : {date}'**
  String syncDerniere(String date);

  /// No description provided for @syncEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation en cours…'**
  String get syncEnCours;

  /// No description provided for @syncEtatAttente.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get syncEtatAttente;

  /// No description provided for @syncEtatConflit.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier'**
  String get syncEtatConflit;

  /// No description provided for @syncHorsLigne.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get syncHorsLigne;

  /// No description provided for @syncHorsLigneAttente.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne · {n, plural, =1{1 vente en attente} other{{n} ventes en attente}}'**
  String syncHorsLigneAttente(int n);

  /// No description provided for @syncJamais.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de synchronisation'**
  String get syncJamais;

  /// No description provided for @syncMaintenant.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser maintenant'**
  String get syncMaintenant;

  /// No description provided for @syncPaye.
  ///
  /// In fr, this message translates to:
  /// **'Payé : {paye}'**
  String syncPaye(String paye);

  /// No description provided for @syncPayeReste.
  ///
  /// In fr, this message translates to:
  /// **'Payé : {paye} · reste {reste}'**
  String syncPayeReste(String paye, String reste);

  /// No description provided for @syncReessayer.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get syncReessayer;

  /// No description provided for @syncTitre.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation'**
  String get syncTitre;

  /// No description provided for @syncToutAJour.
  ///
  /// In fr, this message translates to:
  /// **'Tout est synchronisé'**
  String get syncToutAJour;

  /// No description provided for @syncToutAJourAide.
  ///
  /// In fr, this message translates to:
  /// **'Les ventes faites sans connexion apparaîtront ici jusqu\'à leur envoi.'**
  String get syncToutAJourAide;

  /// No description provided for @syncVenteTitre.
  ///
  /// In fr, this message translates to:
  /// **'Vente de {montant}'**
  String syncVenteTitre(String montant);

  /// No description provided for @uniteBouteille.
  ///
  /// In fr, this message translates to:
  /// **'bouteille'**
  String get uniteBouteille;

  /// No description provided for @uniteCarton.
  ///
  /// In fr, this message translates to:
  /// **'carton'**
  String get uniteCarton;

  /// No description provided for @uniteLitre.
  ///
  /// In fr, this message translates to:
  /// **'litre'**
  String get uniteLitre;

  /// No description provided for @uniteMetre.
  ///
  /// In fr, this message translates to:
  /// **'mètre'**
  String get uniteMetre;

  /// No description provided for @unitePaquet.
  ///
  /// In fr, this message translates to:
  /// **'paquet'**
  String get unitePaquet;

  /// No description provided for @unitePiece.
  ///
  /// In fr, this message translates to:
  /// **'pièce'**
  String get unitePiece;

  /// No description provided for @uniteSac.
  ///
  /// In fr, this message translates to:
  /// **'sac'**
  String get uniteSac;

  /// No description provided for @venteAnnulee.
  ///
  /// In fr, this message translates to:
  /// **'Vente annulée'**
  String get venteAnnulee;

  /// No description provided for @venteAnnuleeMotif.
  ///
  /// In fr, this message translates to:
  /// **'Vente annulée : {motif}'**
  String venteAnnuleeMotif(String motif);

  /// No description provided for @venteAnnulerBouton.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la vente'**
  String get venteAnnulerBouton;

  /// No description provided for @venteAnnulerMessage.
  ///
  /// In fr, this message translates to:
  /// **'Les articles sont remis en stock et la dette éventuelle est annulée. La vente reste consultable.'**
  String get venteAnnulerMessage;

  /// No description provided for @venteAnnulerTitre.
  ///
  /// In fr, this message translates to:
  /// **'Annuler cette vente ?'**
  String get venteAnnulerTitre;

  /// No description provided for @venteEnregistree.
  ///
  /// In fr, this message translates to:
  /// **'Vente enregistrée'**
  String get venteEnregistree;

  /// No description provided for @venteGarder.
  ///
  /// In fr, this message translates to:
  /// **'Garder la vente'**
  String get venteGarder;

  /// No description provided for @venteHorsLigneMessage.
  ///
  /// In fr, this message translates to:
  /// **'{montant} : la vente est gardée sur cet appareil et sera envoyée dès le retour de la connexion.'**
  String venteHorsLigneMessage(String montant);

  /// No description provided for @venteHorsLigneOk.
  ///
  /// In fr, this message translates to:
  /// **'Compris'**
  String get venteHorsLigneOk;

  /// No description provided for @venteHorsLigneTitre.
  ///
  /// In fr, this message translates to:
  /// **'Vente enregistrée hors ligne'**
  String get venteHorsLigneTitre;

  /// No description provided for @venteMotifCourt.
  ///
  /// In fr, this message translates to:
  /// **'Expliquez le motif (3 caractères minimum)'**
  String get venteMotifCourt;

  /// No description provided for @venteTitreDefaut.
  ///
  /// In fr, this message translates to:
  /// **'Vente'**
  String get venteTitreDefaut;

  /// No description provided for @ventesAEnvoyer.
  ///
  /// In fr, this message translates to:
  /// **'À envoyer'**
  String get ventesAEnvoyer;

  /// No description provided for @ventesAEnvoyerAide.
  ///
  /// In fr, this message translates to:
  /// **'Faites hors ligne, pas encore enregistrées sur le serveur'**
  String get ventesAEnvoyerAide;

  /// No description provided for @ventesAppuyerVendre.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur « Vendre » pour enregistrer la première.'**
  String get ventesAppuyerVendre;

  /// No description provided for @ventesAucune.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente pour le moment.'**
  String get ventesAucune;

  /// No description provided for @ventesAucuneAnnulee.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente annulée.'**
  String get ventesAucuneAnnulee;

  /// No description provided for @ventesEncaisseAujourdhui.
  ///
  /// In fr, this message translates to:
  /// **'Encaissé aujourd\'hui'**
  String get ventesEncaisseAujourdhui;

  /// No description provided for @ventesEncaissementsIndispo.
  ///
  /// In fr, this message translates to:
  /// **'Encaissements indisponibles'**
  String get ventesEncaissementsIndispo;

  /// No description provided for @ventesRefRecu.
  ///
  /// In fr, this message translates to:
  /// **'{mode} · réf. {ref}'**
  String ventesRefRecu(String mode, String ref);

  /// No description provided for @ventesSeulesRecentes.
  ///
  /// In fr, this message translates to:
  /// **'Seules les {n} ventes les plus récentes sont affichées.'**
  String ventesSeulesRecentes(int n);

  /// No description provided for @ventesVendre.
  ///
  /// In fr, this message translates to:
  /// **'Vendre'**
  String get ventesVendre;

  /// No description provided for @connexionExemple.
  ///
  /// In fr, this message translates to:
  /// **'exemple@mail.com'**
  String get connexionExemple;

  /// No description provided for @connexionPasDeCompte.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte ?'**
  String get connexionPasDeCompte;

  /// No description provided for @homeTableauDeBord.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord'**
  String get homeTableauDeBord;

  /// No description provided for @homeVentesDuJour.
  ///
  /// In fr, this message translates to:
  /// **'Ventes du jour'**
  String get homeVentesDuJour;

  /// No description provided for @homeProduits.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get homeProduits;

  /// No description provided for @homeStockTotal.
  ///
  /// In fr, this message translates to:
  /// **'Stock total : {n}'**
  String homeStockTotal(String n);

  /// No description provided for @homeClients.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get homeClients;

  /// No description provided for @homeDettesARelancer.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 dette à relancer} other{{n} dettes à relancer}}'**
  String homeDettesARelancer(int n);

  /// No description provided for @homeDettesEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Dettes en cours'**
  String get homeDettesEnCours;

  /// No description provided for @homeNClients.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 client} other{{n} clients}}'**
  String homeNClients(int n);

  /// No description provided for @alertesSousSeuil.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 produit sous le seuil d\'alerte} other{{n} produits sous le seuil d\'alerte}}'**
  String alertesSousSeuil(int n);

  /// No description provided for @reglagesProfil.
  ///
  /// In fr, this message translates to:
  /// **'Profil de l\'entreprise'**
  String get reglagesProfil;

  /// No description provided for @reglagesProfilSous.
  ///
  /// In fr, this message translates to:
  /// **'Nom, logo, NIU, adresse'**
  String get reglagesProfilSous;

  /// No description provided for @reglagesEquipeRoles.
  ///
  /// In fr, this message translates to:
  /// **'Employés et rôles'**
  String get reglagesEquipeRoles;

  /// No description provided for @reglagesEquipeRolesSous.
  ///
  /// In fr, this message translates to:
  /// **'Vendeur, magasinier, comptable'**
  String get reglagesEquipeRolesSous;

  /// No description provided for @reglagesTaxes.
  ///
  /// In fr, this message translates to:
  /// **'Taxes et factures'**
  String get reglagesTaxes;

  /// No description provided for @reglagesTaxesSous.
  ///
  /// In fr, this message translates to:
  /// **'TVA, numérotation, modèle'**
  String get reglagesTaxesSous;

  /// No description provided for @reglagesLangue.
  ///
  /// In fr, this message translates to:
  /// **'Devise et langue'**
  String get reglagesLangue;

  /// No description provided for @reglagesAlertes.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de stock'**
  String get reglagesAlertes;

  /// No description provided for @reglagesAlertesSous.
  ///
  /// In fr, this message translates to:
  /// **'Seuil par défaut, délai des dettes'**
  String get reglagesAlertesSous;

  /// No description provided for @reglagesAbonnement.
  ///
  /// In fr, this message translates to:
  /// **'Mon abonnement'**
  String get reglagesAbonnement;

  /// No description provided for @reglagesAbonnementSous.
  ///
  /// In fr, this message translates to:
  /// **'Plan, échéance, paiement'**
  String get reglagesAbonnementSous;

  /// No description provided for @reglagesSauvegarde.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde et export'**
  String get reglagesSauvegarde;

  /// No description provided for @reglagesSauvegardeSous.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger mes données'**
  String get reglagesSauvegardeSous;

  /// No description provided for @communFermer.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get communFermer;

  /// No description provided for @reglagesTitre.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get reglagesTitre;

  /// No description provided for @caisseClient.
  ///
  /// In fr, this message translates to:
  /// **'Client : {nom}'**
  String caisseClient(String nom);

  /// No description provided for @caisseComptoir.
  ///
  /// In fr, this message translates to:
  /// **'comptoir'**
  String get caisseComptoir;

  /// No description provided for @caisseNArticles.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 article} other{{n} articles}}'**
  String caisseNArticles(int n);

  /// No description provided for @caisseRemiseMontant.
  ///
  /// In fr, this message translates to:
  /// **'Remise : {montant}'**
  String caisseRemiseMontant(String montant);

  /// No description provided for @caisseTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get caisseTotal;

  /// No description provided for @caisseMobileMoney.
  ///
  /// In fr, this message translates to:
  /// **'Mobile Money'**
  String get caisseMobileMoney;

  /// No description provided for @caisseCredit.
  ///
  /// In fr, this message translates to:
  /// **'Crédit'**
  String get caisseCredit;

  /// No description provided for @caisseEncaisser.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser'**
  String get caisseEncaisser;

  /// No description provided for @produitsEntreeStock.
  ///
  /// In fr, this message translates to:
  /// **'Entrée de stock'**
  String get produitsEntreeStock;

  /// No description provided for @produitsValeur.
  ///
  /// In fr, this message translates to:
  /// **'Valeur : {v}'**
  String produitsValeur(String v);

  /// No description provided for @produitRef.
  ///
  /// In fr, this message translates to:
  /// **'Réf. {ref}'**
  String produitRef(String ref);

  /// No description provided for @etatEnStock.
  ///
  /// In fr, this message translates to:
  /// **'En stock'**
  String get etatEnStock;

  /// No description provided for @clientsTitre.
  ///
  /// In fr, this message translates to:
  /// **'Clients et dettes'**
  String get clientsTitre;

  /// No description provided for @clientsResumeEcheances.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 client} other{{n} clients}} · {m, plural, =0{aucune échéance dépassée} =1{1 échéance dépassée} other{{m} échéances dépassées}}'**
  String clientsResumeEcheances(int n, int m);

  /// No description provided for @clientDernierAchat.
  ///
  /// In fr, this message translates to:
  /// **'Dernier achat : {quand}'**
  String clientDernierAchat(String quand);

  /// No description provided for @clientAucunAchat.
  ///
  /// In fr, this message translates to:
  /// **'Aucun achat'**
  String get clientAucunAchat;

  /// No description provided for @quandAujourdhui.
  ///
  /// In fr, this message translates to:
  /// **'aujourd\'hui'**
  String get quandAujourdhui;

  /// No description provided for @quandHier.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get quandHier;

  /// No description provided for @quandJours.
  ///
  /// In fr, this message translates to:
  /// **'{n} j'**
  String quandJours(int n);

  /// No description provided for @quandSemaines.
  ///
  /// In fr, this message translates to:
  /// **'{n} sem.'**
  String quandSemaines(int n);

  /// No description provided for @quandMois.
  ///
  /// In fr, this message translates to:
  /// **'{n} mois'**
  String quandMois(int n);

  /// No description provided for @statutEnRetard.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get statutEnRetard;

  /// No description provided for @statutEcheanceProche.
  ///
  /// In fr, this message translates to:
  /// **'Échéance proche'**
  String get statutEcheanceProche;

  /// No description provided for @statutEnCours.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get statutEnCours;

  /// No description provided for @statutAJour.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get statutAJour;

  /// No description provided for @communRetour.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get communRetour;

  /// No description provided for @ficheSoldeDette.
  ///
  /// In fr, this message translates to:
  /// **'Solde dette'**
  String get ficheSoldeDette;

  /// No description provided for @ficheDejaRembourse.
  ///
  /// In fr, this message translates to:
  /// **'{paye} déjà remboursés sur {total}'**
  String ficheDejaRembourse(String paye, String total);

  /// No description provided for @ficheRelancer.
  ///
  /// In fr, this message translates to:
  /// **'Relancer'**
  String get ficheRelancer;

  /// No description provided for @ficheRembourser.
  ///
  /// In fr, this message translates to:
  /// **'Rembourser'**
  String get ficheRembourser;

  /// No description provided for @ficheOngletAchats.
  ///
  /// In fr, this message translates to:
  /// **'Achats'**
  String get ficheOngletAchats;

  /// No description provided for @ficheOngletDettes.
  ///
  /// In fr, this message translates to:
  /// **'Dettes'**
  String get ficheOngletDettes;

  /// No description provided for @ficheOngletPaiements.
  ///
  /// In fr, this message translates to:
  /// **'Paiements'**
  String get ficheOngletPaiements;

  /// No description provided for @ficheAchatCredit.
  ///
  /// In fr, this message translates to:
  /// **'Achat à crédit'**
  String get ficheAchatCredit;

  /// No description provided for @ficheAchat.
  ///
  /// In fr, this message translates to:
  /// **'Achat'**
  String get ficheAchat;

  /// No description provided for @ficheSoldee.
  ///
  /// In fr, this message translates to:
  /// **'Soldée'**
  String get ficheSoldee;

  /// No description provided for @ficheAucunPaiement.
  ///
  /// In fr, this message translates to:
  /// **'Aucun paiement enregistré.'**
  String get ficheAucunPaiement;

  /// No description provided for @ficheRelanceMessage.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {nom}, il vous reste {montant} à régler chez {entreprise}. Merci !'**
  String ficheRelanceMessage(String nom, String montant, String entreprise);

  /// No description provided for @rapportsOngletMarges.
  ///
  /// In fr, this message translates to:
  /// **'Marges'**
  String get rapportsOngletMarges;

  /// No description provided for @rapportsOngletCaisse.
  ///
  /// In fr, this message translates to:
  /// **'Caisse'**
  String get rapportsOngletCaisse;

  /// No description provided for @rapportsExcel.
  ///
  /// In fr, this message translates to:
  /// **'Excel'**
  String get rapportsExcel;

  /// No description provided for @rapportsExporterPdf.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en PDF'**
  String get rapportsExporterPdf;

  /// No description provided for @rapportsVentesDuJour.
  ///
  /// In fr, this message translates to:
  /// **'Ventes du jour'**
  String get rapportsVentesDuJour;

  /// No description provided for @rapportsVentesSur.
  ///
  /// In fr, this message translates to:
  /// **'Ventes sur {n} jours'**
  String rapportsVentesSur(int n);

  /// No description provided for @rapportsMeilleursProduits.
  ///
  /// In fr, this message translates to:
  /// **'Meilleurs produits'**
  String get rapportsMeilleursProduits;

  /// No description provided for @rapportsCoutAchat.
  ///
  /// In fr, this message translates to:
  /// **'Coût d\'achat'**
  String get rapportsCoutAchat;

  /// No description provided for @rapportsTauxMarge.
  ///
  /// In fr, this message translates to:
  /// **'Taux de marge'**
  String get rapportsTauxMarge;

  /// No description provided for @rapportsTauxLigne.
  ///
  /// In fr, this message translates to:
  /// **'Taux de marge : {t} %'**
  String rapportsTauxLigne(String t);

  /// No description provided for @clotureTotalEncaisse.
  ///
  /// In fr, this message translates to:
  /// **'Total encaissé'**
  String get clotureTotalEncaisse;

  /// No description provided for @clotureEspecesAttendues.
  ///
  /// In fr, this message translates to:
  /// **'Espèces attendues'**
  String get clotureEspecesAttendues;

  /// No description provided for @clotureACredit.
  ///
  /// In fr, this message translates to:
  /// **'Ventes à crédit'**
  String get clotureACredit;

  /// No description provided for @clotureEspecesComptees.
  ///
  /// In fr, this message translates to:
  /// **'Espèces comptées'**
  String get clotureEspecesComptees;

  /// No description provided for @clotureEcart.
  ///
  /// In fr, this message translates to:
  /// **'Écart : {v}'**
  String clotureEcart(String v);

  /// No description provided for @clotureEcartNul.
  ///
  /// In fr, this message translates to:
  /// **'Caisse juste'**
  String get clotureEcartNul;

  /// No description provided for @reglagesCloture.
  ///
  /// In fr, this message translates to:
  /// **'Clôture de caisse'**
  String get reglagesCloture;

  /// No description provided for @reglagesClotureSous.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est entré en caisse aujourd\'hui'**
  String get reglagesClotureSous;

  /// No description provided for @produitNomExemple.
  ///
  /// In fr, this message translates to:
  /// **'Ex. nom du produit'**
  String get produitNomExemple;

  /// No description provided for @produitReferenceAuto.
  ///
  /// In fr, this message translates to:
  /// **'Auto'**
  String get produitReferenceAuto;

  /// No description provided for @produitChoisirCategorie.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une catégorie'**
  String get produitChoisirCategorie;

  /// No description provided for @produitEnregistrerBouton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le produit'**
  String get produitEnregistrerBouton;

  /// No description provided for @photoAjouter.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get photoAjouter;

  /// No description provided for @photoFacultatif.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get photoFacultatif;

  /// No description provided for @recuFactureDate.
  ///
  /// In fr, this message translates to:
  /// **'Facture {numero} · {date}'**
  String recuFactureDate(String numero, String date);

  /// No description provided for @recuDateHeure.
  ///
  /// In fr, this message translates to:
  /// **'{jour} à {heure}'**
  String recuDateHeure(String jour, String heure);

  /// No description provided for @recuVendeur.
  ///
  /// In fr, this message translates to:
  /// **'Vendeur'**
  String get recuVendeur;

  /// No description provided for @recuModePaiement.
  ///
  /// In fr, this message translates to:
  /// **'Mode de paiement'**
  String get recuModePaiement;

  /// No description provided for @recuTvaIncluseLigne.
  ///
  /// In fr, this message translates to:
  /// **'TVA incluse ({taux} %)'**
  String recuTvaIncluseLigne(String taux);

  /// No description provided for @recuPaiementLigne.
  ///
  /// In fr, this message translates to:
  /// **'Paiement : {mode}'**
  String recuPaiementLigne(String mode);

  /// No description provided for @recuEcheance.
  ///
  /// In fr, this message translates to:
  /// **'Échéance : {date}'**
  String recuEcheance(String date);

  /// No description provided for @recuPartagerWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Partager sur WhatsApp'**
  String get recuPartagerWhatsapp;

  /// No description provided for @recuImprimer.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer / PDF'**
  String get recuImprimer;

  /// No description provided for @recuEncaisserReste.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser le reste'**
  String get recuEncaisserReste;

  /// No description provided for @recuPartager.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get recuPartager;

  /// No description provided for @recuAnnulationInfo.
  ///
  /// In fr, this message translates to:
  /// **'L\'annulation exige un motif et réintègre le stock.'**
  String get recuAnnulationInfo;

  /// No description provided for @ajusterPerte.
  ///
  /// In fr, this message translates to:
  /// **'Perte'**
  String get ajusterPerte;

  /// No description provided for @ajusterCorrection.
  ///
  /// In fr, this message translates to:
  /// **'Correction'**
  String get ajusterCorrection;

  /// No description provided for @ajusterTypeTitre.
  ///
  /// In fr, this message translates to:
  /// **'Type d\'ajustement'**
  String get ajusterTypeTitre;

  /// No description provided for @ajusterQuantiteConstatee.
  ///
  /// In fr, this message translates to:
  /// **'Quantité constatée'**
  String get ajusterQuantiteConstatee;

  /// No description provided for @ajusterEcart.
  ///
  /// In fr, this message translates to:
  /// **'Écart : {v}'**
  String ajusterEcart(String v);

  /// No description provided for @ajusterStockActuel.
  ///
  /// In fr, this message translates to:
  /// **'Stock actuel'**
  String get ajusterStockActuel;

  /// No description provided for @ajusterMotifExemple.
  ///
  /// In fr, this message translates to:
  /// **'Ex. produit abîmé, erreur de comptage'**
  String get ajusterMotifExemple;

  /// No description provided for @ajusterTraceInfo.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré avec votre nom, la date et l\'heure. Le mouvement ne peut pas être modifié.'**
  String get ajusterTraceInfo;

  /// No description provided for @inscriptionNomExemple.
  ///
  /// In fr, this message translates to:
  /// **'Ex. nom de votre commerce'**
  String get inscriptionNomExemple;

  /// No description provided for @inscriptionTypeActivite.
  ///
  /// In fr, this message translates to:
  /// **'Type d\'activité'**
  String get inscriptionTypeActivite;

  /// No description provided for @inscriptionTelephone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone ou e-mail'**
  String get inscriptionTelephone;

  /// No description provided for @inscriptionNomPrenom.
  ///
  /// In fr, this message translates to:
  /// **'Prénom et nom'**
  String get inscriptionNomPrenom;

  /// No description provided for @inscriptionMotDePasseAide.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères minimum'**
  String get inscriptionMotDePasseAide;

  /// No description provided for @inscriptionConditions.
  ///
  /// In fr, this message translates to:
  /// **'J\'accepte les conditions d\'utilisation'**
  String get inscriptionConditions;

  /// No description provided for @activiteBoutique.
  ///
  /// In fr, this message translates to:
  /// **'Boutique'**
  String get activiteBoutique;

  /// No description provided for @activiteBoulangerie.
  ///
  /// In fr, this message translates to:
  /// **'Boulangerie'**
  String get activiteBoulangerie;

  /// No description provided for @activiteQuincaillerie.
  ///
  /// In fr, this message translates to:
  /// **'Quincaillerie'**
  String get activiteQuincaillerie;

  /// No description provided for @activiteAutre.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get activiteAutre;

  /// No description provided for @inscriptionTitre.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre entreprise'**
  String get inscriptionTitre;

  /// No description provided for @reglagesEssaiGratuit.
  ///
  /// In fr, this message translates to:
  /// **'Essai gratuit'**
  String get reglagesEssaiGratuit;

  /// No description provided for @reglagesJournal.
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'activité'**
  String get reglagesJournal;

  /// No description provided for @reglagesJournalSous.
  ///
  /// In fr, this message translates to:
  /// **'Qui a fait quoi, et quand'**
  String get reglagesJournalSous;

  /// No description provided for @journalTitre.
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'activité'**
  String get journalTitre;

  /// No description provided for @journalVide.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité enregistrée pour l\'instant.'**
  String get journalVide;

  /// No description provided for @journalChargerPlus.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus'**
  String get journalChargerPlus;

  /// No description provided for @journalSysteme.
  ///
  /// In fr, this message translates to:
  /// **'AfriStock'**
  String get journalSysteme;

  /// No description provided for @journalParAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Équipe AfriStock'**
  String get journalParAdmin;

  /// No description provided for @journalVenteDetail.
  ///
  /// In fr, this message translates to:
  /// **'{numero} · {montant}'**
  String journalVenteDetail(String numero, String montant);

  /// No description provided for @journalMotif.
  ///
  /// In fr, this message translates to:
  /// **'Motif : {motif}'**
  String journalMotif(String motif);

  /// No description provided for @journalAction_inscription.
  ///
  /// In fr, this message translates to:
  /// **'A créé le compte entreprise'**
  String get journalAction_inscription;

  /// No description provided for @journalAction_connexion.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get journalAction_connexion;

  /// No description provided for @journalAction_mot_de_passe_reinitialise.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe réinitialisé'**
  String get journalAction_mot_de_passe_reinitialise;

  /// No description provided for @journalAction_vente_creee.
  ///
  /// In fr, this message translates to:
  /// **'Vente enregistrée'**
  String get journalAction_vente_creee;

  /// No description provided for @journalAction_vente_annulee.
  ///
  /// In fr, this message translates to:
  /// **'Vente annulée'**
  String get journalAction_vente_annulee;

  /// No description provided for @journalAction_remboursement_enregistre.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement de dette enregistré'**
  String get journalAction_remboursement_enregistre;

  /// No description provided for @journalAction_client_cree.
  ///
  /// In fr, this message translates to:
  /// **'Client ajouté'**
  String get journalAction_client_cree;

  /// No description provided for @journalAction_client_modifie.
  ///
  /// In fr, this message translates to:
  /// **'Client modifié'**
  String get journalAction_client_modifie;

  /// No description provided for @journalAction_produit_cree.
  ///
  /// In fr, this message translates to:
  /// **'Produit ajouté'**
  String get journalAction_produit_cree;

  /// No description provided for @journalAction_produit_modifie.
  ///
  /// In fr, this message translates to:
  /// **'Produit modifié'**
  String get journalAction_produit_modifie;

  /// No description provided for @journalAction_produit_archive.
  ///
  /// In fr, this message translates to:
  /// **'Produit archivé'**
  String get journalAction_produit_archive;

  /// No description provided for @journalAction_produit_photo.
  ///
  /// In fr, this message translates to:
  /// **'Photo de produit modifiée'**
  String get journalAction_produit_photo;

  /// No description provided for @journalAction_logo_modifie.
  ///
  /// In fr, this message translates to:
  /// **'Logo de l\'entreprise modifié'**
  String get journalAction_logo_modifie;

  /// No description provided for @journalAction_parametres_modifies.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres de l\'entreprise modifiés'**
  String get journalAction_parametres_modifies;

  /// No description provided for @journalAction_employe_cree.
  ///
  /// In fr, this message translates to:
  /// **'Employé ajouté'**
  String get journalAction_employe_cree;

  /// No description provided for @journalAction_employe_modifie.
  ///
  /// In fr, this message translates to:
  /// **'Employé modifié'**
  String get journalAction_employe_modifie;

  /// No description provided for @journalAction_entreprise_suspendue.
  ///
  /// In fr, this message translates to:
  /// **'Compte suspendu'**
  String get journalAction_entreprise_suspendue;

  /// No description provided for @journalAction_entreprise_reactivee.
  ///
  /// In fr, this message translates to:
  /// **'Compte réactivé'**
  String get journalAction_entreprise_reactivee;

  /// No description provided for @journalAction_abonnement_modifie.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement modifié'**
  String get journalAction_abonnement_modifie;

  /// No description provided for @journalAction_autre.
  ///
  /// In fr, this message translates to:
  /// **'Action : {code}'**
  String journalAction_autre(String code);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
