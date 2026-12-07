// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String abonnementCopie(String valeur) {
    return '$valeur copié';
  }

  @override
  String get abonnementCopier => 'Copier';

  @override
  String get abonnementEnvoyerWhatsapp => 'Envoyer sur WhatsApp';

  @override
  String get abonnementEtape1 =>
      'Envoyez le montant du plan choisi à l\'un de ces numéros :';

  @override
  String abonnementEtape1Montant(String montant, String plan) {
    return 'Envoyez $montant (plan $plan) à l\'un de ces numéros :';
  }

  @override
  String get abonnementEtape2 =>
      'Indiquez cette référence dans le message du transfert :';

  @override
  String get abonnementEtape3 => 'Envoyez la capture du paiement par WhatsApp.';

  @override
  String get abonnementEtape3SansWhatsapp =>
      'Gardez la capture du paiement : elle sert de preuve.';

  @override
  String get abonnementEtape4 =>
      'Votre abonnement est prolongé dès que le paiement est vérifié.';

  @override
  String get abonnementExpireMessage =>
      'Vos données sont conservées. Payez votre abonnement ci-dessous : l\'accès revient dès que le paiement est vérifié.';

  @override
  String get abonnementExpireTitre => 'Abonnement expiré';

  @override
  String abonnementMessageWhatsapp(
    String entreprise,
    String reference,
    String plan,
  ) {
    return 'Bonjour, voici mon paiement d\'abonnement AfriStock.\nEntreprise : $entreprise\nRéférence : $reference\nPlan : $plan';
  }

  @override
  String abonnementParMois(String montant) {
    return '$montant / mois';
  }

  @override
  String get abonnementPasDeMoyen =>
      'Les numéros de paiement ne sont pas encore renseignés. Contactez l\'équipe AfriStock pour renouveler votre abonnement.';

  @override
  String get abonnementPasDeMoyenTitre => 'Paiement bientôt disponible';

  @override
  String get abonnementPayerTitre => 'Comment payer';

  @override
  String get abonnementSaspayTitre => 'Paiement sécurisé avec SasPay';

  @override
  String get abonnementSaspayDescription =>
      'Payez par Mobile Money ou carte. Votre abonnement est activé après confirmation du paiement.';

  @override
  String abonnementSaspayPayer(Object montant) {
    return 'Payer $montant avec SasPay';
  }

  @override
  String get abonnementSaspayVerifier => 'J\'ai payé — vérifier';

  @override
  String get abonnementSaspayEnAttente =>
      'Paiement en attente. Validez la demande sur votre téléphone puis vérifiez à nouveau.';

  @override
  String get abonnementSaspayConfirme =>
      'Paiement confirmé. Votre abonnement est activé.';

  @override
  String get abonnementSaspayExpire =>
      'Cette session de paiement a expiré. Vous pouvez en démarrer une nouvelle.';

  @override
  String get abonnementSaspayEchec =>
      'Le paiement n\'a pas abouti. Vous pouvez réessayer.';

  @override
  String get abonnementSaspayOuvertureErreur =>
      'Impossible d\'ouvrir la page de paiement SasPay.';

  @override
  String get abonnementSaspayPrixTitre => 'Tarif à configurer';

  @override
  String get abonnementSaspayPrix =>
      'Le prix de ce plan n\'est pas encore défini. Contactez l\'équipe AfriStock.';

  @override
  String get abonnementSaspayProprietaireTitre =>
      'Paiement réservé au propriétaire';

  @override
  String get abonnementSaspayProprietaire =>
      'Demandez au propriétaire de l\'entreprise d\'effectuer ou de renouveler le paiement.';

  @override
  String get abonnementSupportTitre => 'Besoin d\'aide ?';

  @override
  String get abonnementSupportDescription =>
      'Un souci avec votre abonnement ou votre paiement ? Contactez-nous.';

  @override
  String get abonnementSupportWhatsapp => 'Écrire sur WhatsApp';

  @override
  String get abonnementSupportEmail => 'Envoyer un e-mail';

  @override
  String get abonnementSupportOuvertureErreur =>
      'Impossible d\'ouvrir l\'application de messagerie. Utilisez les coordonnées affichées.';

  @override
  String get abonnementSupportMessageWhatsapp =>
      'Bonjour, j\'ai besoin d\'aide concernant mon abonnement AfriStock.';

  @override
  String get abonnementSupportEmailSujet => 'Assistance abonnement AfriStock';

  @override
  String get abonnementSupportEmailMessage =>
      'Bonjour,\n\nJ\'ai besoin d\'aide concernant mon abonnement AfriStock.\n\nMerci.';

  @override
  String get abonnementPlanActuel => 'Actuel';

  @override
  String get abonnementPlansTitre => 'Choisissez votre plan';

  @override
  String get abonnementPrixSurDemande => 'Prix sur demande';

  @override
  String abonnementProduits(String n) {
    return '$n produits';
  }

  @override
  String get abonnementProduitsIllimites => 'Produits illimités';

  @override
  String get abonnementReference => 'Votre référence';

  @override
  String get abonnementRetourConnexion => 'Retour à la connexion';

  @override
  String get abonnementStatutEnRetard => 'En retard de paiement';

  @override
  String get abonnementStatutExpire => 'Expiré';

  @override
  String abonnementTermineLe(String date) {
    return 'Terminé le $date';
  }

  @override
  String get abonnementTitre => 'Mon abonnement';

  @override
  String abonnementTitulaire(String nom) {
    return 'Au nom de $nom';
  }

  @override
  String abonnementUtilisateurs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n utilisateurs',
      one: '1 utilisateur',
    );
    return '$_temp0';
  }

  @override
  String get abonnementUtilisateursIllimites => 'Utilisateurs illimités';

  @override
  String abonnementValableJusquau(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String abonnementWhatsappImpossible(String numero) {
    return 'WhatsApp n\'a pas pu s\'ouvrir. Écrivez au $numero.';
  }

  @override
  String accueilAbonnementFin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Votre abonnement se termine dans $n jours.',
      one: 'Votre abonnement se termine demain.',
      zero: 'Votre abonnement se termine aujourd\'hui.',
    );
    return '$_temp0';
  }

  @override
  String get accueilRenouveler => 'Renouveler';

  @override
  String get ajusterCasse => 'Casse';

  @override
  String get ajusterEnregistrer => 'Enregistrer l\'ajustement';

  @override
  String get ajusterInventaire => 'Inventaire';

  @override
  String get ajusterMotif => 'Motif (obligatoire)';

  @override
  String get ajusterQuantitePerdue => 'Quantité perdue ou cassée';

  @override
  String get ajusterStockCompte => 'Stock réellement compté';

  @override
  String get ajusterTitre => 'Ajuster le stock';

  @override
  String alertesASurveiller(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n produits à surveiller',
      one: '1 produit à surveiller',
    );
    return '$_temp0';
  }

  @override
  String get alertesAucune => 'Aucun produit en rupture ou sous le seuil.';

  @override
  String alertesEnRupture(int n) {
    return '$n en rupture';
  }

  @override
  String get alertesIndisponibles => 'Alertes de stock indisponibles';

  @override
  String alertesStockBas(int n) {
    return '$n stock bas';
  }

  @override
  String get alertesStockOk => 'Stock en ordre';

  @override
  String get alertesVerification => 'Vérification du stock…';

  @override
  String get appNom => 'AfriStock';

  @override
  String get aucunMouvement => 'Aucun mouvement.';

  @override
  String get authSlogan => 'Gérez votre commerce, simplement.';

  @override
  String get boutonCreerEntreprise => 'Créer mon entreprise';

  @override
  String get boutonDejaUnCompte => 'J\'ai déjà un compte';

  @override
  String get boutonEssaiGratuit => 'Démarrer l\'essai gratuit';

  @override
  String get boutonRenouveler => 'Renouveler mon abonnement';

  @override
  String get boutonSeConnecter => 'Se connecter';

  @override
  String get caisseAjouterPanier => 'Ajouter au panier';

  @override
  String get caisseAucunProduit => 'Aucun produit à vendre.';

  @override
  String get caisseAutreNom => 'Essayez un autre nom ou une référence.';

  @override
  String get caisseCreerProduits =>
      'Créez d\'abord vos produits dans l\'onglet Produits.';

  @override
  String caisseDisponible(String stock) {
    return 'Disponible : $stock';
  }

  @override
  String get caissePrecisezProduits =>
      'Précisez la recherche pour voir les autres produits.';

  @override
  String get caisseQuantite => 'Quantité';

  @override
  String get caisseRecherche => 'Rechercher un produit';

  @override
  String caisseResteSeulement(String stock) {
    return 'Il n\'en reste que $stock';
  }

  @override
  String get caisseRuptureStock => 'Rupture de stock';

  @override
  String caisseStockDe(String stock) {
    return 'Stock : $stock';
  }

  @override
  String get caisseTitre => 'Nouvelle vente';

  @override
  String get caisseVider => 'Vider';

  @override
  String get caisseVoirPanier => 'Voir le panier';

  @override
  String get categorieBouton => 'Catégorie';

  @override
  String get categorieNouvelle => 'Nouvelle catégorie';

  @override
  String categorieProduitsConserves(int n) {
    return 'Les $n produits de cette catégorie seront conservés, sans catégorie.';
  }

  @override
  String get categorieRenommer => 'Renommer la catégorie';

  @override
  String categorieSupprimerTitre(String nom) {
    return 'Supprimer « $nom » ?';
  }

  @override
  String get categorieVide => 'Cette catégorie est vide.';

  @override
  String get categoriesAucune =>
      'Aucune catégorie.\\nAppuyez sur « Catégorie » pour en créer une.';

  @override
  String get champIdentifiant => 'E-mail ou téléphone';

  @override
  String get champMotDePasse => 'Mot de passe';

  @override
  String get champMotDePasse8 => 'Mot de passe (8 caractères minimum)';

  @override
  String get champNomEntreprise => 'Nom de l\'entreprise';

  @override
  String get champVotreNom => 'Votre nom';

  @override
  String get clientAdresse => 'Adresse (facultatif)';

  @override
  String get clientAdresseSimple => 'Adresse';

  @override
  String get clientAucunTrouve => 'Aucun client trouvé.';

  @override
  String get clientBouton => 'Client';

  @override
  String get clientChampNom => 'Nom ou entreprise';

  @override
  String get clientChoisir => 'Choisir un client';

  @override
  String get clientCreer => 'Créer le client';

  @override
  String get clientCreerEtChoisir => 'Créer et choisir';

  @override
  String get clientDePassage => 'Client de passage';

  @override
  String clientDoit(String montant) {
    return 'Doit $montant';
  }

  @override
  String get clientModifier => 'Modifier le client';

  @override
  String get clientNouveau => 'Nouveau client';

  @override
  String get clientPickerNomManquant => 'Saisissez le nom du client.';

  @override
  String get clientRechercher => 'Rechercher par nom ou téléphone';

  @override
  String get clientRetourListe => 'Retour à la liste';

  @override
  String get clientTelephoneAide => 'Utile pour le rappeler en cas de dette.';

  @override
  String get clientTelephoneFacultatif => 'Téléphone (facultatif)';

  @override
  String get clientTitreDefaut => 'Client';

  @override
  String get clientsAPayer => 'à payer';

  @override
  String get clientsARecevoir => 'À recevoir';

  @override
  String get clientsAjouterPremier =>
      'Appuyez sur « Client » pour ajouter le premier.';

  @override
  String get clientsAucun => 'Aucun client pour le moment.';

  @override
  String get clientsAucuneDette => 'Aucune dette en cours';

  @override
  String get clientsDettesReglees => 'Toutes les dettes sont réglées.';

  @override
  String get clientsFiltreDebiteurs => 'Avec dette';

  @override
  String get clientsPersonneNeDoit => 'Aucun client ne vous doit d\'argent.';

  @override
  String get clientsPrecisez =>
      'Précisez la recherche pour voir les autres clients.';

  @override
  String clientsResume(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients',
      one: '1 client',
    );
    String _temp1 = intl.Intl.pluralLogic(
      m,
      locale: localeName,
      other: '$m dettes',
      one: '1 dette',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get clientsTotalIndispo => 'Total des dettes indisponible';

  @override
  String get communAnnuler => 'Annuler';

  @override
  String get communAucune => 'Aucune';

  @override
  String get communChargementImpossible => 'Chargement impossible.';

  @override
  String get communConfirmer => 'Confirmer';

  @override
  String get communEnregistrer => 'Enregistrer';

  @override
  String get communModifier => 'Modifier';

  @override
  String get communNom => 'Nom';

  @override
  String get communObligatoire => 'Obligatoire';

  @override
  String get communReessayer => 'Réessayer';

  @override
  String get communRetirer => 'Retirer';

  @override
  String get communSupprimer => 'Supprimer';

  @override
  String get communValider => 'Valider';

  @override
  String get connexionMotDePasseOublie => 'Mot de passe oublié ?';

  @override
  String get connexionSousTitre =>
      'Heureux de vous revoir. Entrez vos identifiants.';

  @override
  String get connexionTitre => 'Connexion';

  @override
  String get dashboardAucuneVente => 'Aucune vente sur la période';

  @override
  String get dashboardCa => 'Chiffre d\'affaires';

  @override
  String get dashboardIndisponible => 'Indicateurs indisponibles';

  @override
  String dashboardJoursCourt(int n) {
    return '$n j';
  }

  @override
  String dashboardMeilleurs(int n) {
    return 'Meilleurs produits · $n jours';
  }

  @override
  String get dashboardMesVentes => 'Mes ventes aujourd\'hui';

  @override
  String dashboardPanierMoyen(String montant) {
    return 'Panier moyen $montant';
  }

  @override
  String dashboardVsAvant(int n) {
    return 'vs $n jours avant';
  }

  @override
  String get dashboardVsHier => 'vs hier';

  @override
  String get deconnexionAttenteConfirmer => 'Se déconnecter';

  @override
  String deconnexionAttenteMessage(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ventes sont gardées',
      one: '1 vente est gardée',
    );
    return '$_temp0 sur cet appareil et sera envoyée à votre prochaine connexion avec ce compte.';
  }

  @override
  String get deconnexionAttenteTitre => 'Des ventes n\'ont pas été envoyées';

  @override
  String dettesCarteARecevoir(String montant) {
    return 'À recevoir : $montant';
  }

  @override
  String dettesCarteDebiteurs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients vous doivent de l\'argent',
      one: '1 client vous doit de l\'argent',
    );
    return '$_temp0';
  }

  @override
  String get encaissementAjoutezProduits => 'Ajoutez des produits pour vendre.';

  @override
  String get encaissementArticles => 'Articles';

  @override
  String get encaissementAucuneDette => 'Aucune dette';

  @override
  String get encaissementClient => 'Client';

  @override
  String get encaissementClientAide => 'Facultatif, obligatoire pour un crédit';

  @override
  String get encaissementCreditManque =>
      'Choisissez un client : une vente à crédit est une dette à son nom.';

  @override
  String encaissementCreditMessage(String montant, String client) {
    return '$montant seront enregistrés comme dette de $client.';
  }

  @override
  String get encaissementCreditTitre => 'Vente à crédit';

  @override
  String encaissementDoitDeja(String montant) {
    return 'Doit déjà $montant';
  }

  @override
  String get encaissementEncaisserEn => 'Encaisser en';

  @override
  String get encaissementMixte => 'Paiement mixte (plusieurs modes)';

  @override
  String get encaissementMontantPaye => 'Montant payé';

  @override
  String get encaissementMontantRecu => 'Montant reçu';

  @override
  String get encaissementPanier => 'Panier';

  @override
  String get encaissementPanierVide => 'Le panier est vide.';

  @override
  String get encaissementReference =>
      'Référence de la transaction (facultatif)';

  @override
  String get encaissementRemiseAction => 'Remise sur cette ligne';

  @override
  String encaissementRemiseLigne(String montant) {
    return 'Remise : − $montant';
  }

  @override
  String encaissementRendu(String montant) {
    return 'Rendu de monnaie : $montant';
  }

  @override
  String encaissementResteAvecClient(String montant, String client) {
    return 'Reste $montant : dette au nom de $client.';
  }

  @override
  String encaissementResteSansClient(String montant) {
    return 'Reste $montant : choisissez un client pour l\'enregistrer en dette.';
  }

  @override
  String get encaissementRetirerClient => 'Retirer le client';

  @override
  String get encaissementTitre => 'Encaisser';

  @override
  String get encaissementTotalAPayer => 'Total à payer';

  @override
  String encaissementTotalAPayerDe(String montant) {
    return 'Total à payer : $montant';
  }

  @override
  String get encaissementValiderPartiel => 'Valider (paiement partiel)';

  @override
  String get encaissementValiderVente => 'Valider la vente';

  @override
  String get entreeEnregistrer => 'Enregistrer l\'entrée';

  @override
  String get entreeNote => 'Note (fournisseur, bon de livraison…)';

  @override
  String get entreePrixAchatUnitaire => 'Prix d\'achat unitaire';

  @override
  String get entreeQuantiteRecue => 'Quantité reçue';

  @override
  String get entreeTitre => 'Entrée de stock';

  @override
  String get equipeBoutonEmploye => 'Employé';

  @override
  String get equipeCompteActif => 'Compte actif';

  @override
  String get equipeCreer => 'Créer l\'employé';

  @override
  String get equipeDesactive => 'Désactivé';

  @override
  String get equipeIdentifiantAide => 'Servira d\'identifiant de connexion.';

  @override
  String equipeIdentifiantLigne(String identifiant) {
    return 'Identifiant : $identifiant';
  }

  @override
  String equipeModifierNom(String nom) {
    return 'Modifier $nom';
  }

  @override
  String get equipeNePeutPlus => 'Ne peut plus se connecter';

  @override
  String get equipeNouveauMdp => 'Nouveau mot de passe (facultatif)';

  @override
  String get equipeNouvelEmploye => 'Nouvel employé';

  @override
  String get equipePeutSeConnecter => 'Peut se connecter';

  @override
  String get equipeRole => 'Rôle';

  @override
  String equipeRoleFixe(String role) {
    return 'Rôle : $role (non modifiable)';
  }

  @override
  String get erreurConnexionTitre => 'Oups, un souci de connexion';

  @override
  String get erreurIdentifiant => 'Saisissez votre e-mail ou téléphone';

  @override
  String get erreurIdentiqueStock =>
      'Identique au stock actuel : rien à ajuster';

  @override
  String get erreurInconnue => 'Une erreur est survenue.';

  @override
  String get erreurMotDePasse => 'Saisissez votre mot de passe';

  @override
  String get erreurMotDePasse8 => 'Au moins 8 caractères';

  @override
  String get erreurNomEntreprise => 'Saisissez le nom de l\'entreprise';

  @override
  String get erreurNombre => 'Saisissez un nombre';

  @override
  String get erreurNombrePositif => 'Nombre positif';

  @override
  String get erreurQuantitePositive => 'Saisissez une quantité supérieure à 0';

  @override
  String get erreurReseau =>
      'Impossible de joindre le serveur. Vérifiez votre connexion Internet.';

  @override
  String erreurResteSeulement(String reste) {
    return 'Il n\'en reste que $reste';
  }

  @override
  String erreurServeurCode(String code) {
    return 'Une erreur est survenue ($code).';
  }

  @override
  String get erreurStockNegatif => 'Le stock ne peut pas être négatif';

  @override
  String get erreurVotreNom => 'Saisissez votre nom';

  @override
  String get etatRupture => 'Rupture';

  @override
  String get etatStockBas => 'Stock bas';

  @override
  String get ficheAJour => 'À jour';

  @override
  String get ficheAchats => 'Achats';

  @override
  String get ficheAucunAchat => 'Aucun achat pour le moment.';

  @override
  String ficheDetteLigne(String date, String montant) {
    return '$date · sur $montant';
  }

  @override
  String ficheDetteLignePayee(String date, String montant, String paye) {
    return '$date · sur $montant · déjà payé $paye';
  }

  @override
  String get ficheDettesARegler => 'Dettes à régler';

  @override
  String get ficheDoitEncore => 'Doit encore';

  @override
  String get ficheEncaisserRemboursement => 'Encaisser un remboursement';

  @override
  String get ficheHistoriqueAchats => 'Historique des achats';

  @override
  String get ficheRemboursementsRecus => 'Remboursements reçus';

  @override
  String get ficheSituation => 'Situation';

  @override
  String get ficheTotalAchete => 'Total acheté';

  @override
  String get filtreASurveiller => 'Stock bas';

  @override
  String get filtreEnRupture => 'Rupture';

  @override
  String get filtreTous => 'Tous';

  @override
  String get historiqueIndisponible => 'Historique indisponible.';

  @override
  String get homeAbonnement => 'Abonnement';

  @override
  String get homeAccesRapide => 'Accès rapide';

  @override
  String get homeActif => 'Actif';

  @override
  String get homeAucunAbonnement => 'Aucun abonnement';

  @override
  String homeBonjour(String prenom) {
    return 'Bonjour $prenom';
  }

  @override
  String homeEncoreJours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Encore $n jours',
      one: 'Encore 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get homeEssai => 'Essai';

  @override
  String get homeNouveau => 'Nouveau';

  @override
  String get homeRapportsSous => 'Ventes, stock, dettes · export PDF et Excel';

  @override
  String get homeRapportsTitre => 'Rapports';

  @override
  String get homeRuptures => 'Ruptures';

  @override
  String get homeSeDeconnecter => 'Se déconnecter';

  @override
  String get homeSeTermineAujourdhui => 'Se termine aujourd\'hui';

  @override
  String homeStatut(String statut) {
    return 'Statut : $statut';
  }

  @override
  String get inscriptionSousTitre => 'Essai gratuit, sans carte bancaire.';

  @override
  String get langueTitre => 'Langue';

  @override
  String get logoAide => 'Affiché sur vos factures PDF (JPEG ou PNG).';

  @override
  String get logoChanger => 'Changer le logo';

  @override
  String get logoChoisir => 'Choisir un logo';

  @override
  String get logoRetirer => 'Retirer';

  @override
  String get logoTitre => 'Logo de l\'entreprise';

  @override
  String get mdpOublieChampCode => 'Code à 6 chiffres';

  @override
  String get mdpOublieChampConfirmation => 'Confirmez le mot de passe';

  @override
  String get mdpOublieChampNouveau => 'Nouveau mot de passe';

  @override
  String get mdpOublieChangerIdentifiant => 'Changer d\'identifiant';

  @override
  String get mdpOublieEnvoyerCode => 'Envoyer le code';

  @override
  String get mdpOublieErreurCode => 'Saisissez le code à 6 chiffres';

  @override
  String get mdpOublieErreurConfirmation =>
      'Les deux mots de passe sont différents';

  @override
  String get mdpOublieReinitialiser => 'Changer le mot de passe';

  @override
  String get mdpOublieRenvoyer => 'Renvoyer un code';

  @override
  String get mdpOublieRetour => 'Retour à la connexion';

  @override
  String get mdpOublieSansEmail =>
      'Compte sans e-mail ? Demandez à votre responsable de réinitialiser votre mot de passe depuis Réglages › Équipe.';

  @override
  String get mdpOublieSousTitre =>
      'Saisissez l\'e-mail ou le téléphone de votre compte. Nous vous envoyons un code à six chiffres par e-mail.';

  @override
  String get mdpOublieSousTitreNouveau =>
      'Saisissez le code reçu par e-mail (valable 15 minutes) puis choisissez un nouveau mot de passe.';

  @override
  String get mdpOublieSucces =>
      'Mot de passe modifié. Connectez-vous avec le nouveau.';

  @override
  String get mdpOublieTitre => 'Mot de passe oublié';

  @override
  String get mdpOublieTitreNouveau => 'Nouveau mot de passe';

  @override
  String get mixteAjouter => 'Ajouter ce paiement';

  @override
  String get mixteSoldee => 'Tout est payé.';

  @override
  String get mixteTitre => 'Paiement en plusieurs modes';

  @override
  String get modeEspeces => 'Espèces';

  @override
  String get montantEntierFcfa => 'Montant entier en FCFA';

  @override
  String get mouvementAjustement => 'Ajustement';

  @override
  String get mouvementEntree => 'Entrée';

  @override
  String get mouvementRetour => 'Retour';

  @override
  String get mouvementVente => 'Vente';

  @override
  String get navAccueil => 'Accueil';

  @override
  String get navClients => 'Clients';

  @override
  String get navProduits => 'Stock';

  @override
  String get navReglages => 'Plus';

  @override
  String get navVentes => 'Ventes';

  @override
  String get notifALinstant => 'À l\'instant';

  @override
  String notifAbonnementFin(int jours, String plan, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      jours,
      locale: localeName,
      other: 'Votre abonnement $plan se termine dans $jours jours, le $date.',
      one: 'Votre abonnement $plan se termine demain.',
      zero: 'Votre abonnement $plan se termine aujourd\'hui.',
    );
    return '$_temp0';
  }

  @override
  String get notifAucune => 'Aucune notification';

  @override
  String get notifAucuneAide =>
      'Les ruptures, les stocks bas et les dettes échues apparaîtront ici.';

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
      other: '$jours jours',
      one: '1 jour',
    );
    return '$client doit encore $montant (facture $numero) depuis $_temp0.';
  }

  @override
  String notifIlYaH(int n) {
    return 'Il y a $n h';
  }

  @override
  String notifIlYaMin(int n) {
    return 'Il y a $n min';
  }

  @override
  String notifRupture(String produit) {
    return '$produit est en rupture de stock.';
  }

  @override
  String notifStockBas(String produit, String stock) {
    return '$produit : il n\'en reste que $stock.';
  }

  @override
  String get notifTitre => 'Notifications';

  @override
  String get notifTitreAbonnement => 'Fin d\'abonnement';

  @override
  String get notifTitreDette => 'Dette échue';

  @override
  String get notifTitreRupture => 'Rupture de stock';

  @override
  String get notifTitreStockBas => 'Stock bas';

  @override
  String get notifToutLu => 'Tout marquer comme lu';

  @override
  String get parametresDelaiAide =>
      'Au-delà, vous êtes prévenu par une notification.';

  @override
  String get parametresDelaiDette => 'Délai avant qu\'une dette soit échue';

  @override
  String get parametresDelaiEntre => 'Un nombre de jours entre 1 et 365';

  @override
  String get parametresEnregistres => 'Paramètres enregistrés.';

  @override
  String get parametresJours => 'jours';

  @override
  String get parametresMentions => 'Mentions légales de la facture';

  @override
  String get parametresMentionsAide => 'Ex. « Merci de votre confiance ».';

  @override
  String get parametresNiu => 'NIU (numéro de contribuable)';

  @override
  String get parametresPrefixe => 'Préfixe des factures';

  @override
  String get parametresPrefixeAide =>
      'Ex. FAC donnera FAC-0001. Lettres, chiffres, tirets.';

  @override
  String get parametresPrefixeCaracteres =>
      'Lettres, chiffres, tirets uniquement';

  @override
  String get parametresPrefixeLongueur => '1 à 10 caractères';

  @override
  String get parametresSectionEntreprise => 'Entreprise';

  @override
  String get parametresSectionFacturation => 'Facturation et taxes';

  @override
  String get parametresSeuilAide =>
      'Appliqué aux nouveaux produits sans seuil.';

  @override
  String get parametresTauxEntre => 'Un taux entre 0 et 100';

  @override
  String get parametresTauxTva => 'Taux de TVA';

  @override
  String get parametresTelephone => 'Téléphone';

  @override
  String get parametresTitre => 'Paramètres de l\'entreprise';

  @override
  String get parametresTvaAide => '19,25 % au Cameroun';

  @override
  String get periodeAnnulees => 'Annulées';

  @override
  String get periodeAujourdhui => 'Aujourd\'hui';

  @override
  String get periodeToutes => 'Toutes';

  @override
  String get photoChanger => 'Changer la photo';

  @override
  String get photoChoisir => 'Choisir une photo';

  @override
  String photoNonEnvoyee(String message) {
    return 'Produit enregistré, mais la photo n\'a pas pu être envoyée : $message';
  }

  @override
  String get photoRetirer => 'Retirer la photo';

  @override
  String produitAlerteA(String niveau) {
    return 'Alerte à $niveau';
  }

  @override
  String get produitArchive => 'Produit archivé';

  @override
  String get produitArchiverBouton => 'Archiver';

  @override
  String get produitArchiverLe => 'Archiver le produit';

  @override
  String get produitArchiverMessage =>
      'Il n\'apparaîtra plus dans les listes ni dans les ventes. Son historique est conservé et vous pourrez le restaurer.';

  @override
  String get produitArchiverTitre => 'Archiver ce produit ?';

  @override
  String get produitBoutonAjuster => 'Ajuster';

  @override
  String get produitBoutonEntree => 'Entrée';

  @override
  String get produitChampNom => 'Nom du produit';

  @override
  String get produitChampReference => 'Référence';

  @override
  String get produitChampUnite => 'Unité';

  @override
  String get produitCreer => 'Créer le produit';

  @override
  String get produitEnStock => 'en stock';

  @override
  String get produitHistorique => 'Historique des mouvements';

  @override
  String get produitModifier => 'Modifier le produit';

  @override
  String get produitNouveau => 'Nouveau produit';

  @override
  String get produitPrixAchat => 'Prix d\'achat';

  @override
  String get produitPrixVente => 'Prix de vente';

  @override
  String get produitReference => 'Référence';

  @override
  String get produitRestaurerLe => 'Restaurer le produit';

  @override
  String get produitSectionInfos => 'Informations';

  @override
  String get produitSectionPrix => 'Prix';

  @override
  String get produitSectionStock => 'Stock';

  @override
  String get produitSeuilAide =>
      'Alerte quand le stock descend à ce niveau. Vide = réglage par défaut.';

  @override
  String get produitSeuilChamp => 'Seuil d\'alerte';

  @override
  String get produitSeuilDefaut => 'Seuil d\'alerte par défaut';

  @override
  String get produitStockActuel => 'Stock actuel';

  @override
  String produitStockActuelDe(String nom, String stock) {
    return '$nom — stock actuel : $stock';
  }

  @override
  String get produitStockDepart => 'Stock initial';

  @override
  String get produitStockSuffisant => 'Stock suffisant';

  @override
  String get produitsAjouterPremier =>
      'Appuyez sur « + » pour ajouter votre premier produit.';

  @override
  String get produitsAucunCorrespond => 'Aucun produit ne correspond.';

  @override
  String get produitsAucunPourLeMoment => 'Aucun produit pour le moment.';

  @override
  String get produitsBoutonProduit => 'Produit';

  @override
  String get produitsCategories => 'Catégories';

  @override
  String produitsCompte(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n produits',
      one: '1 produit',
      zero: '0 produit',
    );
    return '$_temp0';
  }

  @override
  String get produitsEssayerAutre =>
      'Essayez une autre recherche ou retirez un filtre.';

  @override
  String get produitsFiltrerCategorie => 'Filtrer par catégorie';

  @override
  String get produitsRecherche => 'Rechercher un produit';

  @override
  String get produitsTitreArchives => 'Produits archivés';

  @override
  String get produitsToutesCategories => 'Toutes les catégories';

  @override
  String get produitsVoirActifs => 'Voir les produits actifs';

  @override
  String get produitsVoirArchives => 'Voir les archives';

  @override
  String get rapportsAReappro => 'À réapprovisionner';

  @override
  String get rapportsAnciennete0 => 'aujourd\'hui';

  @override
  String get rapportsAnciennete1 => 'hier';

  @override
  String rapportsAncienneteN(int n) {
    return 'il y a $n jours';
  }

  @override
  String get rapportsAnnulees => 'Ventes annulées';

  @override
  String get rapportsAucunDebiteur => 'Aucun client ne doit d\'argent.';

  @override
  String get rapportsAucuneVente => 'Aucune vente sur la période.';

  @override
  String get rapportsChoisir => 'Choisir';

  @override
  String get rapportsClientsDoivent => 'Clients qui doivent';

  @override
  String rapportsDetteLigne(int n, String anciennete) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dettes',
      one: '1 dette',
    );
    return '$_temp0 · la plus ancienne : $anciennete';
  }

  @override
  String rapportsDontRemb(String montant) {
    return 'dont $montant de remboursements de dettes';
  }

  @override
  String rapportsDuAu(String du, String au) {
    return 'Du $du au $au';
  }

  @override
  String get rapportsEncParMode => 'Encaissements par mode';

  @override
  String get rapportsEncaisse => 'Encaissé sur la période';

  @override
  String get rapportsExporter => 'Exporter';

  @override
  String rapportsExporterEn(String format) {
    return 'Exporter en $format';
  }

  @override
  String rapportsLe(String date) {
    return 'Le $date';
  }

  @override
  String get rapportsMarge => 'Marge potentielle';

  @override
  String rapportsNbVentes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ventes',
      one: '1 vente',
    );
    return '$_temp0';
  }

  @override
  String get rapportsOngletDettes => 'Dettes';

  @override
  String get rapportsPanierMoyen => 'Panier moyen';

  @override
  String get rapportsParProduit => 'Par produit';

  @override
  String get rapportsParVendeur => 'Par vendeur';

  @override
  String get rapportsPeriode7j => '7 jours';

  @override
  String get rapportsPeriodeMois => 'Ce mois';

  @override
  String get rapportsPeriodePerso => 'Personnalisée';

  @override
  String get rapportsProduitsEnStock => 'Produits en stock';

  @override
  String get rapportsRemises => 'Remises accordées';

  @override
  String rapportsSeuil(String seuil) {
    return 'Seuil : $seuil';
  }

  @override
  String get rapportsStockOk => 'Tout le stock est au-dessus des seuils.';

  @override
  String get rapportsStocksBas => 'Stocks bas';

  @override
  String get rapportsValeurAchat => 'Valeur d\'achat';

  @override
  String get rapportsValeurVente => 'Valeur de vente';

  @override
  String get recuPaiements => 'Paiements';

  @override
  String get recuPartagerFacture => 'Partager la facture (PDF)';

  @override
  String get recuPartagerRecu => 'Partager le reçu (PDF)';

  @override
  String get recuPaye => 'Payé';

  @override
  String get recuRemise => 'Remise';

  @override
  String get recuResteAPayer => 'Reste à payer';

  @override
  String get recuSousTotal => 'Sous-total';

  @override
  String get recuTotalHt => 'Total HT';

  @override
  String get recuTotalTtc => 'Total TTC';

  @override
  String recuTva(String taux) {
    return 'TVA ($taux %)';
  }

  @override
  String get recuTvaIncluse => 'TVA incluse';

  @override
  String get reglagesCategories => 'Catégories de produits';

  @override
  String get reglagesCategoriesSous => 'Organiser votre catalogue';

  @override
  String get reglagesEquipe => 'Équipe';

  @override
  String get reglagesEquipeSous => 'Employés, rôles et accès';

  @override
  String get reglagesGestion => 'Gestion de l\'entreprise';

  @override
  String get reglagesParametresSous => 'Profil, TVA et facture';

  @override
  String remboursementClientDoit(String client, String montant) {
    return '$client doit $montant';
  }

  @override
  String remboursementEnregistreReste(String montant, String reste) {
    return 'Remboursement de $montant enregistré. Reste dû : $reste.';
  }

  @override
  String remboursementEnregistreSolde(String montant) {
    return 'Remboursement de $montant enregistré. Le client ne doit plus rien.';
  }

  @override
  String get remboursementEnregistrer => 'Enregistrer le remboursement';

  @override
  String remboursementIlRestera(String montant) {
    return 'Il restera $montant à payer.';
  }

  @override
  String get remboursementModePaiement => 'Mode de paiement';

  @override
  String get remboursementMontantInvalide =>
      'Saisissez un montant entier en FCFA';

  @override
  String get remboursementMontantPositif =>
      'Le montant doit être supérieur à 0';

  @override
  String remboursementPlusQueDette(String montant) {
    return 'Plus que la dette : $montant';
  }

  @override
  String get remboursementSoldeTout => 'Cette somme solde toute la dette.';

  @override
  String get remboursementTitre => 'Remboursement';

  @override
  String get remboursementToutSolder => 'Tout solder';

  @override
  String get remiseLigneChamp => 'Montant de la remise';

  @override
  String remiseLigneMax(String montant) {
    return 'Au plus $montant';
  }

  @override
  String remiseLigneTitre(String produit) {
    return 'Remise sur $produit';
  }

  @override
  String get roleComptable => 'Comptable';

  @override
  String get roleMagasinier => 'Magasinier';

  @override
  String get roleProprietaire => 'Propriétaire';

  @override
  String get roleVendeur => 'Vendeur / Caissier';

  @override
  String get statutAnnulee => 'Annulée';

  @override
  String get statutImpayee => 'Impayée';

  @override
  String get statutPartielle => 'Partielle';

  @override
  String get statutPayee => 'Payée';

  @override
  String syncAEnvoyer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ventes à envoyer',
      one: '1 vente à envoyer',
    );
    return '$_temp0';
  }

  @override
  String syncAVerifier(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ventes à vérifier',
      one: '1 vente à vérifier',
    );
    return '$_temp0';
  }

  @override
  String get syncAbandonner => 'Abandonner';

  @override
  String get syncAbandonnerMessage =>
      'Elle n\'a pas été enregistrée sur le serveur : elle disparaît de cet appareil et le stock n\'est pas modifié.';

  @override
  String get syncAbandonnerTitre => 'Abandonner cette vente ?';

  @override
  String get syncConflitExplication =>
      'Le serveur a refusé cette vente. Corrigez la cause (par exemple réapprovisionnez le stock) puis réessayez, ou abandonnez-la.';

  @override
  String get syncConnecte => 'Connecté au serveur';

  @override
  String syncCreeLe(String date) {
    return 'Faite le $date';
  }

  @override
  String syncDerniere(String date) {
    return 'Dernière synchronisation : $date';
  }

  @override
  String get syncEnCours => 'Synchronisation en cours…';

  @override
  String get syncEtatAttente => 'En attente';

  @override
  String get syncEtatConflit => 'À vérifier';

  @override
  String get syncHorsLigne => 'Hors ligne';

  @override
  String syncHorsLigneAttente(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ventes en attente',
      one: '1 vente en attente',
    );
    return 'Hors ligne · $_temp0';
  }

  @override
  String get syncJamais => 'Pas encore de synchronisation';

  @override
  String get syncMaintenant => 'Synchroniser maintenant';

  @override
  String syncPaye(String paye) {
    return 'Payé : $paye';
  }

  @override
  String syncPayeReste(String paye, String reste) {
    return 'Payé : $paye · reste $reste';
  }

  @override
  String get syncReessayer => 'Réessayer';

  @override
  String get syncTitre => 'Synchronisation';

  @override
  String get syncToutAJour => 'Tout est synchronisé';

  @override
  String get syncToutAJourAide =>
      'Les ventes faites sans connexion apparaîtront ici jusqu\'à leur envoi.';

  @override
  String syncVenteTitre(String montant) {
    return 'Vente de $montant';
  }

  @override
  String get uniteBouteille => 'bouteille';

  @override
  String get uniteCarton => 'carton';

  @override
  String get uniteLitre => 'litre';

  @override
  String get uniteMetre => 'mètre';

  @override
  String get unitePaquet => 'paquet';

  @override
  String get unitePiece => 'pièce';

  @override
  String get uniteSac => 'sac';

  @override
  String get venteAnnulee => 'Vente annulée';

  @override
  String venteAnnuleeMotif(String motif) {
    return 'Vente annulée : $motif';
  }

  @override
  String get venteAnnulerBouton => 'Annuler la vente';

  @override
  String get venteAnnulerMessage =>
      'Les articles sont remis en stock et la dette éventuelle est annulée. La vente reste consultable.';

  @override
  String get venteAnnulerTitre => 'Annuler cette vente ?';

  @override
  String get venteEnregistree => 'Vente enregistrée';

  @override
  String get venteGarder => 'Garder la vente';

  @override
  String venteHorsLigneMessage(String montant) {
    return '$montant : la vente est gardée sur cet appareil et sera envoyée dès le retour de la connexion.';
  }

  @override
  String get venteHorsLigneOk => 'Compris';

  @override
  String get venteHorsLigneTitre => 'Vente enregistrée hors ligne';

  @override
  String get venteMotifCourt => 'Expliquez le motif (3 caractères minimum)';

  @override
  String get venteTitreDefaut => 'Vente';

  @override
  String get ventesAEnvoyer => 'À envoyer';

  @override
  String get ventesAEnvoyerAide =>
      'Faites hors ligne, pas encore enregistrées sur le serveur';

  @override
  String get ventesAppuyerVendre =>
      'Appuyez sur « Vendre » pour enregistrer la première.';

  @override
  String get ventesAucune => 'Aucune vente pour le moment.';

  @override
  String get ventesAucuneAnnulee => 'Aucune vente annulée.';

  @override
  String get ventesEncaisseAujourdhui => 'Encaissé aujourd\'hui';

  @override
  String get ventesEncaissementsIndispo => 'Encaissements indisponibles';

  @override
  String ventesRefRecu(String mode, String ref) {
    return '$mode · réf. $ref';
  }

  @override
  String ventesSeulesRecentes(int n) {
    return 'Seules les $n ventes les plus récentes sont affichées.';
  }

  @override
  String get ventesVendre => 'Vendre';

  @override
  String get connexionExemple => 'exemple@mail.com';

  @override
  String get connexionPasDeCompte => 'Pas encore de compte ?';

  @override
  String get homeTableauDeBord => 'Tableau de bord';

  @override
  String get homeVentesDuJour => 'Ventes du jour';

  @override
  String get homeProduits => 'Produits';

  @override
  String homeStockTotal(String n) {
    return 'Stock total : $n';
  }

  @override
  String get homeClients => 'Clients';

  @override
  String homeDettesARelancer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dettes à relancer',
      one: '1 dette à relancer',
    );
    return '$_temp0';
  }

  @override
  String get homeDettesEnCours => 'Dettes en cours';

  @override
  String homeNClients(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients',
      one: '1 client',
    );
    return '$_temp0';
  }

  @override
  String alertesSousSeuil(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n produits sous le seuil d\'alerte',
      one: '1 produit sous le seuil d\'alerte',
    );
    return '$_temp0';
  }

  @override
  String get reglagesProfil => 'Profil de l\'entreprise';

  @override
  String get reglagesProfilSous => 'Nom, logo, NIU, adresse';

  @override
  String get reglagesEquipeRoles => 'Employés et rôles';

  @override
  String get reglagesEquipeRolesSous => 'Vendeur, magasinier, comptable';

  @override
  String get reglagesTaxes => 'Taxes et factures';

  @override
  String get reglagesTaxesSous => 'TVA, numérotation, modèle';

  @override
  String get reglagesLangue => 'Devise et langue';

  @override
  String get reglagesAlertes => 'Alertes de stock';

  @override
  String get reglagesAlertesSous => 'Seuil par défaut, délai des dettes';

  @override
  String get reglagesAbonnement => 'Mon abonnement';

  @override
  String get reglagesAbonnementSous => 'Plan, échéance, paiement';

  @override
  String get reglagesSauvegarde => 'Sauvegarde et export';

  @override
  String get reglagesSauvegardeSous => 'Télécharger mes données';

  @override
  String get communFermer => 'Fermer';

  @override
  String get reglagesTitre => 'Paramètres';

  @override
  String caisseClient(String nom) {
    return 'Client : $nom';
  }

  @override
  String get caisseComptoir => 'comptoir';

  @override
  String caisseNArticles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String caisseRemiseMontant(String montant) {
    return 'Remise : $montant';
  }

  @override
  String get caisseTotal => 'Total';

  @override
  String get caisseMobileMoney => 'Mobile Money';

  @override
  String get caisseCredit => 'Crédit';

  @override
  String get caisseEncaisser => 'Encaisser';

  @override
  String get produitsEntreeStock => 'Entrée de stock';

  @override
  String produitsValeur(String v) {
    return 'Valeur : $v';
  }

  @override
  String produitRef(String ref) {
    return 'Réf. $ref';
  }

  @override
  String get etatEnStock => 'En stock';

  @override
  String get clientsTitre => 'Clients et dettes';

  @override
  String clientsResumeEcheances(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients',
      one: '1 client',
    );
    String _temp1 = intl.Intl.pluralLogic(
      m,
      locale: localeName,
      other: '$m échéances dépassées',
      one: '1 échéance dépassée',
      zero: 'aucune échéance dépassée',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String clientDernierAchat(String quand) {
    return 'Dernier achat : $quand';
  }

  @override
  String get clientAucunAchat => 'Aucun achat';

  @override
  String get quandAujourdhui => 'aujourd\'hui';

  @override
  String get quandHier => 'hier';

  @override
  String quandJours(int n) {
    return '$n j';
  }

  @override
  String quandSemaines(int n) {
    return '$n sem.';
  }

  @override
  String quandMois(int n) {
    return '$n mois';
  }

  @override
  String get statutEnRetard => 'En retard';

  @override
  String get statutEcheanceProche => 'Échéance proche';

  @override
  String get statutEnCours => 'En cours';

  @override
  String get statutAJour => 'À jour';

  @override
  String get communRetour => 'Retour';

  @override
  String get ficheSoldeDette => 'Solde dette';

  @override
  String ficheDejaRembourse(String paye, String total) {
    return '$paye déjà remboursés sur $total';
  }

  @override
  String get ficheRelancer => 'Relancer';

  @override
  String get ficheRembourser => 'Rembourser';

  @override
  String get ficheOngletAchats => 'Achats';

  @override
  String get ficheOngletDettes => 'Dettes';

  @override
  String get ficheOngletPaiements => 'Paiements';

  @override
  String get ficheAchatCredit => 'Achat à crédit';

  @override
  String get ficheAchat => 'Achat';

  @override
  String get ficheSoldee => 'Soldée';

  @override
  String get ficheAucunPaiement => 'Aucun paiement enregistré.';

  @override
  String ficheRelanceMessage(String nom, String montant, String entreprise) {
    return 'Bonjour $nom, il vous reste $montant à régler chez $entreprise. Merci !';
  }

  @override
  String get rapportsOngletMarges => 'Marges';

  @override
  String get rapportsOngletCaisse => 'Caisse';

  @override
  String get rapportsExcel => 'Excel';

  @override
  String get rapportsExporterPdf => 'Exporter en PDF';

  @override
  String get rapportsVentesDuJour => 'Ventes du jour';

  @override
  String rapportsVentesSur(int n) {
    return 'Ventes sur $n jours';
  }

  @override
  String get rapportsMeilleursProduits => 'Meilleurs produits';

  @override
  String get rapportsCoutAchat => 'Coût d\'achat';

  @override
  String get rapportsTauxMarge => 'Taux de marge';

  @override
  String rapportsTauxLigne(String t) {
    return 'Taux de marge : $t %';
  }

  @override
  String get clotureTotalEncaisse => 'Total encaissé';

  @override
  String get clotureEspecesAttendues => 'Espèces attendues';

  @override
  String get clotureACredit => 'Ventes à crédit';

  @override
  String get clotureEspecesComptees => 'Espèces comptées';

  @override
  String clotureEcart(String v) {
    return 'Écart : $v';
  }

  @override
  String get clotureEcartNul => 'Caisse juste';

  @override
  String get reglagesCloture => 'Clôture de caisse';

  @override
  String get reglagesClotureSous => 'Ce qui est entré en caisse aujourd\'hui';

  @override
  String get produitNomExemple => 'Ex. nom du produit';

  @override
  String get produitReferenceAuto => 'Auto';

  @override
  String get produitChoisirCategorie => 'Choisir une catégorie';

  @override
  String get produitEnregistrerBouton => 'Enregistrer le produit';

  @override
  String get photoAjouter => 'Ajouter une photo';

  @override
  String get photoFacultatif => 'Facultatif';

  @override
  String recuFactureDate(String numero, String date) {
    return 'Facture $numero · $date';
  }

  @override
  String recuDateHeure(String jour, String heure) {
    return '$jour à $heure';
  }

  @override
  String get recuVendeur => 'Vendeur';

  @override
  String get recuModePaiement => 'Mode de paiement';

  @override
  String recuTvaIncluseLigne(String taux) {
    return 'TVA incluse ($taux %)';
  }

  @override
  String recuPaiementLigne(String mode) {
    return 'Paiement : $mode';
  }

  @override
  String recuEcheance(String date) {
    return 'Échéance : $date';
  }

  @override
  String get recuPartagerWhatsapp => 'Partager sur WhatsApp';

  @override
  String get recuImprimer => 'Imprimer / PDF';

  @override
  String get recuEncaisserReste => 'Encaisser le reste';

  @override
  String get recuPartager => 'Partager';

  @override
  String get recuAnnulationInfo =>
      'L\'annulation exige un motif et réintègre le stock.';

  @override
  String get ajusterPerte => 'Perte';

  @override
  String get ajusterCorrection => 'Correction';

  @override
  String get ajusterTypeTitre => 'Type d\'ajustement';

  @override
  String get ajusterQuantiteConstatee => 'Quantité constatée';

  @override
  String ajusterEcart(String v) {
    return 'Écart : $v';
  }

  @override
  String get ajusterStockActuel => 'Stock actuel';

  @override
  String get ajusterMotifExemple => 'Ex. produit abîmé, erreur de comptage';

  @override
  String get ajusterTraceInfo =>
      'Enregistré avec votre nom, la date et l\'heure. Le mouvement ne peut pas être modifié.';

  @override
  String get inscriptionNomExemple => 'Ex. nom de votre commerce';

  @override
  String get inscriptionTypeActivite => 'Type d\'activité';

  @override
  String get inscriptionTelephone => 'Téléphone ou e-mail';

  @override
  String get inscriptionNomPrenom => 'Prénom et nom';

  @override
  String get inscriptionMotDePasseAide => '8 caractères minimum';

  @override
  String get inscriptionConditions =>
      'J\'accepte les conditions d\'utilisation';

  @override
  String get activiteBoutique => 'Boutique';

  @override
  String get activiteBoulangerie => 'Boulangerie';

  @override
  String get activiteQuincaillerie => 'Quincaillerie';

  @override
  String get activiteAutre => 'Autre';

  @override
  String get inscriptionTitre => 'Créez votre entreprise';

  @override
  String get reglagesEssaiGratuit => 'Essai gratuit';

  @override
  String get reglagesJournal => 'Journal d\'activité';

  @override
  String get reglagesJournalSous => 'Qui a fait quoi, et quand';

  @override
  String get journalTitre => 'Journal d\'activité';

  @override
  String get journalVide => 'Aucune activité enregistrée pour l\'instant.';

  @override
  String get journalChargerPlus => 'Voir plus';

  @override
  String get journalSysteme => 'AfriStock';

  @override
  String get journalParAdmin => 'Équipe AfriStock';

  @override
  String journalVenteDetail(String numero, String montant) {
    return '$numero · $montant';
  }

  @override
  String journalMotif(String motif) {
    return 'Motif : $motif';
  }

  @override
  String get journalAction_inscription => 'A créé le compte entreprise';

  @override
  String get journalAction_connexion => 'Connexion';

  @override
  String get journalAction_mot_de_passe_reinitialise =>
      'Mot de passe réinitialisé';

  @override
  String get journalAction_vente_creee => 'Vente enregistrée';

  @override
  String get journalAction_vente_annulee => 'Vente annulée';

  @override
  String get journalAction_remboursement_enregistre =>
      'Remboursement de dette enregistré';

  @override
  String get journalAction_client_cree => 'Client ajouté';

  @override
  String get journalAction_client_modifie => 'Client modifié';

  @override
  String get journalAction_produit_cree => 'Produit ajouté';

  @override
  String get journalAction_produit_modifie => 'Produit modifié';

  @override
  String get journalAction_produit_archive => 'Produit archivé';

  @override
  String get journalAction_produit_photo => 'Photo de produit modifiée';

  @override
  String get journalAction_logo_modifie => 'Logo de l\'entreprise modifié';

  @override
  String get journalAction_parametres_modifies =>
      'Paramètres de l\'entreprise modifiés';

  @override
  String get journalAction_employe_cree => 'Employé ajouté';

  @override
  String get journalAction_employe_modifie => 'Employé modifié';

  @override
  String get journalAction_entreprise_suspendue => 'Compte suspendu';

  @override
  String get journalAction_entreprise_reactivee => 'Compte réactivé';

  @override
  String get journalAction_abonnement_modifie => 'Abonnement modifié';

  @override
  String journalAction_autre(String code) {
    return 'Action : $code';
  }
}
