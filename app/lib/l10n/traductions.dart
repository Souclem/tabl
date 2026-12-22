import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'traductions_de.dart';
import 'traductions_en.dart';
import 'traductions_es.dart';
import 'traductions_fr.dart';
import 'traductions_it.dart';
import 'traductions_nl.dart';
import 'traductions_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Traductions
/// returned by `Traductions.of(context)`.
///
/// Applications need to include `Traductions.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/traductions.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Traductions.localizationsDelegates,
///   supportedLocales: Traductions.supportedLocales,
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
/// be consistent with the languages listed in the Traductions.supportedLocales
/// property.
abstract class Traductions {
  Traductions(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Traductions of(BuildContext context) {
    return Localizations.of<Traductions>(context, Traductions)!;
  }

  static const LocalizationsDelegate<Traductions> delegate =
      _TraductionsDelegate();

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
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('nl'),
    Locale('pt'),
  ];

  /// No description provided for @aAccepteVotreDemandeDe.
  ///
  /// In fr, this message translates to:
  /// **' a accepté votre demande de suivi.'**
  String get aAccepteVotreDemandeDe;

  /// No description provided for @aAime.
  ///
  /// In fr, this message translates to:
  /// **'a aimé'**
  String get aAime;

  /// No description provided for @aAimeVotreCommentaire.
  ///
  /// In fr, this message translates to:
  /// **' a aimé votre commentaire'**
  String get aAimeVotreCommentaire;

  /// No description provided for @aAimeVotreMomentOu.
  ///
  /// In fr, this message translates to:
  /// **' a aimé votre moment{ou}.'**
  String aAimeVotreMomentOu(Object ou);

  /// No description provided for @aAZ.
  ///
  /// In fr, this message translates to:
  /// **'A à Z'**
  String get aAZ;

  /// No description provided for @abandonner.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner'**
  String get abandonner;

  /// No description provided for @abandonnerLesModifications.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner les modifications ?'**
  String get abandonnerLesModifications;

  /// No description provided for @aBoire.
  ///
  /// In fr, this message translates to:
  /// **'À boire'**
  String get aBoire;

  /// No description provided for @abonne.
  ///
  /// In fr, this message translates to:
  /// **'Abonné'**
  String get abonne;

  /// No description provided for @abonnements.
  ///
  /// In fr, this message translates to:
  /// **'abonnements'**
  String get abonnements;

  /// No description provided for @abonnementsAbonnementsNombre.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements · {abonnementsNombre}'**
  String abonnementsAbonnementsNombre(Object abonnementsNombre);

  /// No description provided for @abonnes.
  ///
  /// In fr, this message translates to:
  /// **'Abonnés'**
  String get abonnes;

  /// No description provided for @abonnesAbonnesNombre.
  ///
  /// In fr, this message translates to:
  /// **'Abonnés · {abonnesNombre}'**
  String abonnesAbonnesNombre(Object abonnesNombre);

  /// No description provided for @abonnesMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'abonnés'**
  String get abonnesMinuscule;

  /// No description provided for @accepter.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get accepter;

  /// No description provided for @accessibilite.
  ///
  /// In fr, this message translates to:
  /// **'Accessibilité'**
  String get accessibilite;

  /// No description provided for @aCommenteVotreMomentOu.
  ///
  /// In fr, this message translates to:
  /// **' a commenté votre moment{ou}'**
  String aCommenteVotreMomentOu(Object ou);

  /// No description provided for @active.
  ///
  /// In fr, this message translates to:
  /// **'activé'**
  String get active;

  /// No description provided for @activeVariante.
  ///
  /// In fr, this message translates to:
  /// **'Active'**
  String get activeVariante;

  /// No description provided for @aDecouvrir.
  ///
  /// In fr, this message translates to:
  /// **'À découvrir'**
  String get aDecouvrir;

  /// No description provided for @admin.
  ///
  /// In fr, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @adoreParCeuxQueVous.
  ///
  /// In fr, this message translates to:
  /// **'Adoré par ceux que vous suivez.'**
  String get adoreParCeuxQueVous;

  /// No description provided for @adressesDecouvertes.
  ///
  /// In fr, this message translates to:
  /// **'adresses\ndécouvertes'**
  String get adressesDecouvertes;

  /// No description provided for @affiche.
  ///
  /// In fr, this message translates to:
  /// **'Affiche'**
  String get affiche;

  /// No description provided for @afficherLeMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le mot de passe'**
  String get afficherLeMotDePasse;

  /// No description provided for @aideEtContact.
  ///
  /// In fr, this message translates to:
  /// **'Aide et contact'**
  String get aideEtContact;

  /// No description provided for @ailleurs.
  ///
  /// In fr, this message translates to:
  /// **'Ailleurs'**
  String get ailleurs;

  /// No description provided for @aime.
  ///
  /// In fr, this message translates to:
  /// **'Aimé'**
  String get aime;

  /// No description provided for @aimerLeCommentaireDePseudo.
  ///
  /// In fr, this message translates to:
  /// **'Aimer le commentaire de {pseudo}'**
  String aimerLeCommentaireDePseudo(Object pseudo);

  /// No description provided for @ajoutAuCalendrierBientotDisponible.
  ///
  /// In fr, this message translates to:
  /// **'Ajout au calendrier bientôt disponible.'**
  String get ajoutAuCalendrierBientotDisponible;

  /// No description provided for @ajoute.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté'**
  String get ajoute;

  /// No description provided for @ajouteAVosEnregistrements.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à vos enregistrements.'**
  String get ajouteAVosEnregistrements;

  /// No description provided for @ajouteAVosEnvies.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à vos envies.'**
  String get ajouteAVosEnvies;

  /// No description provided for @ajouteMaisImpossibleDeLe.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté, mais impossible de le partager avec {valeur}.'**
  String ajouteMaisImpossibleDeLe(Object valeur);

  /// No description provided for @ajouter.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get ajouter;

  /// No description provided for @ajouterAMonProfil.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à mon profil'**
  String get ajouterAMonProfil;

  /// No description provided for @ajouterAuCalendrier.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter au calendrier'**
  String get ajouterAuCalendrier;

  /// No description provided for @ajouterCeRepas.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ce repas'**
  String get ajouterCeRepas;

  /// No description provided for @ajouterDesAbonnements.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des abonnements'**
  String get ajouterDesAbonnements;

  /// No description provided for @ajouterDesPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des photos'**
  String get ajouterDesPhotos;

  /// No description provided for @ajouterDesRestaurants.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des restaurants'**
  String get ajouterDesRestaurants;

  /// No description provided for @ajouterMaPremiereAdresse.
  ///
  /// In fr, this message translates to:
  /// **'+ Ajouter ma première adresse'**
  String get ajouterMaPremiereAdresse;

  /// No description provided for @ajouterMesRepasDAvant.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter mes repas d’avant'**
  String get ajouterMesRepasDAvant;

  /// No description provided for @ajouterMonMomentIci.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter mon moment ici'**
  String get ajouterMonMomentIci;

  /// No description provided for @ajouterN.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter · {n}'**
  String ajouterN(Object n);

  /// No description provided for @ajouterPlusieursDeManiereIntelligente.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter plusieurs de manière intelligente'**
  String get ajouterPlusieursDeManiereIntelligente;

  /// No description provided for @ajouterUnCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un commentaire…'**
  String get ajouterUnCommentaire;

  /// No description provided for @ajouterUneCaptureDEcran.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une capture d’écran'**
  String get ajouterUneCaptureDEcran;

  /// No description provided for @ajouterUneHeure.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une heure'**
  String get ajouterUneHeure;

  /// No description provided for @ajouterUnMot.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un mot'**
  String get ajouterUnMot;

  /// No description provided for @ajouterUnMotQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un mot ?'**
  String get ajouterUnMotQuestion;

  /// No description provided for @ajouterUnSouvenir.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un souvenir'**
  String get ajouterUnSouvenir;

  /// No description provided for @ajoutesSouvenirsAjoutes.
  ///
  /// In fr, this message translates to:
  /// **'{ajoutes} souvenirs ajoutés.'**
  String ajoutesSouvenirsAjoutes(Object ajoutes);

  /// No description provided for @ajoutezLe.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez-le'**
  String get ajoutezLe;

  /// No description provided for @ajoutezLesDepuisVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez-les depuis vos photos : la couverture se remplit.'**
  String get ajoutezLesDepuisVosPhotos;

  /// No description provided for @aLaCarteHorsMenu.
  ///
  /// In fr, this message translates to:
  /// **'à la carte, hors menu'**
  String get aLaCarteHorsMenu;

  /// No description provided for @aLInstant.
  ///
  /// In fr, this message translates to:
  /// **'à l’instant'**
  String get aLInstant;

  /// No description provided for @allerAilleurs.
  ///
  /// In fr, this message translates to:
  /// **'Aller ailleurs'**
  String get allerAilleurs;

  /// No description provided for @ambiance.
  ///
  /// In fr, this message translates to:
  /// **'Ambiance'**
  String get ambiance;

  /// No description provided for @amis.
  ///
  /// In fr, this message translates to:
  /// **'Amis'**
  String get amis;

  /// No description provided for @amisEnregistrementMoiEtVotre.
  ///
  /// In fr, this message translates to:
  /// **'Amis, Enregistrement, Moi, et votre Constellation.'**
  String get amisEnregistrementMoiEtVotre;

  /// No description provided for @anime.
  ///
  /// In fr, this message translates to:
  /// **'Animé'**
  String get anime;

  /// No description provided for @annulee.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get annulee;

  /// No description provided for @annulerCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get annulerCancel;

  /// No description provided for @annulerLaSortie.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la sortie ?'**
  String get annulerLaSortie;

  /// No description provided for @annulerLaSortieSeul.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la sortie'**
  String get annulerLaSortieSeul;

  /// No description provided for @annulerUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get annulerUndo;

  /// No description provided for @apero.
  ///
  /// In fr, this message translates to:
  /// **'apéro'**
  String get apero;

  /// No description provided for @aperos.
  ///
  /// In fr, this message translates to:
  /// **'apéros'**
  String get aperos;

  /// No description provided for @aPied.
  ///
  /// In fr, this message translates to:
  /// **'À pied'**
  String get aPied;

  /// No description provided for @appareilPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Appareil photo'**
  String get appareilPhoto;

  /// No description provided for @apparence.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get apparence;

  /// No description provided for @aPublieUnMomentChez.
  ///
  /// In fr, this message translates to:
  /// **' a publié un moment chez vous.'**
  String get aPublieUnMomentChez;

  /// No description provided for @aQuitte.
  ///
  /// In fr, this message translates to:
  /// **'A quitté'**
  String get aQuitte;

  /// No description provided for @ardoise.
  ///
  /// In fr, this message translates to:
  /// **'Ardoise'**
  String get ardoise;

  /// No description provided for @aReponduAVotreCommentaire.
  ///
  /// In fr, this message translates to:
  /// **' a répondu à votre commentaire'**
  String get aReponduAVotreCommentaire;

  /// No description provided for @aReponduOu.
  ///
  /// In fr, this message translates to:
  /// **' a répondu{ou} : '**
  String aReponduOu(Object ou);

  /// No description provided for @astuce.
  ///
  /// In fr, this message translates to:
  /// **'Astuce'**
  String get astuce;

  /// No description provided for @aTable.
  ///
  /// In fr, this message translates to:
  /// **'À table'**
  String get aTable;

  /// No description provided for @aTableEnsembleDepuisValeur.
  ///
  /// In fr, this message translates to:
  /// **'À table ensemble depuis {valeur} {year}'**
  String aTableEnsembleDepuisValeur(Object valeur, Object year);

  /// No description provided for @aTableMaintenant.
  ///
  /// In fr, this message translates to:
  /// **'À table maintenant'**
  String get aTableMaintenant;

  /// No description provided for @aTableMaintenantNombre.
  ///
  /// In fr, this message translates to:
  /// **'À table maintenant · {nombre}'**
  String aTableMaintenantNombre(Object nombre);

  /// No description provided for @aTablePourDejeunerPartagez.
  ///
  /// In fr, this message translates to:
  /// **'À table pour déjeuner ? Partagez-le avec +'**
  String get aTablePourDejeunerPartagez;

  /// No description provided for @aTablePourDinerPartagez.
  ///
  /// In fr, this message translates to:
  /// **'À table pour dîner ? Partagez-le avec +'**
  String get aTablePourDinerPartagez;

  /// No description provided for @aTester.
  ///
  /// In fr, this message translates to:
  /// **'À tester'**
  String get aTester;

  /// No description provided for @aucunCommentairePourLInstant.
  ///
  /// In fr, this message translates to:
  /// **'Aucun commentaire pour l\'instant.'**
  String get aucunCommentairePourLInstant;

  /// No description provided for @aucunCompteBloque.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte bloqué'**
  String get aucunCompteBloque;

  /// No description provided for @aucunCompteTablNEst.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte Tabl n\'est associé à ce compte. Créez d\'abord un compte.'**
  String get aucunCompteTablNEst;

  /// No description provided for @aucunDeVosAbonnementsN.
  ///
  /// In fr, this message translates to:
  /// **'Aucun de vos abonnements n\'y est encore allé.'**
  String get aucunDeVosAbonnementsN;

  /// No description provided for @aucuneAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Aucune adresse'**
  String get aucuneAdresse;

  /// No description provided for @aucuneAdresseDeVosProches.
  ///
  /// In fr, this message translates to:
  /// **'Aucune adresse de vos proches ne correspond à ces filtres.'**
  String get aucuneAdresseDeVosProches;

  /// No description provided for @aucuneAdresseDeVosProchesIci.
  ///
  /// In fr, this message translates to:
  /// **'Aucune adresse de vos proches ici'**
  String get aucuneAdresseDeVosProchesIci;

  /// No description provided for @aucuneConnexionInternet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune connexion internet'**
  String get aucuneConnexionInternet;

  /// No description provided for @aucuneDateNeConvientA.
  ///
  /// In fr, this message translates to:
  /// **'Aucune date ne convient à tout le monde.'**
  String get aucuneDateNeConvientA;

  /// No description provided for @aucuneEnvieIci.
  ///
  /// In fr, this message translates to:
  /// **'Aucune envie ici'**
  String get aucuneEnvieIci;

  /// No description provided for @aucuneEnviePourLInstant.
  ///
  /// In fr, this message translates to:
  /// **'Aucune envie pour l\'instant. Gardez une adresse pour la retrouver ici.'**
  String get aucuneEnviePourLInstant;

  /// No description provided for @aucuneListeACeNom.
  ///
  /// In fr, this message translates to:
  /// **'Rien à ce nom dans ces listes.'**
  String get aucuneListeACeNom;

  /// No description provided for @aucuneListePourLInstant.
  ///
  /// In fr, this message translates to:
  /// **'Aucune liste pour l’instant.'**
  String get aucuneListePourLInstant;

  /// No description provided for @aucunePersonneTrouvee.
  ///
  /// In fr, this message translates to:
  /// **'Aucune personne trouvée.'**
  String get aucunePersonneTrouvee;

  /// No description provided for @aucunePhotoPublieeEncore.
  ///
  /// In fr, this message translates to:
  /// **'Vos photos publiées apparaîtront ici. Ou prenez-en une dans le téléphone.'**
  String get aucunePhotoPublieeEncore;

  /// No description provided for @aucunLienDansCePartage.
  ///
  /// In fr, this message translates to:
  /// **'Aucun lien dans ce partage.'**
  String get aucunLienDansCePartage;

  /// No description provided for @aucunMoment.
  ///
  /// In fr, this message translates to:
  /// **'Aucun moment'**
  String get aucunMoment;

  /// No description provided for @aucunMomentAAfficher.
  ///
  /// In fr, this message translates to:
  /// **'Aucun moment à afficher.'**
  String get aucunMomentAAfficher;

  /// No description provided for @aucunProcheNeSAppelle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun proche ne s’appelle « {requete} ».'**
  String aucunProcheNeSAppelle(Object requete);

  /// No description provided for @aucunRepasRetrouve.
  ///
  /// In fr, this message translates to:
  /// **'Aucun repas retrouvé'**
  String get aucunRepasRetrouve;

  /// No description provided for @aucunRestaurantACeNom.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant à ce nom. Essayez autrement.'**
  String get aucunRestaurantACeNom;

  /// No description provided for @aucunRestaurantDansCetteListe.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant dans cette liste.'**
  String get aucunRestaurantDansCetteListe;

  /// No description provided for @aucunRestaurantDeVotreCercle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant de votre cercle ne s’appelle « {texte} ».'**
  String aucunRestaurantDeVotreCercle(Object texte);

  /// No description provided for @aucunRestaurantNeCorrespond.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant ne correspond.'**
  String get aucunRestaurantNeCorrespond;

  /// No description provided for @aucunRestaurantPourLInstant.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant pour l’instant.'**
  String get aucunRestaurantPourLInstant;

  /// No description provided for @aucunRestaurantTrouve.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant trouvé.'**
  String get aucunRestaurantTrouve;

  /// No description provided for @aucunRestaurantTrouvePresDe.
  ///
  /// In fr, this message translates to:
  /// **'Aucun restaurant trouvé près de ces photos.'**
  String get aucunRestaurantTrouvePresDe;

  /// No description provided for @aujourdHui.
  ///
  /// In fr, this message translates to:
  /// **'aujourd’hui'**
  String get aujourdHui;

  /// No description provided for @aujourdHuiMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get aujourdHuiMajuscule;

  /// No description provided for @aujourdHuiVariante.
  ///
  /// In fr, this message translates to:
  /// **'aujourd\'hui'**
  String get aujourdHuiVariante;

  /// No description provided for @auMenu.
  ///
  /// In fr, this message translates to:
  /// **'Au menu'**
  String get auMenu;

  /// No description provided for @auMoinsDeuxPersonnesQue.
  ///
  /// In fr, this message translates to:
  /// **'Au moins deux personnes que vous suivez l’ont adoré. Vous n’y êtes jamais allé.'**
  String get auMoinsDeuxPersonnesQue;

  /// No description provided for @auMoinsLongueurMinMot.
  ///
  /// In fr, this message translates to:
  /// **'Au moins {longueurMinMotDePasse} caractères.'**
  String auMoinsLongueurMinMot(Object longueurMinMotDePasse);

  /// No description provided for @auPlusLongueurMaxPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Au plus {longueurMaxPseudo} caractères.'**
  String auPlusLongueurMaxPseudo(Object longueurMaxPseudo);

  /// No description provided for @auRestaurantTouchezUnePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Au restaurant, touchez + : une photo, un ressenti, et vos abonnés le voient.'**
  String get auRestaurantTouchezUnePhoto;

  /// No description provided for @auteurPseudoCetteSemaine.
  ///
  /// In fr, this message translates to:
  /// **'{auteurPseudo} · cette semaine'**
  String auteurPseudoCetteSemaine(Object auteurPseudo);

  /// No description provided for @auteurPseudoYRetourne.
  ///
  /// In fr, this message translates to:
  /// **'{auteurPseudo} y retourne'**
  String auteurPseudoYRetourne(Object auteurPseudo);

  /// No description provided for @automatique.
  ///
  /// In fr, this message translates to:
  /// **'Automatique'**
  String get automatique;

  /// No description provided for @automatiqueMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'automatique'**
  String get automatiqueMinuscule;

  /// No description provided for @autorisezLaDansLesReglages.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez-la dans les réglages de votre téléphone, ou choisissez dans vos photos.'**
  String get autorisezLaDansLesReglages;

  /// No description provided for @autourDeMoi.
  ///
  /// In fr, this message translates to:
  /// **'Autour de moi'**
  String get autourDeMoi;

  /// No description provided for @auTravail.
  ///
  /// In fr, this message translates to:
  /// **'Au travail'**
  String get auTravail;

  /// No description provided for @autreChose.
  ///
  /// In fr, this message translates to:
  /// **'Autre chose'**
  String get autreChose;

  /// No description provided for @autresRestaurants.
  ///
  /// In fr, this message translates to:
  /// **'Autres restaurants'**
  String get autresRestaurants;

  /// No description provided for @aValeurLibelle.
  ///
  /// In fr, this message translates to:
  /// **'à {valeur} {libelle}'**
  String aValeurLibelle(Object valeur, Object libelle);

  /// No description provided for @avecDesEnfants.
  ///
  /// In fr, this message translates to:
  /// **'Avec des enfants'**
  String get avecDesEnfants;

  /// No description provided for @avecLeRepasDApres.
  ///
  /// In fr, this message translates to:
  /// **'Avec le repas d\'après'**
  String get avecLeRepasDApres;

  /// No description provided for @avecLeRepasDAvant.
  ///
  /// In fr, this message translates to:
  /// **'Avec le repas d\'avant'**
  String get avecLeRepasDAvant;

  /// No description provided for @avecMonChien.
  ///
  /// In fr, this message translates to:
  /// **'Avec mon chien'**
  String get avecMonChien;

  /// No description provided for @avecQui.
  ///
  /// In fr, this message translates to:
  /// **'Avec qui'**
  String get avecQui;

  /// No description provided for @avecValeur.
  ///
  /// In fr, this message translates to:
  /// **'avec {valeur}'**
  String avecValeur(Object valeur);

  /// No description provided for @avecVous.
  ///
  /// In fr, this message translates to:
  /// **'Avec vous'**
  String get avecVous;

  /// No description provided for @avecVousDansMomentsCommuns.
  ///
  /// In fr, this message translates to:
  /// **'Avec vous dans {momentsCommuns} moments'**
  String avecVousDansMomentsCommuns(Object momentsCommuns);

  /// No description provided for @avecVousDansUnMoment.
  ///
  /// In fr, this message translates to:
  /// **'Avec vous dans un moment'**
  String get avecVousDansUnMoment;

  /// No description provided for @avisRetire.
  ///
  /// In fr, this message translates to:
  /// **'Avis retiré'**
  String get avisRetire;

  /// No description provided for @aVousDeVoter.
  ///
  /// In fr, this message translates to:
  /// **'À vous de voter'**
  String get aVousDeVoter;

  /// No description provided for @belleCarteDesVins.
  ///
  /// In fr, this message translates to:
  /// **'Belle carte des vins'**
  String get belleCarteDesVins;

  /// No description provided for @bien.
  ///
  /// In fr, this message translates to:
  /// **'Bien'**
  String get bien;

  /// No description provided for @bientotIciDes.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt ici, des'**
  String get bientotIciDes;

  /// No description provided for @bientotSurLaCarteDes.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt sur la carte, des'**
  String get bientotSurLaCarteDes;

  /// No description provided for @bienvenue.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue'**
  String get bienvenue;

  /// No description provided for @bienvenueSurTabl.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur Tabl'**
  String get bienvenueSurTabl;

  /// No description provided for @bieres.
  ///
  /// In fr, this message translates to:
  /// **'Bières'**
  String get bieres;

  /// No description provided for @bieresArtisanales.
  ///
  /// In fr, this message translates to:
  /// **'Bières artisanales'**
  String get bieresArtisanales;

  /// No description provided for @bleuNuit.
  ///
  /// In fr, this message translates to:
  /// **'Bleu nuit'**
  String get bleuNuit;

  /// No description provided for @bloquer.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer'**
  String get bloquer;

  /// No description provided for @bloquerAuteurPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer {auteurPseudo}'**
  String bloquerAuteurPseudo(Object auteurPseudo);

  /// No description provided for @bloquerPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer {pseudo} ?'**
  String bloquerPseudo(Object pseudo);

  /// No description provided for @bof.
  ///
  /// In fr, this message translates to:
  /// **'Bof'**
  String get bof;

  /// No description provided for @bonAppetit.
  ///
  /// In fr, this message translates to:
  /// **'Bon appétit'**
  String get bonAppetit;

  /// No description provided for @bonnesAdresses.
  ///
  /// In fr, this message translates to:
  /// **'bonnes adresses'**
  String get bonnesAdresses;

  /// No description provided for @bonRetour.
  ///
  /// In fr, this message translates to:
  /// **'Bon retour'**
  String get bonRetour;

  /// No description provided for @bordeaux.
  ///
  /// In fr, this message translates to:
  /// **'Bordeaux'**
  String get bordeaux;

  /// No description provided for @boucle.
  ///
  /// In fr, this message translates to:
  /// **'Boucle'**
  String get boucle;

  /// No description provided for @boucleAuditive.
  ///
  /// In fr, this message translates to:
  /// **'Boucle auditive'**
  String get boucleAuditive;

  /// No description provided for @brouillonGardeRetrouvezLeAvec.
  ///
  /// In fr, this message translates to:
  /// **'Brouillon gardé · retrouvez-le avec « + »'**
  String get brouillonGardeRetrouvezLeAvec;

  /// No description provided for @brouillons.
  ///
  /// In fr, this message translates to:
  /// **'Brouillons'**
  String get brouillons;

  /// No description provided for @brunch.
  ///
  /// In fr, this message translates to:
  /// **'brunch'**
  String get brunch;

  /// No description provided for @brunchs.
  ///
  /// In fr, this message translates to:
  /// **'brunchs'**
  String get brunchs;

  /// No description provided for @caDepend.
  ///
  /// In fr, this message translates to:
  /// **'Ça dépend'**
  String get caDepend;

  /// No description provided for @cafe.
  ///
  /// In fr, this message translates to:
  /// **'café'**
  String get cafe;

  /// No description provided for @cafes.
  ///
  /// In fr, this message translates to:
  /// **'cafés'**
  String get cafes;

  /// No description provided for @calme.
  ///
  /// In fr, this message translates to:
  /// **'Calme'**
  String get calme;

  /// No description provided for @capturesDEcran.
  ///
  /// In fr, this message translates to:
  /// **'Captures d’écran'**
  String get capturesDEcran;

  /// No description provided for @carte.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get carte;

  /// No description provided for @carteTableNouvelle.
  ///
  /// In fr, this message translates to:
  /// **'NEW'**
  String get carteTableNouvelle;

  /// No description provided for @carteTableVue.
  ///
  /// In fr, this message translates to:
  /// **'vu'**
  String get carteTableVue;

  /// No description provided for @casher.
  ///
  /// In fr, this message translates to:
  /// **'Casher'**
  String get casher;

  /// No description provided for @categorieAfricanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Africain'**
  String get categorieAfricanRestaurant;

  /// No description provided for @categorieAmericanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Américain'**
  String get categorieAmericanRestaurant;

  /// No description provided for @categorieArepaRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Arepas'**
  String get categorieArepaRestaurant;

  /// No description provided for @categorieAsianRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Asiatique'**
  String get categorieAsianRestaurant;

  /// No description provided for @categorieBagelShop.
  ///
  /// In fr, this message translates to:
  /// **'Bagels'**
  String get categorieBagelShop;

  /// No description provided for @categorieBakery.
  ///
  /// In fr, this message translates to:
  /// **'Boulangerie'**
  String get categorieBakery;

  /// No description provided for @categorieBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar'**
  String get categorieBar;

  /// No description provided for @categorieBarGrill.
  ///
  /// In fr, this message translates to:
  /// **'Bar-grill'**
  String get categorieBarGrill;

  /// No description provided for @categorieBbqJoint.
  ///
  /// In fr, this message translates to:
  /// **'Barbecue'**
  String get categorieBbqJoint;

  /// No description provided for @categorieBeachBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar de plage'**
  String get categorieBeachBar;

  /// No description provided for @categorieBeerBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à bières'**
  String get categorieBeerBar;

  /// No description provided for @categorieBeerGarden.
  ///
  /// In fr, this message translates to:
  /// **'Biergarten'**
  String get categorieBeerGarden;

  /// No description provided for @categorieBelgianRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Belge'**
  String get categorieBelgianRestaurant;

  /// No description provided for @categorieBistro.
  ///
  /// In fr, this message translates to:
  /// **'Bistrot'**
  String get categorieBistro;

  /// No description provided for @categorieBrasserie.
  ///
  /// In fr, this message translates to:
  /// **'Brasserie'**
  String get categorieBrasserie;

  /// No description provided for @categorieBreakfastSpot.
  ///
  /// In fr, this message translates to:
  /// **'Petit-déjeuner'**
  String get categorieBreakfastSpot;

  /// No description provided for @categorieBrewery.
  ///
  /// In fr, this message translates to:
  /// **'Brasserie artisanale'**
  String get categorieBrewery;

  /// No description provided for @categorieBrunchSpot.
  ///
  /// In fr, this message translates to:
  /// **'Brunch'**
  String get categorieBrunchSpot;

  /// No description provided for @categorieBubbleTeaShop.
  ///
  /// In fr, this message translates to:
  /// **'Bubble tea'**
  String get categorieBubbleTeaShop;

  /// No description provided for @categorieBuffet.
  ///
  /// In fr, this message translates to:
  /// **'Buffet'**
  String get categorieBuffet;

  /// No description provided for @categorieBurgerJoint.
  ///
  /// In fr, this message translates to:
  /// **'Burger'**
  String get categorieBurgerJoint;

  /// No description provided for @categorieBurritoRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Burritos'**
  String get categorieBurritoRestaurant;

  /// No description provided for @categorieCafe.
  ///
  /// In fr, this message translates to:
  /// **'Café'**
  String get categorieCafe;

  /// No description provided for @categorieCafeteria.
  ///
  /// In fr, this message translates to:
  /// **'Cafétéria'**
  String get categorieCafeteria;

  /// No description provided for @categorieCajunAndCreoleRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Cajun et créole'**
  String get categorieCajunAndCreoleRestaurant;

  /// No description provided for @categorieCakeShop.
  ///
  /// In fr, this message translates to:
  /// **'Pâtisserie'**
  String get categorieCakeShop;

  /// No description provided for @categorieCandyStore.
  ///
  /// In fr, this message translates to:
  /// **'Confiserie'**
  String get categorieCandyStore;

  /// No description provided for @categorieCheesesteakSpot.
  ///
  /// In fr, this message translates to:
  /// **'Cheesesteak'**
  String get categorieCheesesteakSpot;

  /// No description provided for @categorieChickenJoint.
  ///
  /// In fr, this message translates to:
  /// **'Poulet'**
  String get categorieChickenJoint;

  /// No description provided for @categorieChineseRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Chinois'**
  String get categorieChineseRestaurant;

  /// No description provided for @categorieChocolateCafe.
  ///
  /// In fr, this message translates to:
  /// **'Chocolatier-café'**
  String get categorieChocolateCafe;

  /// No description provided for @categorieChocolateStore.
  ///
  /// In fr, this message translates to:
  /// **'Chocolatier'**
  String get categorieChocolateStore;

  /// No description provided for @categorieChurrascaria.
  ///
  /// In fr, this message translates to:
  /// **'Churrascaria'**
  String get categorieChurrascaria;

  /// No description provided for @categorieCocktailBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à cocktails'**
  String get categorieCocktailBar;

  /// No description provided for @categorieCoffeeRoaster.
  ///
  /// In fr, this message translates to:
  /// **'Torréfacteur'**
  String get categorieCoffeeRoaster;

  /// No description provided for @categorieCoffeeShop.
  ///
  /// In fr, this message translates to:
  /// **'Coffee shop'**
  String get categorieCoffeeShop;

  /// No description provided for @categorieComfortFoodRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Cuisine réconfortante'**
  String get categorieComfortFoodRestaurant;

  /// No description provided for @categorieCreperie.
  ///
  /// In fr, this message translates to:
  /// **'Crêperie'**
  String get categorieCreperie;

  /// No description provided for @categorieCupcakeShop.
  ///
  /// In fr, this message translates to:
  /// **'Cupcakes'**
  String get categorieCupcakeShop;

  /// No description provided for @categorieDeli.
  ///
  /// In fr, this message translates to:
  /// **'Traiteur'**
  String get categorieDeli;

  /// No description provided for @categorieDelicatessen.
  ///
  /// In fr, this message translates to:
  /// **'Traiteur'**
  String get categorieDelicatessen;

  /// No description provided for @categorieDessertShop.
  ///
  /// In fr, this message translates to:
  /// **'Desserts'**
  String get categorieDessertShop;

  /// No description provided for @categorieDimSumRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Dim sum'**
  String get categorieDimSumRestaurant;

  /// No description provided for @categorieDiner.
  ///
  /// In fr, this message translates to:
  /// **'Diner'**
  String get categorieDiner;

  /// No description provided for @categorieDistillery.
  ///
  /// In fr, this message translates to:
  /// **'Distillerie'**
  String get categorieDistillery;

  /// No description provided for @categorieDiveBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar populaire'**
  String get categorieDiveBar;

  /// No description provided for @categorieDonerRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Döner'**
  String get categorieDonerRestaurant;

  /// No description provided for @categorieDonutShop.
  ///
  /// In fr, this message translates to:
  /// **'Beignets'**
  String get categorieDonutShop;

  /// No description provided for @categorieDumplingRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Raviolis'**
  String get categorieDumplingRestaurant;

  /// No description provided for @categorieEmpanadaRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Empanadas'**
  String get categorieEmpanadaRestaurant;

  /// No description provided for @categorieFalafelRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Falafel'**
  String get categorieFalafelRestaurant;

  /// No description provided for @categorieFarmToTableRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'De la ferme à la table'**
  String get categorieFarmToTableRestaurant;

  /// No description provided for @categorieFastFoodRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Fast-food'**
  String get categorieFastFoodRestaurant;

  /// No description provided for @categorieFineDiningRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Gastronomique'**
  String get categorieFineDiningRestaurant;

  /// No description provided for @categorieFishAndChipsShop.
  ///
  /// In fr, this message translates to:
  /// **'Fish and chips'**
  String get categorieFishAndChipsShop;

  /// No description provided for @categorieFondueRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Fondue'**
  String get categorieFondueRestaurant;

  /// No description provided for @categorieFoodCourt.
  ///
  /// In fr, this message translates to:
  /// **'Food court'**
  String get categorieFoodCourt;

  /// No description provided for @categorieFoodStand.
  ///
  /// In fr, this message translates to:
  /// **'Stand de street food'**
  String get categorieFoodStand;

  /// No description provided for @categorieFoodTruck.
  ///
  /// In fr, this message translates to:
  /// **'Food truck'**
  String get categorieFoodTruck;

  /// No description provided for @categorieFrenchRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get categorieFrenchRestaurant;

  /// No description provided for @categorieFriedChickenJoint.
  ///
  /// In fr, this message translates to:
  /// **'Poulet frit'**
  String get categorieFriedChickenJoint;

  /// No description provided for @categorieFriterie.
  ///
  /// In fr, this message translates to:
  /// **'Friterie'**
  String get categorieFriterie;

  /// No description provided for @categorieFrozenYogurtShop.
  ///
  /// In fr, this message translates to:
  /// **'Yaourt glacé'**
  String get categorieFrozenYogurtShop;

  /// No description provided for @categorieGastropub.
  ///
  /// In fr, this message translates to:
  /// **'Gastropub'**
  String get categorieGastropub;

  /// No description provided for @categorieGayBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar gay'**
  String get categorieGayBar;

  /// No description provided for @categorieGelatoShop.
  ///
  /// In fr, this message translates to:
  /// **'Glacier'**
  String get categorieGelatoShop;

  /// No description provided for @categorieGlutenFreeRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Sans gluten'**
  String get categorieGlutenFreeRestaurant;

  /// No description provided for @categorieGreekRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Grec'**
  String get categorieGreekRestaurant;

  /// No description provided for @categorieHalalRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Halal'**
  String get categorieHalalRestaurant;

  /// No description provided for @categorieHealthFoodRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Cuisine saine'**
  String get categorieHealthFoodRestaurant;

  /// No description provided for @categorieHookahBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à chicha'**
  String get categorieHookahBar;

  /// No description provided for @categorieHotDogJoint.
  ///
  /// In fr, this message translates to:
  /// **'Hot-dogs'**
  String get categorieHotDogJoint;

  /// No description provided for @categorieHotel.
  ///
  /// In fr, this message translates to:
  /// **'Hôtel'**
  String get categorieHotel;

  /// No description provided for @categorieHotPotRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Fondue chinoise'**
  String get categorieHotPotRestaurant;

  /// No description provided for @categorieIceCreamParlor.
  ///
  /// In fr, this message translates to:
  /// **'Glacier'**
  String get categorieIceCreamParlor;

  /// No description provided for @categorieIceCreamShop.
  ///
  /// In fr, this message translates to:
  /// **'Glacier'**
  String get categorieIceCreamShop;

  /// No description provided for @categorieIndianRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Indien'**
  String get categorieIndianRestaurant;

  /// No description provided for @categorieIrishPub.
  ///
  /// In fr, this message translates to:
  /// **'Pub irlandais'**
  String get categorieIrishPub;

  /// No description provided for @categorieItalianRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Italien'**
  String get categorieItalianRestaurant;

  /// No description provided for @categorieIzakaya.
  ///
  /// In fr, this message translates to:
  /// **'Izakaya'**
  String get categorieIzakaya;

  /// No description provided for @categorieJapaneseRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Japonais'**
  String get categorieJapaneseRestaurant;

  /// No description provided for @categorieJazzAndBluesVenue.
  ///
  /// In fr, this message translates to:
  /// **'Club de jazz'**
  String get categorieJazzAndBluesVenue;

  /// No description provided for @categorieJuiceBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à jus'**
  String get categorieJuiceBar;

  /// No description provided for @categorieKaraokeBar.
  ///
  /// In fr, this message translates to:
  /// **'Karaoké'**
  String get categorieKaraokeBar;

  /// No description provided for @categorieKebabRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Kebab'**
  String get categorieKebabRestaurant;

  /// No description provided for @categorieKoreanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Coréen'**
  String get categorieKoreanRestaurant;

  /// No description provided for @categorieLebaneseRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Libanais'**
  String get categorieLebaneseRestaurant;

  /// No description provided for @categorieLounge.
  ///
  /// In fr, this message translates to:
  /// **'Lounge'**
  String get categorieLounge;

  /// No description provided for @categorieMediterraneanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Méditerranéen'**
  String get categorieMediterraneanRestaurant;

  /// No description provided for @categorieMexicanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Mexicain'**
  String get categorieMexicanRestaurant;

  /// No description provided for @categorieMiddleEasternRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Oriental'**
  String get categorieMiddleEasternRestaurant;

  /// No description provided for @categorieModernEuropeanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Européen moderne'**
  String get categorieModernEuropeanRestaurant;

  /// No description provided for @categorieMolecularGastronomyRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Gastronomie moléculaire'**
  String get categorieMolecularGastronomyRestaurant;

  /// No description provided for @categorieMoroccanRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Marocain'**
  String get categorieMoroccanRestaurant;

  /// No description provided for @categorieNightClub.
  ///
  /// In fr, this message translates to:
  /// **'Boîte de nuit'**
  String get categorieNightClub;

  /// No description provided for @categorieNoodleRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Nouilles'**
  String get categorieNoodleRestaurant;

  /// No description provided for @categorieOysterBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à huîtres'**
  String get categorieOysterBar;

  /// No description provided for @categoriePancakeHouse.
  ///
  /// In fr, this message translates to:
  /// **'Crêpes et pancakes'**
  String get categoriePancakeHouse;

  /// No description provided for @categoriePastryShop.
  ///
  /// In fr, this message translates to:
  /// **'Pâtisserie'**
  String get categoriePastryShop;

  /// No description provided for @categoriePianoBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar-piano'**
  String get categoriePianoBar;

  /// No description provided for @categoriePieShop.
  ///
  /// In fr, this message translates to:
  /// **'Tartes'**
  String get categoriePieShop;

  /// No description provided for @categoriePizzaPlace.
  ///
  /// In fr, this message translates to:
  /// **'Pizzeria'**
  String get categoriePizzaPlace;

  /// No description provided for @categoriePizzeria.
  ///
  /// In fr, this message translates to:
  /// **'Pizzeria'**
  String get categoriePizzeria;

  /// No description provided for @categoriePokeRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Poké'**
  String get categoriePokeRestaurant;

  /// No description provided for @categoriePortugueseRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Portugais'**
  String get categoriePortugueseRestaurant;

  /// No description provided for @categoriePoutinePlace.
  ///
  /// In fr, this message translates to:
  /// **'Poutine'**
  String get categoriePoutinePlace;

  /// No description provided for @categoriePretzelShop.
  ///
  /// In fr, this message translates to:
  /// **'Bretzels'**
  String get categoriePretzelShop;

  /// No description provided for @categoriePub.
  ///
  /// In fr, this message translates to:
  /// **'Pub'**
  String get categoriePub;

  /// No description provided for @categorieRamenRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Ramen'**
  String get categorieRamenRestaurant;

  /// No description provided for @categorieRawBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à fruits de mer'**
  String get categorieRawBar;

  /// No description provided for @categorieRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant'**
  String get categorieRestaurant;

  /// No description provided for @categorieRooftopBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar sur le toit'**
  String get categorieRooftopBar;

  /// No description provided for @categorieSaladRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Salades'**
  String get categorieSaladRestaurant;

  /// No description provided for @categorieSandwichPlace.
  ///
  /// In fr, this message translates to:
  /// **'Sandwicherie'**
  String get categorieSandwichPlace;

  /// No description provided for @categorieSandwichSpot.
  ///
  /// In fr, this message translates to:
  /// **'Sandwicherie'**
  String get categorieSandwichSpot;

  /// No description provided for @categorieSeafoodRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Poissons et fruits de mer'**
  String get categorieSeafoodRestaurant;

  /// No description provided for @categorieShavedIceShop.
  ///
  /// In fr, this message translates to:
  /// **'Glace pilée'**
  String get categorieShavedIceShop;

  /// No description provided for @categorieSmoothieShop.
  ///
  /// In fr, this message translates to:
  /// **'Smoothies'**
  String get categorieSmoothieShop;

  /// No description provided for @categorieSnackPlace.
  ///
  /// In fr, this message translates to:
  /// **'Snack'**
  String get categorieSnackPlace;

  /// No description provided for @categorieSobaRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Soba'**
  String get categorieSobaRestaurant;

  /// No description provided for @categorieSoulFoodRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Soul food'**
  String get categorieSoulFoodRestaurant;

  /// No description provided for @categorieSoupPlace.
  ///
  /// In fr, this message translates to:
  /// **'Soupes'**
  String get categorieSoupPlace;

  /// No description provided for @categorieSpanishRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Espagnol'**
  String get categorieSpanishRestaurant;

  /// No description provided for @categorieSpeakeasy.
  ///
  /// In fr, this message translates to:
  /// **'Speakeasy'**
  String get categorieSpeakeasy;

  /// No description provided for @categorieSportsBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar sportif'**
  String get categorieSportsBar;

  /// No description provided for @categorieSteakhouse.
  ///
  /// In fr, this message translates to:
  /// **'Steakhouse'**
  String get categorieSteakhouse;

  /// No description provided for @categorieSupperClub.
  ///
  /// In fr, this message translates to:
  /// **'Dîner-spectacle'**
  String get categorieSupperClub;

  /// No description provided for @categorieSushiRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Sushi'**
  String get categorieSushiRestaurant;

  /// No description provided for @categorieTacoRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Tacos'**
  String get categorieTacoRestaurant;

  /// No description provided for @categorieTapasRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Tapas'**
  String get categorieTapasRestaurant;

  /// No description provided for @categorieTeaRoom.
  ///
  /// In fr, this message translates to:
  /// **'Salon de thé'**
  String get categorieTeaRoom;

  /// No description provided for @categorieTeppanyakiRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Teppanyaki'**
  String get categorieTeppanyakiRestaurant;

  /// No description provided for @categorieTexMexRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Tex-Mex'**
  String get categorieTexMexRestaurant;

  /// No description provided for @categorieThaiRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Thaï'**
  String get categorieThaiRestaurant;

  /// No description provided for @categorieTikiBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar tiki'**
  String get categorieTikiBar;

  /// No description provided for @categorieTurkishRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Turc'**
  String get categorieTurkishRestaurant;

  /// No description provided for @categorieUdonRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Udon'**
  String get categorieUdonRestaurant;

  /// No description provided for @categorieVeganAndVegetarianRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Végétarien'**
  String get categorieVeganAndVegetarianRestaurant;

  /// No description provided for @categorieVietnameseRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Vietnamien'**
  String get categorieVietnameseRestaurant;

  /// No description provided for @categorieWaffleShop.
  ///
  /// In fr, this message translates to:
  /// **'Gaufres'**
  String get categorieWaffleShop;

  /// No description provided for @categorieWhiskyBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à whisky'**
  String get categorieWhiskyBar;

  /// No description provided for @categorieWineBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar à vin'**
  String get categorieWineBar;

  /// No description provided for @categorieWinery.
  ///
  /// In fr, this message translates to:
  /// **'Domaine viticole'**
  String get categorieWinery;

  /// No description provided for @categorieWingsJoint.
  ///
  /// In fr, this message translates to:
  /// **'Ailes de poulet'**
  String get categorieWingsJoint;

  /// No description provided for @categorieYakitoriRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Yakitori'**
  String get categorieYakitoriRestaurant;

  /// No description provided for @ceCodeNEstPasValide.
  ///
  /// In fr, this message translates to:
  /// **'Ce code n\'a pas la bonne forme : seulement des chiffres'**
  String get ceCodeNEstPasValide;

  /// No description provided for @ceCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'ce commentaire'**
  String get ceCommentaire;

  /// No description provided for @ceCompte.
  ///
  /// In fr, this message translates to:
  /// **'ce compte'**
  String get ceCompte;

  /// No description provided for @ceLieuSeraVisibleSur.
  ///
  /// In fr, this message translates to:
  /// **'Ce lieu sera visible sur la carte par vos abonnés.'**
  String get ceLieuSeraVisibleSur;

  /// No description provided for @cellesDeVosRepasJusqu.
  ///
  /// In fr, this message translates to:
  /// **'Celles de vos repas, jusqu\'à {nombreMaxPhotosImport} à la fois, dans le sélecteur du téléphone.'**
  String cellesDeVosRepasJusqu(Object nombreMaxPhotosImport);

  /// No description provided for @ceMoment.
  ///
  /// In fr, this message translates to:
  /// **'ce moment'**
  String get ceMoment;

  /// No description provided for @ceMomentEtaitDejaPublie.
  ///
  /// In fr, this message translates to:
  /// **'Ce moment était déjà publié : il n\'a pas pu rester en brouillon.'**
  String get ceMomentEtaitDejaPublie;

  /// No description provided for @ceMomentEtaitDejaPublieVos.
  ///
  /// In fr, this message translates to:
  /// **'Ce moment était déjà publié : vos dernières modifications n\'ont pas été appliquées.'**
  String get ceMomentEtaitDejaPublieVos;

  /// No description provided for @ceMomentNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'Ce moment n\'est plus disponible.'**
  String get ceMomentNEstPlus;

  /// No description provided for @ceNEstPasLe.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas le bon restaurant'**
  String get ceNEstPasLe;

  /// No description provided for @cePlatEstDejaNote.
  ///
  /// In fr, this message translates to:
  /// **'Ce plat est déjà noté.'**
  String get cePlatEstDejaNote;

  /// No description provided for @ceProfilEstPrive.
  ///
  /// In fr, this message translates to:
  /// **'Ce profil est privé'**
  String get ceProfilEstPrive;

  /// No description provided for @cePseudoEstDejaPris.
  ///
  /// In fr, this message translates to:
  /// **'Ce pseudo est déjà pris.'**
  String get cePseudoEstDejaPris;

  /// No description provided for @cePseudoEstDejaPrisContacte.
  ///
  /// In fr, this message translates to:
  /// **'Ce pseudo est déjà pris. Contacte le support pour en choisir un autre.'**
  String get cePseudoEstDejaPrisContacte;

  /// No description provided for @ceQuiRessort.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui ressort'**
  String get ceQuiRessort;

  /// No description provided for @noter.
  ///
  /// In fr, this message translates to:
  /// **'Noter'**
  String get noter;

  /// No description provided for @ceRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'ce restaurant'**
  String get ceRestaurant;

  /// No description provided for @certainsParticipantsNePourrontPas.
  ///
  /// In fr, this message translates to:
  /// **'Certains participants ne pourront pas être présents ce jour-là.'**
  String get certainsParticipantsNePourrontPas;

  /// No description provided for @cesDatesSontPassees.
  ///
  /// In fr, this message translates to:
  /// **'Ces dates sont passées.'**
  String get cesDatesSontPassees;

  /// No description provided for @ceSoir.
  ///
  /// In fr, this message translates to:
  /// **'Ce soir'**
  String get ceSoir;

  /// No description provided for @ceSoirCeWeekEnd.
  ///
  /// In fr, this message translates to:
  /// **'Ce soir, ce week-end…'**
  String get ceSoirCeWeekEnd;

  /// No description provided for @ceSoirVariante.
  ///
  /// In fr, this message translates to:
  /// **' ce soir'**
  String get ceSoirVariante;

  /// No description provided for @ceSouvenir.
  ///
  /// In fr, this message translates to:
  /// **'ce souvenir'**
  String get ceSouvenir;

  /// No description provided for @cesPhotosNOntNi.
  ///
  /// In fr, this message translates to:
  /// **'Ces photos n\'ont ni date ni position utilisables. Elles restent sur votre téléphone, rien n\'a été ajouté.'**
  String get cesPhotosNOntNi;

  /// No description provided for @cesPhotosNOntPas.
  ///
  /// In fr, this message translates to:
  /// **'Ces photos n\'ont pas de position.'**
  String get cesPhotosNOntPas;

  /// No description provided for @cesPhotosSontDejaDans.
  ///
  /// In fr, this message translates to:
  /// **'Ces photos sont déjà dans vos souvenirs.'**
  String get cesPhotosSontDejaDans;

  /// No description provided for @cEstCommeCaQue.
  ///
  /// In fr, this message translates to:
  /// **'C\'est comme ça que tes amis te retrouveront sur Tabl.'**
  String get cEstCommeCaQue;

  /// No description provided for @cEstDeLaQu.
  ///
  /// In fr, this message translates to:
  /// **'C’est de là qu’on trouve des personnes à suivre.'**
  String get cEstDeLaQu;

  /// No description provided for @cEstQuelRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'C’est quel restaurant ?'**
  String get cEstQuelRestaurant;

  /// No description provided for @cetteAdresseEMailN.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse e-mail n\'est pas valide.'**
  String get cetteAdresseEMailN;

  /// No description provided for @cetteDateNEstPas.
  ///
  /// In fr, this message translates to:
  /// **'Cette date n\'est pas encore passée.'**
  String get cetteDateNEstPas;

  /// No description provided for @cetteExperienceNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'Cette expérience n\'est plus disponible.'**
  String get cetteExperienceNEstPlus;

  /// No description provided for @cettePageEstEnConstruction.
  ///
  /// In fr, this message translates to:
  /// **'Cette page est en construction.\nElle arrive bientôt.'**
  String get cettePageEstEnConstruction;

  /// No description provided for @cettePropositionNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'Cette proposition n\'est plus disponible.'**
  String get cettePropositionNEstPlus;

  /// No description provided for @cetteTableNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'Cette Table n\'est plus disponible.'**
  String get cetteTableNEstPlus;

  /// No description provided for @cetteVersionNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'Cette version n’est plus prise en charge.'**
  String get cetteVersionNEstPlus;

  /// No description provided for @ceuxQuiVousSuiventApparaitront.
  ///
  /// In fr, this message translates to:
  /// **'Ceux qui vous suivent apparaîtront ici, avec de quoi les suivre en retour.'**
  String get ceuxQuiVousSuiventApparaitront;

  /// No description provided for @ceWeekEnd.
  ///
  /// In fr, this message translates to:
  /// **'Ce week-end'**
  String get ceWeekEnd;

  /// No description provided for @ceWeekEndVariante.
  ///
  /// In fr, this message translates to:
  /// **' ce week-end'**
  String get ceWeekEndVariante;

  /// No description provided for @chaiseHaute.
  ///
  /// In fr, this message translates to:
  /// **'Chaise haute'**
  String get chaiseHaute;

  /// No description provided for @changer.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get changer;

  /// No description provided for @changerLaDateDateLisible.
  ///
  /// In fr, this message translates to:
  /// **'Changer la date, {dateLisible}'**
  String changerLaDateDateLisible(Object dateLisible);

  /// No description provided for @changerLaPhotoDeProfil.
  ///
  /// In fr, this message translates to:
  /// **'Changer la photo de profil'**
  String get changerLaPhotoDeProfil;

  /// No description provided for @changerLeMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get changerLeMotDePasse;

  /// No description provided for @changerLesPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Changer les photos'**
  String get changerLesPhotos;

  /// No description provided for @changerLeTri.
  ///
  /// In fr, this message translates to:
  /// **'Changer le tri'**
  String get changerLeTri;

  /// No description provided for @chaqueRestaurantOuVousEtes.
  ///
  /// In fr, this message translates to:
  /// **'Chaque restaurant où vous êtes allé y devient une étoile.'**
  String get chaqueRestaurantOuVousEtes;

  /// No description provided for @chargement.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get chargement;

  /// No description provided for @chargementDesCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des commentaires'**
  String get chargementDesCommentaires;

  /// No description provided for @chargementDuFil.
  ///
  /// In fr, this message translates to:
  /// **'Chargement du Fil'**
  String get chargementDuFil;

  /// No description provided for @chercherLesRestaurantsDontLe.
  ///
  /// In fr, this message translates to:
  /// **'Chercher les restaurants dont le nom est « {texte} »'**
  String chercherLesRestaurantsDontLe(Object texte);

  /// No description provided for @chercherPlutotUnEndroit.
  ///
  /// In fr, this message translates to:
  /// **'Chercher plutôt un endroit'**
  String get chercherPlutotUnEndroit;

  /// No description provided for @chercherUnePersonne.
  ///
  /// In fr, this message translates to:
  /// **'Chercher une personne'**
  String get chercherUnePersonne;

  /// No description provided for @chercherUnProche.
  ///
  /// In fr, this message translates to:
  /// **'Chercher un proche'**
  String get chercherUnProche;

  /// No description provided for @chercherUnRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Chercher un restaurant'**
  String get chercherUnRestaurant;

  /// No description provided for @cherchezLeRestaurantDeLa.
  ///
  /// In fr, this message translates to:
  /// **'Cherchez le restaurant de la publication.'**
  String get cherchezLeRestaurantDeLa;

  /// No description provided for @cherchezUnPseudoCiDessus.
  ///
  /// In fr, this message translates to:
  /// **'Cherchez un pseudo ci-dessus pour retrouver vos proches.'**
  String get cherchezUnPseudoCiDessus;

  /// No description provided for @chezHote.
  ///
  /// In fr, this message translates to:
  /// **'Chez @{hote}'**
  String chezHote(Object hote);

  /// No description provided for @chezMesParents.
  ///
  /// In fr, this message translates to:
  /// **'Chez mes parents'**
  String get chezMesParents;

  /// No description provided for @chezMoi.
  ///
  /// In fr, this message translates to:
  /// **'Chez moi'**
  String get chezMoi;

  /// No description provided for @chezNAt.
  ///
  /// In fr, this message translates to:
  /// **'chez {n}'**
  String chezNAt(Object n);

  /// No description provided for @chezPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Chez {pseudo}'**
  String chezPseudo(Object pseudo);

  /// No description provided for @chezQuelquUn.
  ///
  /// In fr, this message translates to:
  /// **'Chez quelqu\'un'**
  String get chezQuelquUn;

  /// No description provided for @chezQuelquUnMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'chez quelqu\'un'**
  String get chezQuelquUnMinuscule;

  /// No description provided for @chezQuiOuOu.
  ///
  /// In fr, this message translates to:
  /// **'Chez qui, ou où ?'**
  String get chezQuiOuOu;

  /// No description provided for @chezValeurAtS.
  ///
  /// In fr, this message translates to:
  /// **'chez {valeur}'**
  String chezValeurAtS(Object valeur);

  /// No description provided for @chezVous.
  ///
  /// In fr, this message translates to:
  /// **'Chez vous'**
  String get chezVous;

  /// No description provided for @chezVousMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'chez vous'**
  String get chezVousMinuscule;

  /// No description provided for @chiens.
  ///
  /// In fr, this message translates to:
  /// **'Chiens'**
  String get chiens;

  /// No description provided for @chiensAcceptes.
  ///
  /// In fr, this message translates to:
  /// **'Chiens acceptés'**
  String get chiensAcceptes;

  /// No description provided for @choisi.
  ///
  /// In fr, this message translates to:
  /// **'Choisi'**
  String get choisi;

  /// No description provided for @choisir.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get choisir;

  /// No description provided for @choisirCeRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Choisir ce restaurant'**
  String get choisirCeRestaurant;

  /// No description provided for @choisirDAutresPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Choisir d\'autres photos'**
  String get choisirDAutresPhotos;

  /// No description provided for @choisirDesPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Choisir des photos'**
  String get choisirDesPhotos;

  /// No description provided for @choisirSurLaCarte.
  ///
  /// In fr, this message translates to:
  /// **'Choisir sur la carte'**
  String get choisirSurLaCarte;

  /// No description provided for @choisirUnEmoji.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un émoji'**
  String get choisirUnEmoji;

  /// No description provided for @choisisDAbordDeQuoi.
  ///
  /// In fr, this message translates to:
  /// **'Choisis d’abord de quoi il s’agit, puis raconte-nous.'**
  String get choisisDAbordDeQuoi;

  /// No description provided for @choisissezAuMoinsUnePersonne.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins une personne'**
  String get choisissezAuMoinsUnePersonne;

  /// No description provided for @choisissezLesPhotosDeVos.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez les photos de vos restos : Tabl les range en repas.'**
  String get choisissezLesPhotosDeVos;

  /// No description provided for @choisissezLesPhotosDUn.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez les photos d\'un repas : Tabl retrouve le restaurant, le jour et le moment. Vous n\'avez plus qu\'à vérifier.'**
  String get choisissezLesPhotosDUn;

  /// No description provided for @choisissezPlutotDansVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez plutôt dans vos photos.'**
  String get choisissezPlutotDansVosPhotos;

  /// No description provided for @choisissezUnAutreMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un mot de passe différent de l\'ancien.'**
  String get choisissezUnAutreMotDePasse;

  /// No description provided for @choisissezUnProche.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un proche'**
  String get choisissezUnProche;

  /// No description provided for @choisissezVosDates.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez vos dates'**
  String get choisissezVosDates;

  /// No description provided for @choisisTonPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Choisis ton pseudo'**
  String get choisisTonPseudo;

  /// No description provided for @choisisUnPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Choisis un pseudo.'**
  String get choisisUnPseudo;

  /// No description provided for @cinqPlatsAuMaximum.
  ///
  /// In fr, this message translates to:
  /// **'Cinq plats au maximum.'**
  String get cinqPlatsAuMaximum;

  /// No description provided for @clair.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get clair;

  /// No description provided for @classement.
  ///
  /// In fr, this message translates to:
  /// **'Classement'**
  String get classement;

  /// No description provided for @cochezAuMoinsUneCase.
  ///
  /// In fr, this message translates to:
  /// **'Cochez au moins une case'**
  String get cochezAuMoinsUneCase;

  /// No description provided for @cocktails.
  ///
  /// In fr, this message translates to:
  /// **'Cocktails'**
  String get cocktails;

  /// No description provided for @codeEnvoyeSiCompte.
  ///
  /// In fr, this message translates to:
  /// **'Si un compte existe avec {email}, un code vient d\'y être envoyé.'**
  String codeEnvoyeSiCompte(Object email);

  /// No description provided for @codeFauxOuExpire.
  ///
  /// In fr, this message translates to:
  /// **'Ce code est faux ou a expiré. Demandez-en un nouveau.'**
  String get codeFauxOuExpire;

  /// No description provided for @codeRecuParEMail.
  ///
  /// In fr, this message translates to:
  /// **'Code reçu par e-mail'**
  String get codeRecuParEMail;

  /// No description provided for @codeRenvoye.
  ///
  /// In fr, this message translates to:
  /// **'Code renvoyé'**
  String get codeRenvoye;

  /// No description provided for @commencer.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get commencer;

  /// No description provided for @commencezParVosTroisRestaurants.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par vos trois restaurants préférés.'**
  String get commencezParVosTroisRestaurants;

  /// No description provided for @commencezParVous.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par vous'**
  String get commencezParVous;

  /// No description provided for @commentaires.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires'**
  String get commentaires;

  /// No description provided for @commentCEtait.
  ///
  /// In fr, this message translates to:
  /// **'Comment c\'était ?'**
  String get commentCEtait;

  /// No description provided for @commentCEtaitVariante.
  ///
  /// In fr, this message translates to:
  /// **'Comment c’était ?'**
  String get commentCEtaitVariante;

  /// No description provided for @commenter.
  ///
  /// In fr, this message translates to:
  /// **'Commenter'**
  String get commenter;

  /// No description provided for @commentRetrouverVosSouvenirs.
  ///
  /// In fr, this message translates to:
  /// **'Comment retrouver vos souvenirs ?'**
  String get commentRetrouverVosSouvenirs;

  /// No description provided for @commeVotreTelephone.
  ///
  /// In fr, this message translates to:
  /// **'Comme votre téléphone'**
  String get commeVotreTelephone;

  /// No description provided for @communesNombreDatesConviennentA.
  ///
  /// In fr, this message translates to:
  /// **'{communesNombre} dates conviennent à tout le monde.'**
  String communesNombreDatesConviennentA(Object communesNombre);

  /// No description provided for @compris.
  ///
  /// In fr, this message translates to:
  /// **'Compris'**
  String get compris;

  /// No description provided for @compteBloque.
  ///
  /// In fr, this message translates to:
  /// **'Compte bloqué'**
  String get compteBloque;

  /// No description provided for @compteBloquePoint.
  ///
  /// In fr, this message translates to:
  /// **'Compte bloqué.'**
  String get compteBloquePoint;

  /// No description provided for @compteDebloque.
  ///
  /// In fr, this message translates to:
  /// **'Compte débloqué.'**
  String get compteDebloque;

  /// No description provided for @comptesBloques.
  ///
  /// In fr, this message translates to:
  /// **'Comptes bloqués'**
  String get comptesBloques;

  /// No description provided for @conditionsDUtilisation.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get conditionsDUtilisation;

  /// No description provided for @confirmee.
  ///
  /// In fr, this message translates to:
  /// **'Confirmée'**
  String get confirmee;

  /// No description provided for @confirmer.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmer;

  /// No description provided for @confirmerLeMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmerLeMotDePasse;

  /// No description provided for @confirmerQuandMeme.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer quand même ?'**
  String get confirmerQuandMeme;

  /// No description provided for @confirmerQuandMemeSeul.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer quand même'**
  String get confirmerQuandMemeSeul;

  /// No description provided for @confirmeTonMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Confirme ton mot de passe.'**
  String get confirmeTonMotDePasse;

  /// No description provided for @confirmezDAbordVotreAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez d\'abord votre adresse e-mail : le lien est dans votre boîte mail.'**
  String get confirmezDAbordVotreAdresse;

  /// No description provided for @connecteToiPourRetrouverLes.
  ///
  /// In fr, this message translates to:
  /// **'Connecte-toi pour retrouver les tables de tes amis.'**
  String get connecteToiPourRetrouverLes;

  /// No description provided for @connexionAvecAppleImpossibleReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Connexion avec Apple impossible. Réessayez.'**
  String get connexionAvecAppleImpossibleReessayez;

  /// No description provided for @connexionAvecGoogleImpossibleReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Connexion avec Google impossible. Réessayez.'**
  String get connexionAvecGoogleImpossibleReessayez;

  /// No description provided for @connexionImpossiblePourLeMoment.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible pour le moment. Réessayez.'**
  String get connexionImpossiblePourLeMoment;

  /// No description provided for @connexionImpossibleReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible. Réessayez.'**
  String get connexionImpossibleReessayez;

  /// No description provided for @constellation.
  ///
  /// In fr, this message translates to:
  /// **'Constellation'**
  String get constellation;

  /// No description provided for @contenuChoquantOuInapproprie.
  ///
  /// In fr, this message translates to:
  /// **'Contenu choquant ou inapproprié'**
  String get contenuChoquantOuInapproprie;

  /// No description provided for @continuer.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get continuer;

  /// No description provided for @continuerAvecApple.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec Apple'**
  String get continuerAvecApple;

  /// No description provided for @continuerAvecGoogle.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec Google'**
  String get continuerAvecGoogle;

  /// No description provided for @continuerLaRevue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer la revue'**
  String get continuerLaRevue;

  /// No description provided for @coupsDeCoeur.
  ///
  /// In fr, this message translates to:
  /// **'Coups de cœur'**
  String get coupsDeCoeur;

  /// No description provided for @creationDuCompteImpossibleReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Création du compte impossible. Réessayez.'**
  String get creationDuCompteImpossibleReessayez;

  /// No description provided for @creer.
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get creer;

  /// No description provided for @creerCeLieu.
  ///
  /// In fr, this message translates to:
  /// **'Créer ce lieu'**
  String get creerCeLieu;

  /// No description provided for @creerMonCompte.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon compte'**
  String get creerMonCompte;

  /// No description provided for @creerUnCompte.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get creerUnCompte;

  /// No description provided for @creerUnCompteAvecUn.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte avec un e-mail'**
  String get creerUnCompteAvecUn;

  /// No description provided for @creerUneTable.
  ///
  /// In fr, this message translates to:
  /// **'Créer une Table'**
  String get creerUneTable;

  /// No description provided for @creerUnLieuPersonnel.
  ///
  /// In fr, this message translates to:
  /// **'Créer un lieu personnel'**
  String get creerUnLieuPersonnel;

  /// No description provided for @creezVotrePremiereTablePour.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre première Table pour garder une trace de vos restaurants avec vos proches.'**
  String get creezVotrePremiereTablePour;

  /// No description provided for @cuisine.
  ///
  /// In fr, this message translates to:
  /// **'Cuisine'**
  String get cuisine;

  /// No description provided for @cuisineAfghan.
  ///
  /// In fr, this message translates to:
  /// **'Afghan'**
  String get cuisineAfghan;

  /// No description provided for @cuisineAlgerian.
  ///
  /// In fr, this message translates to:
  /// **'Algérien'**
  String get cuisineAlgerian;

  /// No description provided for @cuisineArgentinian.
  ///
  /// In fr, this message translates to:
  /// **'Argentin'**
  String get cuisineArgentinian;

  /// No description provided for @cuisineArmenian.
  ///
  /// In fr, this message translates to:
  /// **'Arménien'**
  String get cuisineArmenian;

  /// No description provided for @cuisineAustralian.
  ///
  /// In fr, this message translates to:
  /// **'Australien'**
  String get cuisineAustralian;

  /// No description provided for @cuisineAustrian.
  ///
  /// In fr, this message translates to:
  /// **'Autrichien'**
  String get cuisineAustrian;

  /// No description provided for @cuisineBangladeshi.
  ///
  /// In fr, this message translates to:
  /// **'Bangladais'**
  String get cuisineBangladeshi;

  /// No description provided for @cuisineBasque.
  ///
  /// In fr, this message translates to:
  /// **'Basque'**
  String get cuisineBasque;

  /// No description provided for @cuisineBolivian.
  ///
  /// In fr, this message translates to:
  /// **'Bolivien'**
  String get cuisineBolivian;

  /// No description provided for @cuisineBrazilian.
  ///
  /// In fr, this message translates to:
  /// **'Brésilien'**
  String get cuisineBrazilian;

  /// No description provided for @cuisineBritish.
  ///
  /// In fr, this message translates to:
  /// **'Britannique'**
  String get cuisineBritish;

  /// No description provided for @cuisineBurmese.
  ///
  /// In fr, this message translates to:
  /// **'Birman'**
  String get cuisineBurmese;

  /// No description provided for @cuisineCambodian.
  ///
  /// In fr, this message translates to:
  /// **'Cambodgien'**
  String get cuisineCambodian;

  /// No description provided for @cuisineCantonese.
  ///
  /// In fr, this message translates to:
  /// **'Cantonais'**
  String get cuisineCantonese;

  /// No description provided for @cuisineCaribbean.
  ///
  /// In fr, this message translates to:
  /// **'Caribéen'**
  String get cuisineCaribbean;

  /// No description provided for @cuisineChilean.
  ///
  /// In fr, this message translates to:
  /// **'Chilien'**
  String get cuisineChilean;

  /// No description provided for @cuisineColombian.
  ///
  /// In fr, this message translates to:
  /// **'Colombien'**
  String get cuisineColombian;

  /// No description provided for @cuisineCuban.
  ///
  /// In fr, this message translates to:
  /// **'Cubain'**
  String get cuisineCuban;

  /// No description provided for @cuisineCzech.
  ///
  /// In fr, this message translates to:
  /// **'Tchèque'**
  String get cuisineCzech;

  /// No description provided for @cuisineDanish.
  ///
  /// In fr, this message translates to:
  /// **'Danois'**
  String get cuisineDanish;

  /// No description provided for @cuisineDominican.
  ///
  /// In fr, this message translates to:
  /// **'Dominicain'**
  String get cuisineDominican;

  /// No description provided for @cuisineDutch.
  ///
  /// In fr, this message translates to:
  /// **'Néerlandais'**
  String get cuisineDutch;

  /// No description provided for @cuisineEcuadorian.
  ///
  /// In fr, this message translates to:
  /// **'Équatorien'**
  String get cuisineEcuadorian;

  /// No description provided for @cuisineEgyptian.
  ///
  /// In fr, this message translates to:
  /// **'Égyptien'**
  String get cuisineEgyptian;

  /// No description provided for @cuisineEnglish.
  ///
  /// In fr, this message translates to:
  /// **'Anglais'**
  String get cuisineEnglish;

  /// No description provided for @cuisineEritrean.
  ///
  /// In fr, this message translates to:
  /// **'Érythréen'**
  String get cuisineEritrean;

  /// No description provided for @cuisineEthiopian.
  ///
  /// In fr, this message translates to:
  /// **'Éthiopien'**
  String get cuisineEthiopian;

  /// No description provided for @cuisineFilipino.
  ///
  /// In fr, this message translates to:
  /// **'Philippin'**
  String get cuisineFilipino;

  /// No description provided for @cuisineFinnish.
  ///
  /// In fr, this message translates to:
  /// **'Finlandais'**
  String get cuisineFinnish;

  /// No description provided for @cuisineFusion.
  ///
  /// In fr, this message translates to:
  /// **'Fusion'**
  String get cuisineFusion;

  /// No description provided for @cuisineGeorgian.
  ///
  /// In fr, this message translates to:
  /// **'Géorgien'**
  String get cuisineGeorgian;

  /// No description provided for @cuisineGerman.
  ///
  /// In fr, this message translates to:
  /// **'Allemand'**
  String get cuisineGerman;

  /// No description provided for @cuisineHaitian.
  ///
  /// In fr, this message translates to:
  /// **'Haïtien'**
  String get cuisineHaitian;

  /// No description provided for @cuisineHawaiian.
  ///
  /// In fr, this message translates to:
  /// **'Hawaïen'**
  String get cuisineHawaiian;

  /// No description provided for @cuisineHungarian.
  ///
  /// In fr, this message translates to:
  /// **'Hongrois'**
  String get cuisineHungarian;

  /// No description provided for @cuisineIndonesian.
  ///
  /// In fr, this message translates to:
  /// **'Indonésien'**
  String get cuisineIndonesian;

  /// No description provided for @cuisineIranian.
  ///
  /// In fr, this message translates to:
  /// **'Iranien'**
  String get cuisineIranian;

  /// No description provided for @cuisineIrish.
  ///
  /// In fr, this message translates to:
  /// **'Irlandais'**
  String get cuisineIrish;

  /// No description provided for @cuisineIsraeli.
  ///
  /// In fr, this message translates to:
  /// **'Israélien'**
  String get cuisineIsraeli;

  /// No description provided for @cuisineJamaican.
  ///
  /// In fr, this message translates to:
  /// **'Jamaïcain'**
  String get cuisineJamaican;

  /// No description provided for @cuisineJewish.
  ///
  /// In fr, this message translates to:
  /// **'Juif'**
  String get cuisineJewish;

  /// No description provided for @cuisineKosher.
  ///
  /// In fr, this message translates to:
  /// **'Casher'**
  String get cuisineKosher;

  /// No description provided for @cuisineLao.
  ///
  /// In fr, this message translates to:
  /// **'Laotien'**
  String get cuisineLao;

  /// No description provided for @cuisineLatinAmerican.
  ///
  /// In fr, this message translates to:
  /// **'Latino-américain'**
  String get cuisineLatinAmerican;

  /// No description provided for @cuisineMalaysian.
  ///
  /// In fr, this message translates to:
  /// **'Malaisien'**
  String get cuisineMalaysian;

  /// No description provided for @cuisineMauritian.
  ///
  /// In fr, this message translates to:
  /// **'Mauricien'**
  String get cuisineMauritian;

  /// No description provided for @cuisineMongolian.
  ///
  /// In fr, this message translates to:
  /// **'Mongol'**
  String get cuisineMongolian;

  /// No description provided for @cuisineNepalese.
  ///
  /// In fr, this message translates to:
  /// **'Népalais'**
  String get cuisineNepalese;

  /// No description provided for @cuisineNewAmerican.
  ///
  /// In fr, this message translates to:
  /// **'Américain moderne'**
  String get cuisineNewAmerican;

  /// No description provided for @cuisineNigerian.
  ///
  /// In fr, this message translates to:
  /// **'Nigérian'**
  String get cuisineNigerian;

  /// No description provided for @cuisineNote.
  ///
  /// In fr, this message translates to:
  /// **'Cuisine'**
  String get cuisineNote;

  /// No description provided for @cuisinePakistani.
  ///
  /// In fr, this message translates to:
  /// **'Pakistanais'**
  String get cuisinePakistani;

  /// No description provided for @cuisinePersian.
  ///
  /// In fr, this message translates to:
  /// **'Persan'**
  String get cuisinePersian;

  /// No description provided for @cuisinePeruvian.
  ///
  /// In fr, this message translates to:
  /// **'Péruvien'**
  String get cuisinePeruvian;

  /// No description provided for @cuisinePolish.
  ///
  /// In fr, this message translates to:
  /// **'Polonais'**
  String get cuisinePolish;

  /// No description provided for @cuisinePreferee.
  ///
  /// In fr, this message translates to:
  /// **'Cuisine préférée'**
  String get cuisinePreferee;

  /// No description provided for @cuisinePuertoRican.
  ///
  /// In fr, this message translates to:
  /// **'Portoricain'**
  String get cuisinePuertoRican;

  /// No description provided for @cuisineRomanian.
  ///
  /// In fr, this message translates to:
  /// **'Roumain'**
  String get cuisineRomanian;

  /// No description provided for @cuisineRussian.
  ///
  /// In fr, this message translates to:
  /// **'Russe'**
  String get cuisineRussian;

  /// No description provided for @cuisineSalvadoran.
  ///
  /// In fr, this message translates to:
  /// **'Salvadorien'**
  String get cuisineSalvadoran;

  /// No description provided for @cuisineScandinavian.
  ///
  /// In fr, this message translates to:
  /// **'Scandinave'**
  String get cuisineScandinavian;

  /// No description provided for @cuisineSenegalese.
  ///
  /// In fr, this message translates to:
  /// **'Sénégalais'**
  String get cuisineSenegalese;

  /// No description provided for @cuisineSerbian.
  ///
  /// In fr, this message translates to:
  /// **'Serbe'**
  String get cuisineSerbian;

  /// No description provided for @cuisineShanghainese.
  ///
  /// In fr, this message translates to:
  /// **'Shanghaïen'**
  String get cuisineShanghainese;

  /// No description provided for @cuisineSicilian.
  ///
  /// In fr, this message translates to:
  /// **'Sicilien'**
  String get cuisineSicilian;

  /// No description provided for @cuisineSingaporean.
  ///
  /// In fr, this message translates to:
  /// **'Singapourien'**
  String get cuisineSingaporean;

  /// No description provided for @cuisineSomali.
  ///
  /// In fr, this message translates to:
  /// **'Somalien'**
  String get cuisineSomali;

  /// No description provided for @cuisineSouthAfrican.
  ///
  /// In fr, this message translates to:
  /// **'Sud-africain'**
  String get cuisineSouthAfrican;

  /// No description provided for @cuisineSriLankan.
  ///
  /// In fr, this message translates to:
  /// **'Sri-lankais'**
  String get cuisineSriLankan;

  /// No description provided for @cuisineSwiss.
  ///
  /// In fr, this message translates to:
  /// **'Suisse'**
  String get cuisineSwiss;

  /// No description provided for @cuisineSyrian.
  ///
  /// In fr, this message translates to:
  /// **'Syrien'**
  String get cuisineSyrian;

  /// No description provided for @cuisineSzechuan.
  ///
  /// In fr, this message translates to:
  /// **'Sichuanais'**
  String get cuisineSzechuan;

  /// No description provided for @cuisineTaiwanese.
  ///
  /// In fr, this message translates to:
  /// **'Taïwanais'**
  String get cuisineTaiwanese;

  /// No description provided for @cuisineTibetan.
  ///
  /// In fr, this message translates to:
  /// **'Tibétain'**
  String get cuisineTibetan;

  /// No description provided for @cuisineTunisian.
  ///
  /// In fr, this message translates to:
  /// **'Tunisien'**
  String get cuisineTunisian;

  /// No description provided for @cuisineUkrainian.
  ///
  /// In fr, this message translates to:
  /// **'Ukrainien'**
  String get cuisineUkrainian;

  /// No description provided for @cuisineUzbek.
  ///
  /// In fr, this message translates to:
  /// **'Ouzbek'**
  String get cuisineUzbek;

  /// No description provided for @cuisineVenezuelan.
  ///
  /// In fr, this message translates to:
  /// **'Vénézuélien'**
  String get cuisineVenezuelan;

  /// No description provided for @cuisineYemeni.
  ///
  /// In fr, this message translates to:
  /// **'Yéménite'**
  String get cuisineYemeni;

  /// No description provided for @dansCeBrouillonPrivee.
  ///
  /// In fr, this message translates to:
  /// **'Dans ce brouillon · privée'**
  String get dansCeBrouillonPrivee;

  /// No description provided for @dansExplorerLaConstellationFait.
  ///
  /// In fr, this message translates to:
  /// **'Dans Explorer, la Constellation fait une étoile de chaque restaurant où vous êtes allé.'**
  String get dansExplorerLaConstellationFait;

  /// No description provided for @dansLeSelecteurCherchezNourriture.
  ///
  /// In fr, this message translates to:
  /// **'Dans le sélecteur, cherchez « Nourriture » : l’iPhone y retrouve vos plats.'**
  String get dansLeSelecteurCherchezNourriture;

  /// No description provided for @dansLOrdreAlphabetique.
  ///
  /// In fr, this message translates to:
  /// **'Dans l’ordre alphabétique'**
  String get dansLOrdreAlphabetique;

  /// No description provided for @dansTouteLApp.
  ///
  /// In fr, this message translates to:
  /// **'Dans toute l\'app'**
  String get dansTouteLApp;

  /// No description provided for @dansVosEnvies.
  ///
  /// In fr, this message translates to:
  /// **'Dans vos envies'**
  String get dansVosEnvies;

  /// No description provided for @dansVotreEntourage.
  ///
  /// In fr, this message translates to:
  /// **'Dans votre entourage'**
  String get dansVotreEntourage;

  /// No description provided for @dApresLeurDateLeur.
  ///
  /// In fr, this message translates to:
  /// **'D\'après leur date, leur heure et leur position seulement. Le contenu des images n\'est pas analysé.'**
  String get dApresLeurDateLeur;

  /// No description provided for @dApresVosPhotosValeur.
  ///
  /// In fr, this message translates to:
  /// **'D\'après vos photos · {valeur}'**
  String dApresVosPhotosValeur(Object valeur);

  /// No description provided for @dateConfirmeeValeur.
  ///
  /// In fr, this message translates to:
  /// **'Date confirmée : {valeur}.'**
  String dateConfirmeeValeur(Object valeur);

  /// No description provided for @dateCourteJourSemaine.
  ///
  /// In fr, this message translates to:
  /// **'{jourSemaine} {jour} {mois}'**
  String dateCourteJourSemaine(Object jourSemaine, Object jour, Object mois);

  /// No description provided for @dateInconnue.
  ///
  /// In fr, this message translates to:
  /// **'Date inconnue'**
  String get dateInconnue;

  /// No description provided for @dateJourMois.
  ///
  /// In fr, this message translates to:
  /// **'{jour} {mois}'**
  String dateJourMois(Object jour, Object mois);

  /// No description provided for @dateJourMoisAnnee.
  ///
  /// In fr, this message translates to:
  /// **'{jour} {mois} {annee}'**
  String dateJourMoisAnnee(Object jour, Object mois, Object annee);

  /// No description provided for @dateJourSemaine.
  ///
  /// In fr, this message translates to:
  /// **'{jourSemaine} {jour}'**
  String dateJourSemaine(Object jourSemaine, Object jour);

  /// No description provided for @dateMoisAnnee.
  ///
  /// In fr, this message translates to:
  /// **'{mois} {annee}'**
  String dateMoisAnnee(Object mois, Object annee);

  /// No description provided for @deAuteurPseudo.
  ///
  /// In fr, this message translates to:
  /// **'de {auteurPseudo}'**
  String deAuteurPseudo(Object auteurPseudo);

  /// No description provided for @debloquer.
  ///
  /// In fr, this message translates to:
  /// **'Débloquer'**
  String get debloquer;

  /// No description provided for @debloquerPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Débloquer {pseudo} ?'**
  String debloquerPseudo(Object pseudo);

  /// No description provided for @declinee.
  ///
  /// In fr, this message translates to:
  /// **'Déclinée'**
  String get declinee;

  /// No description provided for @decontracte.
  ///
  /// In fr, this message translates to:
  /// **'Décontracté'**
  String get decontracte;

  /// No description provided for @decouvertPar.
  ///
  /// In fr, this message translates to:
  /// **'Découvert par '**
  String get decouvertPar;

  /// No description provided for @decouvertParQuiEnQuand.
  ///
  /// In fr, this message translates to:
  /// **'Découvert par {qui} en {quand}'**
  String decouvertParQuiEnQuand(Object qui, Object quand);

  /// No description provided for @decouvertSurTabl.
  ///
  /// In fr, this message translates to:
  /// **'Découvert sur Tabl'**
  String get decouvertSurTabl;

  /// No description provided for @decouvertSurTablEnAnnee.
  ///
  /// In fr, this message translates to:
  /// **'Découvert sur Tabl en {annee}'**
  String decouvertSurTablEnAnnee(Object annee);

  /// No description provided for @decrivezVotreExperience.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez votre expérience…'**
  String get decrivezVotreExperience;

  /// No description provided for @decu.
  ///
  /// In fr, this message translates to:
  /// **'Déçu'**
  String get decu;

  /// No description provided for @dejaConfirmeVerifierMaintenant.
  ///
  /// In fr, this message translates to:
  /// **'Déjà confirmé ? Vérifier maintenant'**
  String get dejaConfirmeVerifierMaintenant;

  /// No description provided for @dejaDansVosEnregistrements.
  ///
  /// In fr, this message translates to:
  /// **'Déjà dans vos enregistrements.'**
  String get dejaDansVosEnregistrements;

  /// No description provided for @dejaImporteesPhotosDejaImportees.
  ///
  /// In fr, this message translates to:
  /// **'{dejaImportees} photos déjà importées ont été ignorées.'**
  String dejaImporteesPhotosDejaImportees(Object dejaImportees);

  /// No description provided for @dejaMembre.
  ///
  /// In fr, this message translates to:
  /// **'DÉJÀ MEMBRE ?'**
  String get dejaMembre;

  /// No description provided for @dejaUnCompte.
  ///
  /// In fr, this message translates to:
  /// **'Déjà un compte ?'**
  String get dejaUnCompte;

  /// No description provided for @dejeuner.
  ///
  /// In fr, this message translates to:
  /// **'déjeuner'**
  String get dejeuner;

  /// No description provided for @dejeunerMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Déjeuner'**
  String get dejeunerMajuscule;

  /// No description provided for @deLaPhoto.
  ///
  /// In fr, this message translates to:
  /// **'de la photo'**
  String get deLaPhoto;

  /// No description provided for @demain.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get demain;

  /// No description provided for @demainVariante.
  ///
  /// In fr, this message translates to:
  /// **' demain'**
  String get demainVariante;

  /// No description provided for @demande.
  ///
  /// In fr, this message translates to:
  /// **'Demande'**
  String get demande;

  /// No description provided for @demandeDeSuivi.
  ///
  /// In fr, this message translates to:
  /// **'Demande de suivi'**
  String get demandeDeSuivi;

  /// No description provided for @demandeEnvoyee.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée'**
  String get demandeEnvoyee;

  /// No description provided for @demandeEnvoyeeAPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée à {pseudo}.'**
  String demandeEnvoyeeAPseudo(Object pseudo);

  /// No description provided for @demanderAuxN.
  ///
  /// In fr, this message translates to:
  /// **'Demander aux {n}'**
  String demanderAuxN(Object n);

  /// No description provided for @demandeRefusee.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée.'**
  String get demandeRefusee;

  /// No description provided for @demanderLeurAvis.
  ///
  /// In fr, this message translates to:
  /// **'Demander leur avis'**
  String get demanderLeurAvis;

  /// No description provided for @demanderSonAvis.
  ///
  /// In fr, this message translates to:
  /// **'Demander son avis'**
  String get demanderSonAvis;

  /// No description provided for @demanderUnAvis.
  ///
  /// In fr, this message translates to:
  /// **'Demander un avis'**
  String get demanderUnAvis;

  /// No description provided for @demandes.
  ///
  /// In fr, this message translates to:
  /// **'Demandes'**
  String get demandes;

  /// No description provided for @demandesDemandesNombre.
  ///
  /// In fr, this message translates to:
  /// **'Demandes · {demandesNombre}'**
  String demandesDemandesNombre(Object demandesNombre);

  /// No description provided for @demandesDeSuivi.
  ///
  /// In fr, this message translates to:
  /// **'Demandes de suivi'**
  String get demandesDeSuivi;

  /// No description provided for @demandeurVousDemande.
  ///
  /// In fr, this message translates to:
  /// **'{demandeur} vous demande'**
  String demandeurVousDemande(Object demandeur);

  /// No description provided for @deplacerLEpingle.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer l\'épingle'**
  String get deplacerLEpingle;

  /// No description provided for @depuisLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Depuis {libelle}'**
  String depuisLibelle(Object libelle);

  /// No description provided for @depuisUnePublication.
  ///
  /// In fr, this message translates to:
  /// **'Depuis une publication'**
  String get depuisUnePublication;

  /// No description provided for @depuisValeur.
  ///
  /// In fr, this message translates to:
  /// **'depuis {valeur}'**
  String depuisValeur(Object valeur);

  /// No description provided for @depuisVotreProfilAjoutezVos.
  ///
  /// In fr, this message translates to:
  /// **'Depuis votre profil, ajoutez vos repas passés à partir de vos photos. Ils restent sur votre profil.'**
  String get depuisVotreProfilAjoutezVos;

  /// No description provided for @deQuoiSAgitIl.
  ///
  /// In fr, this message translates to:
  /// **'De quoi s’agit-il ?'**
  String get deQuoiSAgitIl;

  /// No description provided for @dernieresVisites.
  ///
  /// In fr, this message translates to:
  /// **'Dernières visites'**
  String get dernieresVisites;

  /// No description provided for @derniereVisiteLeValeur.
  ///
  /// In fr, this message translates to:
  /// **'Dernière visite le {valeur}'**
  String derniereVisiteLeValeur(Object valeur);

  /// No description provided for @derniereVisiteValeur.
  ///
  /// In fr, this message translates to:
  /// **'Dernière visite {valeur}'**
  String derniereVisiteValeur(Object valeur);

  /// No description provided for @desactive.
  ///
  /// In fr, this message translates to:
  /// **'désactivé'**
  String get desactive;

  /// No description provided for @desNombreRestaurantsOuVos.
  ///
  /// In fr, this message translates to:
  /// **'des {nombre} restaurants où vos abonnements ont laissé au moins {avisMinBadge} avis'**
  String desNombreRestaurantsOuVos(Object nombre, Object avisMinBadge);

  /// No description provided for @desPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'Des personnes'**
  String get desPersonnes;

  /// No description provided for @desProches.
  ///
  /// In fr, this message translates to:
  /// **'Des proches'**
  String get desProches;

  /// No description provided for @deVous.
  ///
  /// In fr, this message translates to:
  /// **'de vous'**
  String get deVous;

  /// No description provided for @diner.
  ///
  /// In fr, this message translates to:
  /// **'dîner'**
  String get diner;

  /// No description provided for @dinerMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Dîner'**
  String get dinerMajuscule;

  /// No description provided for @diners.
  ///
  /// In fr, this message translates to:
  /// **'dîners'**
  String get diners;

  /// No description provided for @discuter.
  ///
  /// In fr, this message translates to:
  /// **'Discuter'**
  String get discuter;

  /// No description provided for @discutezDesDetailsPratiquesIci.
  ///
  /// In fr, this message translates to:
  /// **'Discutez des détails pratiques ici.'**
  String get discutezDesDetailsPratiquesIci;

  /// No description provided for @donnezLuiUnNom.
  ///
  /// In fr, this message translates to:
  /// **'Donnez-lui un nom.'**
  String get donnezLuiUnNom;

  /// No description provided for @duPlusProcheAuPlus.
  ///
  /// In fr, this message translates to:
  /// **'Du plus proche au plus loin de vous'**
  String get duPlusProcheAuPlus;

  /// No description provided for @ecrisNousTouteLEquipe.
  ///
  /// In fr, this message translates to:
  /// **'Écris-nous : toute l’équipe lit chaque message.'**
  String get ecrisNousTouteLEquipe;

  /// No description provided for @ecrivezLeNomDUn.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez le nom d\'un plat.'**
  String get ecrivezLeNomDUn;

  /// No description provided for @effacer.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get effacer;

  /// No description provided for @effacerLaNoteLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la note : {libelle}'**
  String effacerLaNoteLibelle(Object libelle);

  /// No description provided for @effacerLaRecherche.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get effacerLaRecherche;

  /// No description provided for @elleDisparaitDeCeMoment.
  ///
  /// In fr, this message translates to:
  /// **'Elle disparaît de ce moment. « Annuler » la remet juste après.'**
  String get elleDisparaitDeCeMoment;

  /// No description provided for @ellesNYReviennentPas.
  ///
  /// In fr, this message translates to:
  /// **'Elles n’y reviennent pas, même si vous y retournez.'**
  String get ellesNYReviennentPas;

  /// No description provided for @eMail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get eMail;

  /// No description provided for @emailExemple.
  ///
  /// In fr, this message translates to:
  /// **'toi@exemple.com'**
  String get emailExemple;

  /// No description provided for @eMailOuMotDe.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect.'**
  String get eMailOuMotDe;

  /// No description provided for @emojiOptionnel.
  ///
  /// In fr, this message translates to:
  /// **'Emoji (optionnel)'**
  String get emojiOptionnel;

  /// No description provided for @enAmoureux.
  ///
  /// In fr, this message translates to:
  /// **'En amoureux'**
  String get enAmoureux;

  /// No description provided for @enAttente.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get enAttente;

  /// No description provided for @enAttenteDeConfirmationDe.
  ///
  /// In fr, this message translates to:
  /// **'En attente de confirmation de {proposePar}.'**
  String enAttenteDeConfirmationDe(Object proposePar);

  /// No description provided for @enAttenteDeDatesDe.
  ///
  /// In fr, this message translates to:
  /// **'En attente de dates de la part de {proposePar}.'**
  String enAttenteDeDatesDe(Object proposePar);

  /// No description provided for @enAttenteDePremieresReponses.
  ///
  /// In fr, this message translates to:
  /// **'En attente de premières réponses.'**
  String get enAttenteDePremieresReponses;

  /// No description provided for @enAttenteDeVotrePremier.
  ///
  /// In fr, this message translates to:
  /// **'En attente de votre premier membre.'**
  String get enAttenteDeVotrePremier;

  /// No description provided for @enBaisse.
  ///
  /// In fr, this message translates to:
  /// **'En baisse'**
  String get enBaisse;

  /// No description provided for @enContinuantVousAcceptezNos.
  ///
  /// In fr, this message translates to:
  /// **'En continuant, vous acceptez nos Conditions d\'utilisation et notre Politique de confidentialité.'**
  String get enContinuantVousAcceptezNos;

  /// No description provided for @enCreantUnCompteVous.
  ///
  /// In fr, this message translates to:
  /// **'En créant un compte, vous acceptez nos Conditions d\'utilisation et notre Politique de confidentialité.'**
  String get enCreantUnCompteVous;

  /// No description provided for @enFaireUnRepasA.
  ///
  /// In fr, this message translates to:
  /// **'En faire un repas à part'**
  String get enFaireUnRepasA;

  /// No description provided for @enfants.
  ///
  /// In fr, this message translates to:
  /// **'Enfants'**
  String get enfants;

  /// No description provided for @enfantsBienvenus.
  ///
  /// In fr, this message translates to:
  /// **'Enfants bienvenus'**
  String get enfantsBienvenus;

  /// No description provided for @enFauteuilOuPoussette.
  ///
  /// In fr, this message translates to:
  /// **'En fauteuil ou poussette'**
  String get enFauteuilOuPoussette;

  /// No description provided for @enForme.
  ///
  /// In fr, this message translates to:
  /// **'En forme'**
  String get enForme;

  /// No description provided for @enGroupe.
  ///
  /// In fr, this message translates to:
  /// **'En groupe'**
  String get enGroupe;

  /// No description provided for @enPhoto.
  ///
  /// In fr, this message translates to:
  /// **'En photo'**
  String get enPhoto;

  /// No description provided for @enregistre.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré'**
  String get enregistre;

  /// No description provided for @enregistree.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrée'**
  String get enregistree;

  /// No description provided for @enregistrement.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement'**
  String get enregistrement;

  /// No description provided for @enregistrer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get enregistrer;

  /// No description provided for @enReponseADestinataire.
  ///
  /// In fr, this message translates to:
  /// **'En réponse à {destinataire}'**
  String enReponseADestinataire(Object destinataire);

  /// No description provided for @ensuite.
  ///
  /// In fr, this message translates to:
  /// **'Ensuite'**
  String get ensuite;

  /// No description provided for @ensuiteLExplorer.
  ///
  /// In fr, this message translates to:
  /// **'Ensuite, l’Explorer'**
  String get ensuiteLExplorer;

  /// No description provided for @entreeSansMarche.
  ///
  /// In fr, this message translates to:
  /// **'Entrée sans marche'**
  String get entreeSansMarche;

  /// No description provided for @entreGuillemets.
  ///
  /// In fr, this message translates to:
  /// **'« {texte} »'**
  String entreGuillemets(Object texte);

  /// No description provided for @entreTonAdresseEMail.
  ///
  /// In fr, this message translates to:
  /// **'Entre ton adresse e-mail.'**
  String get entreTonAdresseEMail;

  /// No description provided for @entreTonMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Entre ton mot de passe.'**
  String get entreTonMotDePasse;

  /// No description provided for @entreUnMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Entre un mot de passe.'**
  String get entreUnMotDePasse;

  /// No description provided for @entrezLaVille.
  ///
  /// In fr, this message translates to:
  /// **'Entrez la ville.'**
  String get entrezLaVille;

  /// No description provided for @entrezLeCodeRecu.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le code reçu par e-mail'**
  String get entrezLeCodeRecu;

  /// No description provided for @entrezLeNomDuRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le nom du restaurant.'**
  String get entrezLeNomDuRestaurant;

  /// No description provided for @envoiDeLaPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Envoi de la photo…'**
  String get envoiDeLaPhoto;

  /// No description provided for @enVoiture.
  ///
  /// In fr, this message translates to:
  /// **'En voiture'**
  String get enVoiture;

  /// No description provided for @enVoyage.
  ///
  /// In fr, this message translates to:
  /// **'En voyage'**
  String get enVoyage;

  /// No description provided for @envoyer.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get envoyer;

  /// No description provided for @envoyerAPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer à {pseudo}'**
  String envoyerAPseudo(Object pseudo);

  /// No description provided for @envoyerAuxChoisisNombre.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer aux {choisisNombre}'**
  String envoyerAuxChoisisNombre(Object choisisNombre);

  /// No description provided for @envoyerDesQuePossible.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer dès que possible'**
  String get envoyerDesQuePossible;

  /// No description provided for @envoyerMaReponse.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer ma réponse'**
  String get envoyerMaReponse;

  /// No description provided for @envoyerMesDisponibilites.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer mes disponibilités'**
  String get envoyerMesDisponibilites;

  /// No description provided for @epinglee.
  ///
  /// In fr, this message translates to:
  /// **'Épinglée'**
  String get epinglee;

  /// No description provided for @epingler.
  ///
  /// In fr, this message translates to:
  /// **'Épingler'**
  String get epingler;

  /// No description provided for @et.
  ///
  /// In fr, this message translates to:
  /// **' et '**
  String get et;

  /// No description provided for @etatTexteNombreGoGo.
  ///
  /// In fr, this message translates to:
  /// **'{etatTexte} · {nombreGo} GO'**
  String etatTexteNombreGoGo(Object etatTexte, Object nombreGo);

  /// No description provided for @etAutresAutresPrecisez.
  ///
  /// In fr, this message translates to:
  /// **'Et {autres} autres · précisez'**
  String etAutresAutresPrecisez(Object autres);

  /// No description provided for @etAutresAutresTapezUn.
  ///
  /// In fr, this message translates to:
  /// **'Et {autres} autres · tapez un prénom'**
  String etAutresAutresTapezUn(Object autres);

  /// No description provided for @etMaintenantDesPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'Et maintenant, des personnes'**
  String get etMaintenantDesPersonnes;

  /// No description provided for @etValeur.
  ///
  /// In fr, this message translates to:
  /// **' et {valeur}'**
  String etValeur(Object valeur);

  /// No description provided for @exceptionnel.
  ///
  /// In fr, this message translates to:
  /// **'Exceptionnel'**
  String get exceptionnel;

  /// No description provided for @experience.
  ///
  /// In fr, this message translates to:
  /// **'expérience'**
  String get experience;

  /// No description provided for @experiences.
  ///
  /// In fr, this message translates to:
  /// **'expériences'**
  String get experiences;

  /// No description provided for @expiree.
  ///
  /// In fr, this message translates to:
  /// **'Expirée'**
  String get expiree;

  /// No description provided for @explorer.
  ///
  /// In fr, this message translates to:
  /// **'Explorer'**
  String get explorer;

  /// No description provided for @facultatif.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get facultatif;

  /// No description provided for @facultatifMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'facultatif'**
  String get facultatifMinuscule;

  /// No description provided for @facultatifNombreMaxCapturesAu.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif, {nombreMaxCaptures} au plus. Pour un bug, une capture vaut souvent mieux qu’un long texte.'**
  String facultatifNombreMaxCapturesAu(Object nombreMaxCaptures);

  /// No description provided for @facultatifSansEpingleIlN.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif : sans épingle, il n\'apparaît sur aucune carte.'**
  String get facultatifSansEpingleIlN;

  /// No description provided for @familleAfricaine.
  ///
  /// In fr, this message translates to:
  /// **'Africaine'**
  String get familleAfricaine;

  /// No description provided for @familleAmericaineEtBurger.
  ///
  /// In fr, this message translates to:
  /// **'Américaine et burger'**
  String get familleAmericaineEtBurger;

  /// No description provided for @familleAsiatique.
  ///
  /// In fr, this message translates to:
  /// **'Asiatique'**
  String get familleAsiatique;

  /// No description provided for @familleBar.
  ///
  /// In fr, this message translates to:
  /// **'Bar'**
  String get familleBar;

  /// No description provided for @familleBelgeEtFrancaise.
  ///
  /// In fr, this message translates to:
  /// **'Belge et française'**
  String get familleBelgeEtFrancaise;

  /// No description provided for @familleBrasserieEtBistrot.
  ///
  /// In fr, this message translates to:
  /// **'Brasserie et bistrot'**
  String get familleBrasserieEtBistrot;

  /// No description provided for @familleCafeEtSucre.
  ///
  /// In fr, this message translates to:
  /// **'Café et sucré'**
  String get familleCafeEtSucre;

  /// No description provided for @familleItalienneEtPizza.
  ///
  /// In fr, this message translates to:
  /// **'Italienne et pizza'**
  String get familleItalienneEtPizza;

  /// No description provided for @familleMediterraneenne.
  ///
  /// In fr, this message translates to:
  /// **'Méditerranéenne'**
  String get familleMediterraneenne;

  /// No description provided for @familleMexicaineEtLatino.
  ///
  /// In fr, this message translates to:
  /// **'Mexicaine et latino'**
  String get familleMexicaineEtLatino;

  /// No description provided for @familleOrientale.
  ///
  /// In fr, this message translates to:
  /// **'Orientale'**
  String get familleOrientale;

  /// No description provided for @familleVegetarienne.
  ///
  /// In fr, this message translates to:
  /// **'Végétarienne'**
  String get familleVegetarienne;

  /// No description provided for @fauxCompteOuUsurpation.
  ///
  /// In fr, this message translates to:
  /// **'Faux compte ou usurpation'**
  String get fauxCompteOuUsurpation;

  /// No description provided for @feed.
  ///
  /// In fr, this message translates to:
  /// **'Feed'**
  String get feed;

  /// No description provided for @fermer.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get fermer;

  /// No description provided for @fermerLaPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Fermer la photo'**
  String get fermerLaPhoto;

  /// No description provided for @fermerLaRecherche.
  ///
  /// In fr, this message translates to:
  /// **'Fermer la recherche'**
  String get fermerLaRecherche;

  /// No description provided for @fil.
  ///
  /// In fr, this message translates to:
  /// **'Fil'**
  String get fil;

  /// No description provided for @filtres.
  ///
  /// In fr, this message translates to:
  /// **'Filtres'**
  String get filtres;

  /// No description provided for @filtresActifsActifs.
  ///
  /// In fr, this message translates to:
  /// **'Filtres, {actifs} actifs'**
  String filtresActifsActifs(Object actifs);

  /// No description provided for @flashValeur.
  ///
  /// In fr, this message translates to:
  /// **'Flash {valeur}'**
  String flashValeur(Object valeur);

  /// No description provided for @flashValeurVariante.
  ///
  /// In fr, this message translates to:
  /// **'Flash : {valeur}'**
  String flashValeurVariante(Object valeur);

  /// No description provided for @foisChezRestaurantNom.
  ///
  /// In fr, this message translates to:
  /// **'fois chez\n{restaurantNom}'**
  String foisChezRestaurantNom(Object restaurantNom);

  /// No description provided for @foisFois.
  ///
  /// In fr, this message translates to:
  /// **'{fois} fois'**
  String foisFois(Object fois);

  /// No description provided for @fondNuit.
  ///
  /// In fr, this message translates to:
  /// **'Fond nuit'**
  String get fondNuit;

  /// No description provided for @fondPapier.
  ///
  /// In fr, this message translates to:
  /// **'Fond papier'**
  String get fondPapier;

  /// No description provided for @garde.
  ///
  /// In fr, this message translates to:
  /// **'Gardé ✓'**
  String get garde;

  /// No description provided for @garder.
  ///
  /// In fr, this message translates to:
  /// **'Garder'**
  String get garder;

  /// No description provided for @garderEnBrouillon.
  ///
  /// In fr, this message translates to:
  /// **'Garder en brouillon'**
  String get garderEnBrouillon;

  /// No description provided for @garderLAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Garder l’adresse'**
  String get garderLAdresse;

  /// No description provided for @garderPourPlusTard.
  ///
  /// In fr, this message translates to:
  /// **'Garder pour plus tard'**
  String get garderPourPlusTard;

  /// No description provided for @gererLaTable.
  ///
  /// In fr, this message translates to:
  /// **'Gérer la Table'**
  String get gererLaTable;

  /// No description provided for @glissezLaVosVillesVos.
  ///
  /// In fr, this message translates to:
  /// **'Glissez-la : vos villes, vos pays et votre cuisine sont arrivés avec vos repas.'**
  String get glissezLaVosVillesVos;

  /// No description provided for @glissezLeDoigtSurLes.
  ///
  /// In fr, this message translates to:
  /// **'Glissez le doigt sur les visages, relâchez sur le bon.'**
  String get glissezLeDoigtSurLes;

  /// No description provided for @glissezPourDeplacerPourSupprimer.
  ///
  /// In fr, this message translates to:
  /// **'Glissez pour déplacer · × pour supprimer'**
  String get glissezPourDeplacerPourSupprimer;

  /// No description provided for @go.
  ///
  /// In fr, this message translates to:
  /// **'GO'**
  String get go;

  /// No description provided for @gouter.
  ///
  /// In fr, this message translates to:
  /// **'goûter'**
  String get gouter;

  /// No description provided for @grandAngle.
  ///
  /// In fr, this message translates to:
  /// **'Grand angle'**
  String get grandAngle;

  /// No description provided for @groupes.
  ///
  /// In fr, this message translates to:
  /// **'Groupes'**
  String get groupes;

  /// No description provided for @halal.
  ///
  /// In fr, this message translates to:
  /// **'Halal'**
  String get halal;

  /// No description provided for @halalEtCasherVotreAvis.
  ///
  /// In fr, this message translates to:
  /// **'Halal et casher : votre avis, pas une certification.'**
  String get halalEtCasherVotreAvis;

  /// No description provided for @harcelementOuProposHaineux.
  ///
  /// In fr, this message translates to:
  /// **'Harcèlement ou propos haineux'**
  String get harcelementOuProposHaineux;

  /// No description provided for @heureAConfirmer.
  ///
  /// In fr, this message translates to:
  /// **'Heure à confirmer'**
  String get heureAConfirmer;

  /// No description provided for @heureFixeeValeur.
  ///
  /// In fr, this message translates to:
  /// **'Heure fixée : {valeur}.'**
  String heureFixeeValeur(Object valeur);

  /// No description provided for @hier.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get hier;

  /// No description provided for @hierMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get hierMinuscule;

  /// No description provided for @hourHValeur.
  ///
  /// In fr, this message translates to:
  /// **'{hour} h {valeur}'**
  String hourHValeur(Object hour, Object valeur);

  /// No description provided for @iciCEstChez.
  ///
  /// In fr, this message translates to:
  /// **'ICI, C’EST CHEZ'**
  String get iciCEstChez;

  /// No description provided for @iciDefilerontLesRepasDes.
  ///
  /// In fr, this message translates to:
  /// **'Ici défileront les repas des personnes que vous suivez.'**
  String get iciDefilerontLesRepasDes;

  /// No description provided for @iciVosAdressesCellesDe.
  ///
  /// In fr, this message translates to:
  /// **'Ici, vos adresses. Celles de vos abonnements viendront dans « Amis ».'**
  String get iciVosAdressesCellesDe;

  /// No description provided for @identifieVoitLeMoment.
  ///
  /// In fr, this message translates to:
  /// **'Identifié · voit le moment'**
  String get identifieVoitLeMoment;

  /// No description provided for @ignorer.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer'**
  String get ignorer;

  /// No description provided for @ilDisparaitraDeVotreProfil.
  ///
  /// In fr, this message translates to:
  /// **'Il disparaîtra de votre profil, avec ses photos, ses réactions et ses commentaires. C\'est définitif.'**
  String get ilDisparaitraDeVotreProfil;

  /// No description provided for @ilNEstPasEncore.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'est pas encore publié : quelques touches et c\'est fait.'**
  String get ilNEstPasEncore;

  /// No description provided for @ilSAllumeAvecUne.
  ///
  /// In fr, this message translates to:
  /// **'Il s’allume avec une photo, le lieu et un ressenti.'**
  String get ilSAllumeAvecUne;

  /// No description provided for @ilSeRemplitAvecVos.
  ///
  /// In fr, this message translates to:
  /// **'Il se remplit avec vos repas, même ceux d’avant Tabl.'**
  String get ilSeRemplitAvecVos;

  /// No description provided for @ilsYRetournent.
  ///
  /// In fr, this message translates to:
  /// **'Ils y retournent'**
  String get ilsYRetournent;

  /// No description provided for @ilYAAnsAns.
  ///
  /// In fr, this message translates to:
  /// **'il y a {ans} ans'**
  String ilYAAnsAns(Object ans);

  /// No description provided for @ilYAJoursJours.
  ///
  /// In fr, this message translates to:
  /// **'il y a {jours} jours'**
  String ilYAJoursJours(Object jours);

  /// No description provided for @ilYAUnAn.
  ///
  /// In fr, this message translates to:
  /// **'il y a un an'**
  String get ilYAUnAn;

  /// No description provided for @ilYAValeurMois.
  ///
  /// In fr, this message translates to:
  /// **'il y a {valeur} mois'**
  String ilYAValeurMois(Object valeur);

  /// No description provided for @ilYAValeurSemaines.
  ///
  /// In fr, this message translates to:
  /// **'il y a {valeur} semaines'**
  String ilYAValeurSemaines(Object valeur);

  /// No description provided for @immortaliseUneTableUnPlat.
  ///
  /// In fr, this message translates to:
  /// **'Immortalise une table, un plat, un moment partagé.'**
  String get immortaliseUneTableUnPlat;

  /// No description provided for @importerDAutresPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Importer d\'autres photos'**
  String get importerDAutresPhotos;

  /// No description provided for @importerDesPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Importer des photos'**
  String get importerDesPhotos;

  /// No description provided for @impossibleDAfficherCeci.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’afficher ceci.'**
  String get impossibleDAfficherCeci;

  /// No description provided for @impossibleDeChargerVosTables.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger vos Tables.'**
  String get impossibleDeChargerVosTables;

  /// No description provided for @impossibleDEnvoyerLE.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'envoyer l\'e-mail de confirmation pour l\'instant. Réessayez plus tard, ou continuez avec Google.'**
  String get impossibleDEnvoyerLE;

  /// No description provided for @impossibleDOuvrirLApplication.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir l\'application de plans.'**
  String get impossibleDOuvrirLApplication;

  /// No description provided for @impossibleDOuvrirLeLien.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le lien.'**
  String get impossibleDOuvrirLeLien;

  /// No description provided for @inDaysJ.
  ///
  /// In fr, this message translates to:
  /// **'{inDays} j'**
  String inDaysJ(Object inDays);

  /// No description provided for @inexploitablesPhotosSansDateNi.
  ///
  /// In fr, this message translates to:
  /// **'{inexploitables} photos sans date ni lieu utilisables ont été laissées de côté.'**
  String inexploitablesPhotosSansDateNi(Object inexploitables);

  /// No description provided for @initialeDimanche.
  ///
  /// In fr, this message translates to:
  /// **'D'**
  String get initialeDimanche;

  /// No description provided for @initialeJeudi.
  ///
  /// In fr, this message translates to:
  /// **'J'**
  String get initialeJeudi;

  /// No description provided for @initialeLundi.
  ///
  /// In fr, this message translates to:
  /// **'L'**
  String get initialeLundi;

  /// No description provided for @initialeMardi.
  ///
  /// In fr, this message translates to:
  /// **'M'**
  String get initialeMardi;

  /// No description provided for @initialeMercredi.
  ///
  /// In fr, this message translates to:
  /// **'M'**
  String get initialeMercredi;

  /// No description provided for @initialeSamedi.
  ///
  /// In fr, this message translates to:
  /// **'S'**
  String get initialeSamedi;

  /// No description provided for @initialeVendredi.
  ///
  /// In fr, this message translates to:
  /// **'V'**
  String get initialeVendredi;

  /// No description provided for @instant.
  ///
  /// In fr, this message translates to:
  /// **'Instant'**
  String get instant;

  /// No description provided for @invitationEnAttente.
  ///
  /// In fr, this message translates to:
  /// **'Invitation en attente'**
  String get invitationEnAttente;

  /// No description provided for @invitations.
  ///
  /// In fr, this message translates to:
  /// **'Invitations'**
  String get invitations;

  /// No description provided for @inviter.
  ///
  /// In fr, this message translates to:
  /// **'Inviter'**
  String get inviter;

  /// No description provided for @itineraire.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire'**
  String get itineraire;

  /// No description provided for @ivoireEtRouge.
  ///
  /// In fr, this message translates to:
  /// **'Ivoire et rouge'**
  String get ivoireEtRouge;

  /// No description provided for @jAdore.
  ///
  /// In fr, this message translates to:
  /// **'J\'adore'**
  String get jAdore;

  /// No description provided for @jAiAuMoinsAge.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai {age} ans ou plus'**
  String jAiAuMoinsAge(int age);

  /// No description provided for @jAime.
  ///
  /// In fr, this message translates to:
  /// **'J\'aime'**
  String get jAime;

  /// No description provided for @jamaisEssaye.
  ///
  /// In fr, this message translates to:
  /// **'Jamais essayé'**
  String get jamaisEssaye;

  /// No description provided for @jamaisParVous.
  ///
  /// In fr, this message translates to:
  /// **'Jamais par vous.'**
  String get jamaisParVous;

  /// No description provided for @jeConfirme.
  ///
  /// In fr, this message translates to:
  /// **'Je confirme'**
  String get jeConfirme;

  /// No description provided for @jeNeComprendsPasComment.
  ///
  /// In fr, this message translates to:
  /// **'Je ne comprends pas comment faire'**
  String get jeNeComprendsPasComment;

  /// No description provided for @jeNeConseillePas.
  ///
  /// In fr, this message translates to:
  /// **'Je ne conseille pas'**
  String get jeNeConseillePas;

  /// No description provided for @jeNeTrouvePasMon.
  ///
  /// In fr, this message translates to:
  /// **'Je ne trouve pas mon restaurant'**
  String get jeNeTrouvePasMon;

  /// No description provided for @jePasse.
  ///
  /// In fr, this message translates to:
  /// **'Je passe'**
  String get jePasse;

  /// No description provided for @jourCourtDimanche.
  ///
  /// In fr, this message translates to:
  /// **'dim.'**
  String get jourCourtDimanche;

  /// No description provided for @jourCourtJeudi.
  ///
  /// In fr, this message translates to:
  /// **'jeu.'**
  String get jourCourtJeudi;

  /// No description provided for @jourCourtLundi.
  ///
  /// In fr, this message translates to:
  /// **'lun.'**
  String get jourCourtLundi;

  /// No description provided for @jourCourtMardi.
  ///
  /// In fr, this message translates to:
  /// **'mar.'**
  String get jourCourtMardi;

  /// No description provided for @jourCourtMercredi.
  ///
  /// In fr, this message translates to:
  /// **'mer.'**
  String get jourCourtMercredi;

  /// No description provided for @jourCourtSamedi.
  ///
  /// In fr, this message translates to:
  /// **'sam.'**
  String get jourCourtSamedi;

  /// No description provided for @jourCourtVendredi.
  ///
  /// In fr, this message translates to:
  /// **'ven.'**
  String get jourCourtVendredi;

  /// No description provided for @jourDimanche.
  ///
  /// In fr, this message translates to:
  /// **'dimanche'**
  String get jourDimanche;

  /// No description provided for @jourJeudi.
  ///
  /// In fr, this message translates to:
  /// **'jeudi'**
  String get jourJeudi;

  /// No description provided for @jourLundi.
  ///
  /// In fr, this message translates to:
  /// **'lundi'**
  String get jourLundi;

  /// No description provided for @jourMardi.
  ///
  /// In fr, this message translates to:
  /// **'mardi'**
  String get jourMardi;

  /// No description provided for @jourMercredi.
  ///
  /// In fr, this message translates to:
  /// **'mercredi'**
  String get jourMercredi;

  /// No description provided for @jourPasse.
  ///
  /// In fr, this message translates to:
  /// **'{jour}, date passée'**
  String jourPasse(Object jour);

  /// No description provided for @jourSamedi.
  ///
  /// In fr, this message translates to:
  /// **'samedi'**
  String get jourSamedi;

  /// No description provided for @jourVendredi.
  ///
  /// In fr, this message translates to:
  /// **'vendredi'**
  String get jourVendredi;

  /// No description provided for @laCameraNEstPas.
  ///
  /// In fr, this message translates to:
  /// **'La caméra n\'est pas disponible'**
  String get laCameraNEstPas;

  /// No description provided for @laCarteDesAdressesDe.
  ///
  /// In fr, this message translates to:
  /// **'La carte des adresses de vos abonnements.'**
  String get laCarteDesAdressesDe;

  /// No description provided for @lAccesALaCamera.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès à la caméra est refusé'**
  String get lAccesALaCamera;

  /// No description provided for @laCuisine.
  ///
  /// In fr, this message translates to:
  /// **'La cuisine'**
  String get laCuisine;

  /// No description provided for @laDateConfirmeeSeraRetiree.
  ///
  /// In fr, this message translates to:
  /// **'La date confirmée sera retirée et un nouveau sondage de dates commencera.'**
  String get laDateConfirmeeSeraRetiree;

  /// No description provided for @lancezLaConversation.
  ///
  /// In fr, this message translates to:
  /// **'Lancez la conversation.'**
  String get lancezLaConversation;

  /// No description provided for @langue.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get langue;

  /// No description provided for @laOuLePlusDe.
  ///
  /// In fr, this message translates to:
  /// **'Là où le plus de proches retournent'**
  String get laOuLePlusDe;

  /// No description provided for @laOuLePlusDeProches.
  ///
  /// In fr, this message translates to:
  /// **'Là où le plus de proches sont allés'**
  String get laOuLePlusDeProches;

  /// No description provided for @laOuLOnRevient.
  ///
  /// In fr, this message translates to:
  /// **'Là où l\'on revient'**
  String get laOuLOnRevient;

  /// No description provided for @laOuOnRevient.
  ///
  /// In fr, this message translates to:
  /// **'Là où on revient'**
  String get laOuOnRevient;

  /// No description provided for @laOuVotreCercleA.
  ///
  /// In fr, this message translates to:
  /// **'Là où votre cercle a des adresses'**
  String get laOuVotreCercleA;

  /// No description provided for @laPhotoNAPas.
  ///
  /// In fr, this message translates to:
  /// **'La photo n\'a pas pu être gardée. Réessayez.'**
  String get laPhotoNAPas;

  /// No description provided for @laPhotoNAPasPu.
  ///
  /// In fr, this message translates to:
  /// **'La photo n\'a pas pu être supprimée.'**
  String get laPhotoNAPasPu;

  /// No description provided for @laPhotoNEstPlus.
  ///
  /// In fr, this message translates to:
  /// **'La photo n\'est plus récupérable.'**
  String get laPhotoNEstPlus;

  /// No description provided for @laPublicationNAPas.
  ///
  /// In fr, this message translates to:
  /// **'La publication n\'a pas abouti. Rien n\'a été diffusé ; votre moment est gardé.'**
  String get laPublicationNAPas;

  /// No description provided for @laRecette.
  ///
  /// In fr, this message translates to:
  /// **'La recette'**
  String get laRecette;

  /// No description provided for @laSortieAEteAnnulee.
  ///
  /// In fr, this message translates to:
  /// **'La sortie a été annulée.'**
  String get laSortieAEteAnnulee;

  /// No description provided for @laTableDisparaitPourTous.
  ///
  /// In fr, this message translates to:
  /// **'La Table disparaît pour tous ses membres. Les souvenirs qui y étaient partagés ne sont pas supprimés.'**
  String get laTableDisparaitPourTous;

  /// No description provided for @lectureDeLaPublication.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de la publication…'**
  String get lectureDeLaPublication;

  /// No description provided for @lectureDeVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de vos photos'**
  String get lectureDeVosPhotos;

  /// No description provided for @leFeedSeRemplitAvec.
  ///
  /// In fr, this message translates to:
  /// **'Le Feed se remplit avec les personnes que vous suivez.'**
  String get leFeedSeRemplitAvec;

  /// No description provided for @leFilLaCartePour.
  ///
  /// In fr, this message translates to:
  /// **'Le Fil, la carte, + pour publier, vos Tables et votre profil.'**
  String get leFilLaCartePour;

  /// No description provided for @leLieuNeDiraPlus.
  ///
  /// In fr, this message translates to:
  /// **'Le lieu ne dira plus « {lieu} » mais « Chez quelqu\'un », sur ce moment et sur ceux publiés au même endroit. Aucune adresse n\'est jamais enregistrée.'**
  String leLieuNeDiraPlus(Object lieu);

  /// No description provided for @leMieuxNoteParmi.
  ///
  /// In fr, this message translates to:
  /// **'Le mieux noté {parmi}.'**
  String leMieuxNoteParmi(Object parmi);

  /// No description provided for @lEmojiDeLAuteur.
  ///
  /// In fr, this message translates to:
  /// **'L’émoji de l’auteur, et le nombre de ses visites. Touchez-le pour voir ses notes.'**
  String get lEmojiDeLAuteur;

  /// No description provided for @lePlatDAbord.
  ///
  /// In fr, this message translates to:
  /// **'Le plat d’abord'**
  String get lePlatDAbord;

  /// No description provided for @lePrixDUnPlat.
  ///
  /// In fr, this message translates to:
  /// **'Le prix d\'un plat'**
  String get lePrixDUnPlat;

  /// No description provided for @leReseauEstLent.
  ///
  /// In fr, this message translates to:
  /// **'Le réseau est lent…'**
  String get leReseauEstLent;

  /// No description provided for @leRessenti.
  ///
  /// In fr, this message translates to:
  /// **'Le ressenti'**
  String get leRessenti;

  /// No description provided for @leRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Le restaurant'**
  String get leRestaurant;

  /// No description provided for @leRestaurantRejointEnregistrementDans.
  ///
  /// In fr, this message translates to:
  /// **'Le restaurant rejoint « Enregistrement », dans l’Explorer.'**
  String get leRestaurantRejointEnregistrementDans;

  /// No description provided for @lesAdressesConnuesParLes.
  ///
  /// In fr, this message translates to:
  /// **'Les adresses connues par les membres apparaîtront ici.'**
  String get lesAdressesConnuesParLes;

  /// No description provided for @lesAdressesDesAbonnementsDe.
  ///
  /// In fr, this message translates to:
  /// **'Les adresses des abonnements de vos abonnements'**
  String get lesAdressesDesAbonnementsDe;

  /// No description provided for @lesAdressesDesPersonnesQue.
  ///
  /// In fr, this message translates to:
  /// **'Les adresses des personnes que vous suivez se poseront ici, à leur place.'**
  String get lesAdressesDesPersonnesQue;

  /// No description provided for @lesAdressesNOntPas.
  ///
  /// In fr, this message translates to:
  /// **'Les adresses n\'ont pas pu être chargées'**
  String get lesAdressesNOntPas;

  /// No description provided for @lesAdressesPresDeVous.
  ///
  /// In fr, this message translates to:
  /// **'Les adresses près de vous'**
  String get lesAdressesPresDeVous;

  /// No description provided for @lesDernieresEnregistreesDAbord.
  ///
  /// In fr, this message translates to:
  /// **'Les dernières enregistrées d’abord'**
  String get lesDernieresEnregistreesDAbord;

  /// No description provided for @lesDernieresVisitesDeVos.
  ///
  /// In fr, this message translates to:
  /// **'Les dernières visites de vos proches'**
  String get lesDernieresVisitesDeVos;

  /// No description provided for @lesDeuxMotsDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Les deux mots de passe ne correspondent pas.'**
  String get lesDeuxMotsDePasse;

  /// No description provided for @lesIngredientsLesEtapes.
  ///
  /// In fr, this message translates to:
  /// **'Les ingrédients, les étapes…'**
  String get lesIngredientsLesEtapes;

  /// No description provided for @lesInscriptionsSontFermeesPour.
  ///
  /// In fr, this message translates to:
  /// **'Les inscriptions sont fermées pour l\'instant.'**
  String get lesInscriptionsSontFermeesPour;

  /// No description provided for @lesJAimeLesCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'Les j\'aime, les commentaires et les demandes de suivi arriveront ici.'**
  String get lesJAimeLesCommentaires;

  /// No description provided for @lesMieuxNoteesDAbord.
  ///
  /// In fr, this message translates to:
  /// **'Les mieux notées d’abord'**
  String get lesMieuxNoteesDAbord;

  /// No description provided for @lesMieuxNoteesParVos.
  ///
  /// In fr, this message translates to:
  /// **'Les mieux notées par vos proches d’abord'**
  String get lesMieuxNoteesParVos;

  /// No description provided for @lesMomentsDesPersonnesQue.
  ///
  /// In fr, this message translates to:
  /// **'Les moments des personnes que vous suivez arriveront ici.'**
  String get lesMomentsDesPersonnesQue;

  /// No description provided for @lesParticipantsEnSerontInformes.
  ///
  /// In fr, this message translates to:
  /// **'Les participants en seront informés.'**
  String get lesParticipantsEnSerontInformes;

  /// No description provided for @lesPersonnesQuiComptentVraiment.
  ///
  /// In fr, this message translates to:
  /// **'les personnes qui comptent vraiment.'**
  String get lesPersonnesQuiComptentVraiment;

  /// No description provided for @lesPhotosDejaImporteesSeront.
  ///
  /// In fr, this message translates to:
  /// **'Les photos déjà importées seront ignorées.'**
  String get lesPhotosDejaImporteesSeront;

  /// No description provided for @lesPhotosNOntPas.
  ///
  /// In fr, this message translates to:
  /// **'Les photos n\'ont pas pu être importées.'**
  String get lesPhotosNOntPas;

  /// No description provided for @lesPhotosNOntPasPu.
  ///
  /// In fr, this message translates to:
  /// **'Les photos n\'ont pas pu être déplacées.'**
  String get lesPhotosNOntPasPu;

  /// No description provided for @lesPlusConnus.
  ///
  /// In fr, this message translates to:
  /// **'Les plus connus'**
  String get lesPlusConnus;

  /// No description provided for @lesPlusUtiles.
  ///
  /// In fr, this message translates to:
  /// **'Les plus utiles'**
  String get lesPlusUtiles;

  /// No description provided for @lesRestaurantsPartagesDansCette.
  ///
  /// In fr, this message translates to:
  /// **'Les restaurants partagés dans cette Table apparaîtront ici.'**
  String get lesRestaurantsPartagesDansCette;

  /// No description provided for @lesRestaurantsRestentSurVotre.
  ///
  /// In fr, this message translates to:
  /// **'Les restaurants restent sur votre profil.'**
  String get lesRestaurantsRestentSurVotre;

  /// No description provided for @lesVotres.
  ///
  /// In fr, this message translates to:
  /// **'Les vôtres'**
  String get lesVotres;

  /// No description provided for @lettresChiffresTiretPointEt.
  ///
  /// In fr, this message translates to:
  /// **'Lettres, chiffres, tiret, point et souligné uniquement.'**
  String get lettresChiffresTiretPointEt;

  /// No description provided for @leurReponseResteraPriveeRien.
  ///
  /// In fr, this message translates to:
  /// **'Leur réponse restera privée. Rien ne sera publié.'**
  String get leurReponseResteraPriveeRien;

  /// No description provided for @leursAdresses.
  ///
  /// In fr, this message translates to:
  /// **'Leurs adresses'**
  String get leursAdresses;

  /// No description provided for @leWeb.
  ///
  /// In fr, this message translates to:
  /// **'le web'**
  String get leWeb;

  /// No description provided for @libelleSelectionne.
  ///
  /// In fr, this message translates to:
  /// **'{libelle}, sélectionné'**
  String libelleSelectionne(Object libelle);

  /// No description provided for @lieu.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get lieu;

  /// No description provided for @lieuPersonnelJamaisPublic.
  ///
  /// In fr, this message translates to:
  /// **'Lieu personnel · jamais public'**
  String get lieuPersonnelJamaisPublic;

  /// No description provided for @liste.
  ///
  /// In fr, this message translates to:
  /// **'Liste'**
  String get liste;

  /// No description provided for @listeDeAuteurPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Liste de {auteurPseudo}'**
  String listeDeAuteurPseudo(Object auteurPseudo);

  /// No description provided for @listeIndisponible.
  ///
  /// In fr, this message translates to:
  /// **'Liste indisponible'**
  String get listeIndisponible;

  /// No description provided for @listePrivee.
  ///
  /// In fr, this message translates to:
  /// **'Privée'**
  String get listePrivee;

  /// No description provided for @listePublique.
  ///
  /// In fr, this message translates to:
  /// **'Publique'**
  String get listePublique;

  /// No description provided for @listes.
  ///
  /// In fr, this message translates to:
  /// **'Listes'**
  String get listes;

  /// No description provided for @listesDeVosAbonnements.
  ///
  /// In fr, this message translates to:
  /// **'Listes de vos abonnements'**
  String get listesDeVosAbonnements;

  /// No description provided for @listesEpinglees.
  ///
  /// In fr, this message translates to:
  /// **'Listes épinglées'**
  String get listesEpinglees;

  /// No description provided for @listesSupprimees.
  ///
  /// In fr, this message translates to:
  /// **'Listes supprimées'**
  String get listesSupprimees;

  /// No description provided for @listeVilleCuisine.
  ///
  /// In fr, this message translates to:
  /// **'Liste, ville, cuisine…'**
  String get listeVilleCuisine;

  /// No description provided for @longueurMaxPlatCaracteresMaximum.
  ///
  /// In fr, this message translates to:
  /// **'{longueurMaxPlat} caractères maximum.'**
  String longueurMaxPlatCaracteresMaximum(Object longueurMaxPlat);

  /// No description provided for @longueurMinMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'{longueurMinMotDePasse} caractères minimum'**
  String longueurMinMotDePasse(Object longueurMinMotDePasse);

  /// No description provided for @luesPhotosLuesSurTotal.
  ///
  /// In fr, this message translates to:
  /// **'{lues} photos lues sur {total}'**
  String luesPhotosLuesSurTotal(Object lues, Object total);

  /// No description provided for @maCarte.
  ///
  /// In fr, this message translates to:
  /// **'Ma carte'**
  String get maCarte;

  /// No description provided for @maCouverture.
  ///
  /// In fr, this message translates to:
  /// **'Ma couverture'**
  String get maCouverture;

  /// No description provided for @maintenirPourEnregistrerUneVideo.
  ///
  /// In fr, this message translates to:
  /// **'Maintenir pour enregistrer une vidéo'**
  String get maintenirPourEnregistrerUneVideo;

  /// No description provided for @maintenirPourUneVideo.
  ///
  /// In fr, this message translates to:
  /// **'Maintenir pour une vidéo'**
  String get maintenirPourUneVideo;

  /// No description provided for @manquantFermeMalPlace.
  ///
  /// In fr, this message translates to:
  /// **'Manquant, fermé, mal placé…'**
  String get manquantFermeMalPlace;

  /// No description provided for @marbellaLesGarsFamille.
  ///
  /// In fr, this message translates to:
  /// **'Marbella, Les gars, Famille…'**
  String get marbellaLesGarsFamille;

  /// No description provided for @maReponse.
  ///
  /// In fr, this message translates to:
  /// **'ma réponse'**
  String get maReponse;

  /// No description provided for @masquerLeMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le mot de passe'**
  String get masquerLeMotDePasse;

  /// No description provided for @masquerLesNotes.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les notes'**
  String get masquerLesNotes;

  /// No description provided for @masquerLesReponses.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les réponses'**
  String get masquerLesReponses;

  /// No description provided for @maximum7DatesCandidates.
  ///
  /// In fr, this message translates to:
  /// **'Maximum 7 dates candidates.'**
  String get maximum7DatesCandidates;

  /// No description provided for @meilleursCompromis.
  ///
  /// In fr, this message translates to:
  /// **'Meilleurs compromis'**
  String get meilleursCompromis;

  /// No description provided for @membre.
  ///
  /// In fr, this message translates to:
  /// **'Membre'**
  String get membre;

  /// No description provided for @membres.
  ///
  /// In fr, this message translates to:
  /// **'Membres'**
  String get membres;

  /// No description provided for @menuEnfant.
  ///
  /// In fr, this message translates to:
  /// **'Menu enfant'**
  String get menuEnfant;

  /// No description provided for @menuReseauEtendu.
  ///
  /// In fr, this message translates to:
  /// **'Aucun de vos abonnements n\'y est encore allé. {n, plural, one{Une personne de votre réseau étendu y est allée} other{{n} personnes de votre réseau étendu y sont allées}}.'**
  String menuReseauEtendu(int n);

  /// No description provided for @merci.
  ///
  /// In fr, this message translates to:
  /// **'Merci !'**
  String get merci;

  /// No description provided for @merciCEstConfirme.
  ///
  /// In fr, this message translates to:
  /// **'Merci, c\'est confirmé'**
  String get merciCEstConfirme;

  /// No description provided for @merciCEstNote.
  ///
  /// In fr, this message translates to:
  /// **'Merci, c\'est noté'**
  String get merciCEstNote;

  /// No description provided for @merciLEquipeVaRegarder.
  ///
  /// In fr, this message translates to:
  /// **'Merci, l’équipe va regarder.'**
  String get merciLEquipeVaRegarder;

  /// No description provided for @meRecentrer.
  ///
  /// In fr, this message translates to:
  /// **'Me recentrer'**
  String get meRecentrer;

  /// No description provided for @mesAbonnes.
  ///
  /// In fr, this message translates to:
  /// **'Mes abonnés'**
  String get mesAbonnes;

  /// No description provided for @mesAdressesALiege.
  ///
  /// In fr, this message translates to:
  /// **'Mes adresses à Liège'**
  String get mesAdressesALiege;

  /// No description provided for @mesEnvies.
  ///
  /// In fr, this message translates to:
  /// **'Mes envies'**
  String get mesEnvies;

  /// No description provided for @mesLieux.
  ///
  /// In fr, this message translates to:
  /// **'MES LIEUX'**
  String get mesLieux;

  /// No description provided for @mesListes.
  ///
  /// In fr, this message translates to:
  /// **'Mes listes'**
  String get mesListes;

  /// No description provided for @mesNotesNombreVisites.
  ///
  /// In fr, this message translates to:
  /// **'{mesNotesNombre} visites'**
  String mesNotesNombreVisites(Object mesNotesNombre);

  /// No description provided for @message.
  ///
  /// In fr, this message translates to:
  /// **'Message…'**
  String get message;

  /// No description provided for @mettezTablAJour.
  ///
  /// In fr, this message translates to:
  /// **'Mettez Tabl à jour'**
  String get mettezTablAJour;

  /// No description provided for @mettreAJour.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour'**
  String get mettreAJour;

  /// No description provided for @mieuxNote.
  ///
  /// In fr, this message translates to:
  /// **'MIEUX NOTÉ'**
  String get mieuxNote;

  /// No description provided for @mieuxNoteMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Mieux noté'**
  String get mieuxNoteMajuscule;

  /// No description provided for @mieuxNotes.
  ///
  /// In fr, this message translates to:
  /// **'Mieux notés'**
  String get mieuxNotes;

  /// No description provided for @mMin.
  ///
  /// In fr, this message translates to:
  /// **'{m} min'**
  String mMin(Object m);

  /// No description provided for @modificationsEnregistrees.
  ///
  /// In fr, this message translates to:
  /// **'Modifications enregistrées.'**
  String get modificationsEnregistrees;

  /// No description provided for @modifieMaisImpossibleDeLe.
  ///
  /// In fr, this message translates to:
  /// **'Modifié, mais impossible de le partager avec {valeur}.'**
  String modifieMaisImpossibleDeLe(Object valeur);

  /// No description provided for @modifier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get modifier;

  /// No description provided for @modifierLAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Changer d\'adresse e-mail'**
  String get modifierLAdresse;

  /// No description provided for @modifierLeProfil.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get modifierLeProfil;

  /// No description provided for @modifierMesDisponibilites.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mes disponibilités'**
  String get modifierMesDisponibilites;

  /// No description provided for @modifierVotreCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Modifier votre commentaire'**
  String get modifierVotreCommentaire;

  /// No description provided for @moi.
  ///
  /// In fr, this message translates to:
  /// **'Moi'**
  String get moi;

  /// No description provided for @moisAout.
  ///
  /// In fr, this message translates to:
  /// **'août'**
  String get moisAout;

  /// No description provided for @moisAvril.
  ///
  /// In fr, this message translates to:
  /// **'avril'**
  String get moisAvril;

  /// No description provided for @moisCourtAout.
  ///
  /// In fr, this message translates to:
  /// **'août'**
  String get moisCourtAout;

  /// No description provided for @moisCourtAvril.
  ///
  /// In fr, this message translates to:
  /// **'avr.'**
  String get moisCourtAvril;

  /// No description provided for @moisCourtDecembre.
  ///
  /// In fr, this message translates to:
  /// **'déc.'**
  String get moisCourtDecembre;

  /// No description provided for @moisCourtFevrier.
  ///
  /// In fr, this message translates to:
  /// **'févr.'**
  String get moisCourtFevrier;

  /// No description provided for @moisCourtJanvier.
  ///
  /// In fr, this message translates to:
  /// **'janv.'**
  String get moisCourtJanvier;

  /// No description provided for @moisCourtJuillet.
  ///
  /// In fr, this message translates to:
  /// **'juil.'**
  String get moisCourtJuillet;

  /// No description provided for @moisCourtJuin.
  ///
  /// In fr, this message translates to:
  /// **'juin'**
  String get moisCourtJuin;

  /// No description provided for @moisCourtMai.
  ///
  /// In fr, this message translates to:
  /// **'mai'**
  String get moisCourtMai;

  /// No description provided for @moisCourtMars.
  ///
  /// In fr, this message translates to:
  /// **'mars'**
  String get moisCourtMars;

  /// No description provided for @moisCourtNovembre.
  ///
  /// In fr, this message translates to:
  /// **'nov.'**
  String get moisCourtNovembre;

  /// No description provided for @moisCourtOctobre.
  ///
  /// In fr, this message translates to:
  /// **'oct.'**
  String get moisCourtOctobre;

  /// No description provided for @moisCourtSeptembre.
  ///
  /// In fr, this message translates to:
  /// **'sept.'**
  String get moisCourtSeptembre;

  /// No description provided for @moisDecembre.
  ///
  /// In fr, this message translates to:
  /// **'décembre'**
  String get moisDecembre;

  /// No description provided for @moiSeul.
  ///
  /// In fr, this message translates to:
  /// **'Moi seul'**
  String get moiSeul;

  /// No description provided for @moisFevrier.
  ///
  /// In fr, this message translates to:
  /// **'février'**
  String get moisFevrier;

  /// No description provided for @moisJanvier.
  ///
  /// In fr, this message translates to:
  /// **'janvier'**
  String get moisJanvier;

  /// No description provided for @moisJuillet.
  ///
  /// In fr, this message translates to:
  /// **'juillet'**
  String get moisJuillet;

  /// No description provided for @moisJuin.
  ///
  /// In fr, this message translates to:
  /// **'juin'**
  String get moisJuin;

  /// No description provided for @moisMai.
  ///
  /// In fr, this message translates to:
  /// **'mai'**
  String get moisMai;

  /// No description provided for @moisMars.
  ///
  /// In fr, this message translates to:
  /// **'mars'**
  String get moisMars;

  /// No description provided for @moisNovembre.
  ///
  /// In fr, this message translates to:
  /// **'novembre'**
  String get moisNovembre;

  /// No description provided for @moisOctobre.
  ///
  /// In fr, this message translates to:
  /// **'octobre'**
  String get moisOctobre;

  /// No description provided for @moisPrecedent.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get moisPrecedent;

  /// No description provided for @moisSeptembre.
  ///
  /// In fr, this message translates to:
  /// **'septembre'**
  String get moisSeptembre;

  /// No description provided for @moisSuivant.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get moisSuivant;

  /// No description provided for @moment.
  ///
  /// In fr, this message translates to:
  /// **'Moment'**
  String get moment;

  /// No description provided for @momentPublieEnVotreAbsence.
  ///
  /// In fr, this message translates to:
  /// **'Votre moment a été publié pendant votre absence.'**
  String get momentPublieEnVotreAbsence;

  /// No description provided for @momentSupprime.
  ///
  /// In fr, this message translates to:
  /// **'Moment supprimé.'**
  String get momentSupprime;

  /// No description provided for @motDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get motDePasse;

  /// No description provided for @motDePasseChange.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe changé'**
  String get motDePasseChange;

  /// No description provided for @motDePasseOublie.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get motDePasseOublie;

  /// No description provided for @motDePasseTropSimple.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop simple : choisissez-en un plus long.'**
  String get motDePasseTropSimple;

  /// No description provided for @moutarde.
  ///
  /// In fr, this message translates to:
  /// **'Moutarde'**
  String get moutarde;

  /// No description provided for @musique.
  ///
  /// In fr, this message translates to:
  /// **'Musique'**
  String get musique;

  /// No description provided for @musiqueDj.
  ///
  /// In fr, this message translates to:
  /// **'Musique, DJ'**
  String get musiqueDj;

  /// No description provided for @n1.
  ///
  /// In fr, this message translates to:
  /// **'N°1'**
  String get n1;

  /// No description provided for @n120CaracteresMaximum.
  ///
  /// In fr, this message translates to:
  /// **'120 caractères maximum.'**
  String get n120CaracteresMaximum;

  /// No description provided for @n1Adresse.
  ///
  /// In fr, this message translates to:
  /// **'1 adresse'**
  String get n1Adresse;

  /// No description provided for @n1AdresseConnueParVos.
  ///
  /// In fr, this message translates to:
  /// **'1 adresse connue par vos proches'**
  String get n1AdresseConnueParVos;

  /// No description provided for @n1AdresseGardeePourPlus.
  ///
  /// In fr, this message translates to:
  /// **'1 adresse gardée pour plus tard'**
  String get n1AdresseGardeePourPlus;

  /// No description provided for @n1AdresseOuVousEtes.
  ///
  /// In fr, this message translates to:
  /// **'1 adresse où vous êtes allé'**
  String get n1AdresseOuVousEtes;

  /// No description provided for @n1An.
  ///
  /// In fr, this message translates to:
  /// **'1 an'**
  String get n1An;

  /// No description provided for @n1Avis.
  ///
  /// In fr, this message translates to:
  /// **'1 avis'**
  String get n1Avis;

  /// No description provided for @n1NouvelInstant.
  ///
  /// In fr, this message translates to:
  /// **'1 nouvel Instant'**
  String get n1NouvelInstant;

  /// No description provided for @n1Personne.
  ///
  /// In fr, this message translates to:
  /// **'1 personne'**
  String get n1Personne;

  /// No description provided for @n1PhotoDejaImporteeA.
  ///
  /// In fr, this message translates to:
  /// **'1 photo déjà importée a été ignorée.'**
  String get n1PhotoDejaImporteeA;

  /// No description provided for @n1PhotoSansDateNi.
  ///
  /// In fr, this message translates to:
  /// **'1 photo sans date ni lieu utilisable a été laissée de côté.'**
  String get n1PhotoSansDateNi;

  /// No description provided for @n1PhotoSansPositionRattachee.
  ///
  /// In fr, this message translates to:
  /// **'1 photo sans position, rattachée par l\'heure'**
  String get n1PhotoSansPositionRattachee;

  /// No description provided for @n1Proche.
  ///
  /// In fr, this message translates to:
  /// **'1 proche'**
  String get n1Proche;

  /// No description provided for @n1ProcheYEstAlle.
  ///
  /// In fr, this message translates to:
  /// **'1 proche y est allé'**
  String get n1ProcheYEstAlle;

  /// No description provided for @n1ProcheYRetourne.
  ///
  /// In fr, this message translates to:
  /// **'1 proche y retourne'**
  String get n1ProcheYRetourne;

  /// No description provided for @n1Proposition.
  ///
  /// In fr, this message translates to:
  /// **'1 proposition'**
  String get n1Proposition;

  /// No description provided for @n1Sur2.
  ///
  /// In fr, this message translates to:
  /// **'1 sur 2'**
  String get n1Sur2;

  /// No description provided for @n2AvisMin.
  ///
  /// In fr, this message translates to:
  /// **'2 avis min.'**
  String get n2AvisMin;

  /// No description provided for @n2Sur2.
  ///
  /// In fr, this message translates to:
  /// **'2 sur 2'**
  String get n2Sur2;

  /// No description provided for @n3DerniersMois.
  ///
  /// In fr, this message translates to:
  /// **'3 derniers mois'**
  String get n3DerniersMois;

  /// No description provided for @n60CaracteresAuPlus.
  ///
  /// In fr, this message translates to:
  /// **'60 caractères au plus.'**
  String get n60CaracteresAuPlus;

  /// No description provided for @nAdressesGardeesPourPlus.
  ///
  /// In fr, this message translates to:
  /// **'{n} adresses gardées pour plus tard'**
  String nAdressesGardeesPourPlus(Object n);

  /// No description provided for @nAdressesOuVousEtes.
  ///
  /// In fr, this message translates to:
  /// **'{n} adresses où vous êtes allé'**
  String nAdressesOuVousEtes(Object n);

  /// No description provided for @nAvis.
  ///
  /// In fr, this message translates to:
  /// **'{n} avis'**
  String nAvis(Object n);

  /// No description provided for @nbAdresses.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} adresse} other{{n} adresses}}'**
  String nbAdresses(int n);

  /// No description provided for @nbAutres.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} autre} other{{n} autres}}'**
  String nbAutres(int n);

  /// No description provided for @nbCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} commentaire} other{{n} commentaires}}'**
  String nbCommentaires(int n);

  /// No description provided for @nbHabitues.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} habitué} other{{n} habitués}}'**
  String nbHabitues(int n);

  /// No description provided for @nbInstants.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} Instant} other{{n} Instants}}'**
  String nbInstants(int n);

  /// No description provided for @nbJaime.
  ///
  /// In fr, this message translates to:
  /// **'{n} j\'aime'**
  String nbJaime(int n);

  /// No description provided for @nbListes.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} liste} other{{n} listes}}'**
  String nbListes(int n);

  /// No description provided for @nbMoments.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} moment} other{{n} moments}}'**
  String nbMoments(int n);

  /// No description provided for @nbPaysCiel.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, other{{n} pays}}'**
  String nbPaysCiel(int n);

  /// No description provided for @nbPaysVisites.
  ///
  /// In fr, this message translates to:
  /// **'{n} pays {n, plural, one{visité} other{visités}}'**
  String nbPaysVisites(int n);

  /// No description provided for @nbPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} personne} other{{n} personnes}}'**
  String nbPersonnes(int n);

  /// No description provided for @nbPhotos.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} photo} other{{n} photos}}'**
  String nbPhotos(int n);

  /// No description provided for @nbSouvenirs.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} souvenir} other{{n} souvenirs}}'**
  String nbSouvenirs(int n);

  /// No description provided for @nbTables.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} Table} other{{n} Tables}}'**
  String nbTables(int n);

  /// No description provided for @nbTablesCiel.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} table} other{{n} tables}}'**
  String nbTablesCiel(int n);

  /// No description provided for @nbVilles.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} ville} other{{n} villes}}'**
  String nbVilles(int n);

  /// No description provided for @nbVisites.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} visite} other{{n} visites}}'**
  String nbVisites(int n);

  /// No description provided for @nemeFois.
  ///
  /// In fr, this message translates to:
  /// **'{rang} fois'**
  String nemeFois(Object rang);

  /// No description provided for @nemeFoisIci.
  ///
  /// In fr, this message translates to:
  /// **'{rang} fois ici'**
  String nemeFoisIci(Object rang);

  /// No description provided for @nemeVilleSurLaCarteDe.
  ///
  /// In fr, this message translates to:
  /// **'{rang} ville sur la carte de {pseudo}'**
  String nemeVilleSurLaCarteDe(Object rang, Object pseudo);

  /// No description provided for @nePlusAfficher.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus afficher'**
  String get nePlusAfficher;

  /// No description provided for @nePlusAimerLeCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus aimer le commentaire de {pseudo}'**
  String nePlusAimerLeCommentaire(Object pseudo);

  /// No description provided for @nePlusModifier.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus modifier'**
  String get nePlusModifier;

  /// No description provided for @nePlusRepondre.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus répondre'**
  String get nePlusRepondre;

  /// No description provided for @nePlusSuggerer.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus suggérer'**
  String get nePlusSuggerer;

  /// No description provided for @nePlusSuivre.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus suivre'**
  String get nePlusSuivre;

  /// No description provided for @nePlusSuivrePseudo.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus suivre {pseudo} ?'**
  String nePlusSuivrePseudo(Object pseudo);

  /// No description provided for @neutre.
  ///
  /// In fr, this message translates to:
  /// **'Neutre'**
  String get neutre;

  /// No description provided for @neVerrontPas.
  ///
  /// In fr, this message translates to:
  /// **'Ne verront pas'**
  String get neVerrontPas;

  /// No description provided for @noireCraieJaune.
  ///
  /// In fr, this message translates to:
  /// **'Noire, craie jaune'**
  String get noireCraieJaune;

  /// No description provided for @nom.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get nom;

  /// No description provided for @nomAvecQui.
  ///
  /// In fr, this message translates to:
  /// **'{nom}, avec qui ?'**
  String nomAvecQui(Object nom);

  /// No description provided for @nombreAdresses.
  ///
  /// In fr, this message translates to:
  /// **'{nombre} adresses'**
  String nombreAdresses(Object nombre);

  /// No description provided for @nombreAdressesConnuesParVos.
  ///
  /// In fr, this message translates to:
  /// **'{nombre} adresses connues par vos proches'**
  String nombreAdressesConnuesParVos(Object nombre);

  /// No description provided for @nombreMaxPhotosSouvenirPhotos.
  ///
  /// In fr, this message translates to:
  /// **'{nombreMaxPhotosSouvenir} photos au maximum : retirez-en {enTrop} (touchez la pile, puis ×).'**
  String nombreMaxPhotosSouvenirPhotos(
    Object nombreMaxPhotosSouvenir,
    Object enTrop,
  );

  /// No description provided for @nombreMaxTaguesAuPlus.
  ///
  /// In fr, this message translates to:
  /// **'{nombreMaxTagues} au plus'**
  String nombreMaxTaguesAuPlus(Object nombreMaxTagues);

  /// No description provided for @nombreMembresActifsPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'{nombreMembresActifs} personnes'**
  String nombreMembresActifsPersonnes(Object nombreMembresActifs);

  /// No description provided for @nomDeLaLangue.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get nomDeLaLangue;

  /// No description provided for @nomDuLieu.
  ///
  /// In fr, this message translates to:
  /// **'Nom du lieu'**
  String get nomDuLieu;

  /// No description provided for @nomDUnRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Nom d’un restaurant'**
  String get nomDUnRestaurant;

  /// No description provided for @nomDuRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Nom du restaurant'**
  String get nomDuRestaurant;

  /// No description provided for @nomDUtilisateur.
  ///
  /// In fr, this message translates to:
  /// **'Nom d\'utilisateur'**
  String get nomDUtilisateur;

  /// No description provided for @nomOuVille.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou ville'**
  String get nomOuVille;

  /// No description provided for @nomRegion.
  ///
  /// In fr, this message translates to:
  /// **'{voyelle, select, oui{{sorte} d’{region}} other{{sorte} de {region}}}'**
  String nomRegion(Object sorte, Object region, String voyelle);

  /// No description provided for @nomRetireDeLaListe.
  ///
  /// In fr, this message translates to:
  /// **'« {nom} » retiré de la liste'**
  String nomRetireDeLaListe(Object nom);

  /// No description provided for @nomsEtNbAutresOntAime.
  ///
  /// In fr, this message translates to:
  /// **'{noms} et {n, plural, one{{n} autre} other{{n} autres}} ont aimé'**
  String nomsEtNbAutresOntAime(Object noms, int n);

  /// No description provided for @nomTableDeNombreMembres.
  ///
  /// In fr, this message translates to:
  /// **'{nom}, Table de {nombreMembres, plural, one{{nombreMembres} personne} other{{nombreMembres} personnes}}, {etatTexte}.'**
  String nomTableDeNombreMembres(
    Object nom,
    int nombreMembres,
    Object etatTexte,
  );

  /// No description provided for @nonVusNouveauxInstants.
  ///
  /// In fr, this message translates to:
  /// **'{nonVus} nouveaux Instants'**
  String nonVusNouveauxInstants(Object nonVus);

  /// No description provided for @nonVusNouvelInstant.
  ///
  /// In fr, this message translates to:
  /// **'{nonVus} nouvel Instant'**
  String nonVusNouvelInstant(Object nonVus);

  /// No description provided for @nosMoments.
  ///
  /// In fr, this message translates to:
  /// **'Nos moments'**
  String get nosMoments;

  /// No description provided for @note.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noteDe.
  ///
  /// In fr, this message translates to:
  /// **'Note de {pseudo}'**
  String noteDe(Object pseudo);

  /// No description provided for @noteNote.
  ///
  /// In fr, this message translates to:
  /// **'note {note}'**
  String noteNote(Object note);

  /// No description provided for @noterUnPlatUnVin.
  ///
  /// In fr, this message translates to:
  /// **'Noter un plat, un vin…'**
  String get noterUnPlatUnVin;

  /// No description provided for @notesDeAuteurPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Notes de {auteurPseudo}'**
  String notesDeAuteurPseudo(Object auteurPseudo);

  /// No description provided for @noteSur5.
  ///
  /// In fr, this message translates to:
  /// **'{note} sur 5'**
  String noteSur5(Object note);

  /// No description provided for @noteYear.
  ///
  /// In fr, this message translates to:
  /// **'Note {year}'**
  String noteYear(Object year);

  /// No description provided for @notifAbonnes.
  ///
  /// In fr, this message translates to:
  /// **'Abonnés'**
  String get notifAbonnes;

  /// No description provided for @notifAbonnesDetail.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel abonné, demande de suivi, demande acceptée'**
  String get notifAbonnesDetail;

  /// No description provided for @notifAvis.
  ///
  /// In fr, this message translates to:
  /// **'Avis'**
  String get notifAvis;

  /// No description provided for @notifAvisDetail.
  ///
  /// In fr, this message translates to:
  /// **'Quand on vous demande votre avis, et les réponses aux vôtres'**
  String get notifAvisDetail;

  /// No description provided for @notifCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires'**
  String get notifCommentaires;

  /// No description provided for @notifCommentairesDetail.
  ///
  /// In fr, this message translates to:
  /// **'Sur vos moments, et les réponses'**
  String get notifCommentairesDetail;

  /// No description provided for @notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsChoixDetail.
  ///
  /// In fr, this message translates to:
  /// **'Ce que Tabl vous envoie sur ce téléphone et les autres'**
  String get notificationsChoixDetail;

  /// No description provided for @notifJaime.
  ///
  /// In fr, this message translates to:
  /// **'J\'aime'**
  String get notifJaime;

  /// No description provided for @notifJaimeDetail.
  ///
  /// In fr, this message translates to:
  /// **'Sur vos moments et vos commentaires'**
  String get notifJaimeDetail;

  /// No description provided for @notifSorties.
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get notifSorties;

  /// No description provided for @notifSortiesDetail.
  ///
  /// In fr, this message translates to:
  /// **'« On y va ? » qu\'on vous propose'**
  String get notifSortiesDetail;

  /// No description provided for @notreHistoire.
  ///
  /// In fr, this message translates to:
  /// **'Notre histoire'**
  String get notreHistoire;

  /// No description provided for @nouveauMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get nouveauMotDePasse;

  /// No description provided for @nouvelleListe.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle liste'**
  String get nouvelleListe;

  /// No description provided for @nouvelles.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles'**
  String get nouvelles;

  /// No description provided for @nouvelleTable.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle Table'**
  String get nouvelleTable;

  /// No description provided for @nouvelleVilleAuteurPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle ville · {auteurPseudo}'**
  String nouvelleVilleAuteurPseudo(Object auteurPseudo);

  /// No description provided for @nPhotosSansPositionRattachees.
  ///
  /// In fr, this message translates to:
  /// **'{n} photos sans position, rattachées par l\'heure'**
  String nPhotosSansPositionRattachees(Object n);

  /// No description provided for @nProchesYRetournent.
  ///
  /// In fr, this message translates to:
  /// **'{n} proches y retournent'**
  String nProchesYRetournent(Object n);

  /// No description provided for @nProchesYSontAlles.
  ///
  /// In fr, this message translates to:
  /// **'{n} proches y sont allés'**
  String nProchesYSontAlles(Object n);

  /// No description provided for @nRang.
  ///
  /// In fr, this message translates to:
  /// **'N°{rang}'**
  String nRang(Object rang);

  /// No description provided for @nStyle.
  ///
  /// In fr, this message translates to:
  /// **'{n} style'**
  String nStyle(Object n);

  /// No description provided for @nStyles.
  ///
  /// In fr, this message translates to:
  /// **'{n} styles'**
  String nStyles(Object n);

  /// No description provided for @objectifPrincipal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif principal'**
  String get objectifPrincipal;

  /// No description provided for @ok.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @onAEnvoyeUnLien.
  ///
  /// In fr, this message translates to:
  /// **'On a envoyé un lien de confirmation à {email}. Cette page se met à jour toute seule dès que tu l\'as confirmé.'**
  String onAEnvoyeUnLien(Object email);

  /// No description provided for @onLaRetrouveDansSupprimees.
  ///
  /// In fr, this message translates to:
  /// **'Vous la retrouverez dans « Listes supprimées », en bas de vos listes.'**
  String get onLaRetrouveDansSupprimees;

  /// No description provided for @ontAime.
  ///
  /// In fr, this message translates to:
  /// **'ont aimé'**
  String get ontAime;

  /// No description provided for @ontAimeVotreCommentaire.
  ///
  /// In fr, this message translates to:
  /// **' ont aimé votre commentaire'**
  String get ontAimeVotreCommentaire;

  /// No description provided for @ontAimeVotreMomentOu.
  ///
  /// In fr, this message translates to:
  /// **' ont aimé votre moment{ou}.'**
  String ontAimeVotreMomentOu(Object ou);

  /// No description provided for @onTEcoute.
  ///
  /// In fr, this message translates to:
  /// **'On t’écoute…'**
  String get onTEcoute;

  /// No description provided for @onYRevient.
  ///
  /// In fr, this message translates to:
  /// **'ON Y REVIENT'**
  String get onYRevient;

  /// No description provided for @onYRevientMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'On y revient'**
  String get onYRevientMajuscule;

  /// No description provided for @onYVa.
  ///
  /// In fr, this message translates to:
  /// **'On y va ?'**
  String get onYVa;

  /// No description provided for @onYVaVariante.
  ///
  /// In fr, this message translates to:
  /// **' : on y va ?'**
  String get onYVaVariante;

  /// No description provided for @options.
  ///
  /// In fr, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @optionsDeLInstant.
  ///
  /// In fr, this message translates to:
  /// **'Options de l\'Instant'**
  String get optionsDeLInstant;

  /// No description provided for @ordreDeLaListe.
  ///
  /// In fr, this message translates to:
  /// **'Ordre de la liste'**
  String get ordreDeLaListe;

  /// No description provided for @organisation.
  ///
  /// In fr, this message translates to:
  /// **'Organisation'**
  String get organisation;

  /// No description provided for @organisationNbMessages.
  ///
  /// In fr, this message translates to:
  /// **'Organisation · {n, plural, one{{n} message} other{{n} messages}}'**
  String organisationNbMessages(int n);

  /// No description provided for @ou.
  ///
  /// In fr, this message translates to:
  /// **'Ou'**
  String get ou;

  /// No description provided for @ouCherchezVous.
  ///
  /// In fr, this message translates to:
  /// **'Où cherchez-vous ?'**
  String get ouCherchezVous;

  /// No description provided for @ouEtiezVous.
  ///
  /// In fr, this message translates to:
  /// **'Où étiez-vous ?'**
  String get ouEtiezVous;

  /// No description provided for @ouEtaitCe.
  ///
  /// In fr, this message translates to:
  /// **'Où était-ce ?'**
  String get ouEtaitCe;

  /// No description provided for @ouiVasY.
  ///
  /// In fr, this message translates to:
  /// **'Oui, vas-y'**
  String get ouiVasY;

  /// No description provided for @ouSontAllesCeuxQue.
  ///
  /// In fr, this message translates to:
  /// **'Où sont allés ceux que vous suivez ce mois-ci'**
  String get ouSontAllesCeuxQue;

  /// No description provided for @ouVariante.
  ///
  /// In fr, this message translates to:
  /// **'Où'**
  String get ouVariante;

  /// No description provided for @ouvrirLaFiche.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la fiche'**
  String get ouvrirLaFiche;

  /// No description provided for @ouvrirLesReglages.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les Réglages'**
  String get ouvrirLesReglages;

  /// No description provided for @parCuisine.
  ///
  /// In fr, this message translates to:
  /// **'Par cuisine'**
  String get parCuisine;

  /// No description provided for @parEcrit.
  ///
  /// In fr, this message translates to:
  /// **'Par écrit'**
  String get parEcrit;

  /// No description provided for @parking.
  ///
  /// In fr, this message translates to:
  /// **'Parking'**
  String get parking;

  /// No description provided for @parmiLesPalierLesMieux.
  ///
  /// In fr, this message translates to:
  /// **'Parmi les {palier} % les mieux notés {parmi}.'**
  String parmiLesPalierLesMieux(Object palier, Object parmi);

  /// No description provided for @partagezLaVideoDUn.
  ///
  /// In fr, this message translates to:
  /// **'Partagez la vidéo d’un restaurant vers Tabl : il rejoint vos Envies.'**
  String get partagezLaVideoDUn;

  /// No description provided for @partagezLesBonnesAdressesAvec.
  ///
  /// In fr, this message translates to:
  /// **'Partagez les bonnes adresses avec '**
  String get partagezLesBonnesAdressesAvec;

  /// No description provided for @parVille.
  ///
  /// In fr, this message translates to:
  /// **'Par ville'**
  String get parVille;

  /// No description provided for @pasAuRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Pas au restaurant'**
  String get pasAuRestaurant;

  /// No description provided for @pasClair.
  ///
  /// In fr, this message translates to:
  /// **'Pas clair'**
  String get pasClair;

  /// No description provided for @pasDAccord.
  ///
  /// In fr, this message translates to:
  /// **'Pas d’accord'**
  String get pasDAccord;

  /// No description provided for @pasDansTabl.
  ///
  /// In fr, this message translates to:
  /// **'Pas dans Tabl ?'**
  String get pasDansTabl;

  /// No description provided for @pasDansTablSeul.
  ///
  /// In fr, this message translates to:
  /// **'Pas dans Tabl'**
  String get pasDansTablSeul;

  /// No description provided for @pasDeNote.
  ///
  /// In fr, this message translates to:
  /// **'pas de note'**
  String get pasDeNote;

  /// No description provided for @pasDeReseauVotreMoment.
  ///
  /// In fr, this message translates to:
  /// **'Pas de réseau. Votre moment est gardé sur ce téléphone ; rien n\'a été envoyé.'**
  String get pasDeReseauVotreMoment;

  /// No description provided for @pasEncoreDeCompte.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte ?'**
  String get pasEncoreDeCompte;

  /// No description provided for @pasEncoreDeVilleIci.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de ville ici.'**
  String get pasEncoreDeVilleIci;

  /// No description provided for @passe.
  ///
  /// In fr, this message translates to:
  /// **'Passé'**
  String get passe;

  /// No description provided for @passer.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get passer;

  /// No description provided for @pays.
  ///
  /// In fr, this message translates to:
  /// **'PAYS'**
  String get pays;

  /// No description provided for @paysAfghanistan.
  ///
  /// In fr, this message translates to:
  /// **'Afghanistan'**
  String get paysAfghanistan;

  /// No description provided for @paysAfriqueDuSud.
  ///
  /// In fr, this message translates to:
  /// **'Afrique du Sud'**
  String get paysAfriqueDuSud;

  /// No description provided for @paysAkrotiriSovereignBaseArea.
  ///
  /// In fr, this message translates to:
  /// **'Akrotiri Sovereign Base Area'**
  String get paysAkrotiriSovereignBaseArea;

  /// No description provided for @paysAland.
  ///
  /// In fr, this message translates to:
  /// **'Åland'**
  String get paysAland;

  /// No description provided for @paysAlbanie.
  ///
  /// In fr, this message translates to:
  /// **'Albanie'**
  String get paysAlbanie;

  /// No description provided for @paysAlgerie.
  ///
  /// In fr, this message translates to:
  /// **'Algérie'**
  String get paysAlgerie;

  /// No description provided for @paysAllemagne.
  ///
  /// In fr, this message translates to:
  /// **'Allemagne'**
  String get paysAllemagne;

  /// No description provided for @paysAndorre.
  ///
  /// In fr, this message translates to:
  /// **'Andorre'**
  String get paysAndorre;

  /// No description provided for @paysAngola.
  ///
  /// In fr, this message translates to:
  /// **'Angola'**
  String get paysAngola;

  /// No description provided for @paysAnguilla.
  ///
  /// In fr, this message translates to:
  /// **'Anguilla'**
  String get paysAnguilla;

  /// No description provided for @paysAntarctique.
  ///
  /// In fr, this message translates to:
  /// **'Antarctique'**
  String get paysAntarctique;

  /// No description provided for @paysAntiguaEtBarbuda.
  ///
  /// In fr, this message translates to:
  /// **'Antigua-et-Barbuda'**
  String get paysAntiguaEtBarbuda;

  /// No description provided for @paysArabieSaoudite.
  ///
  /// In fr, this message translates to:
  /// **'Arabie saoudite'**
  String get paysArabieSaoudite;

  /// No description provided for @paysArgentine.
  ///
  /// In fr, this message translates to:
  /// **'Argentine'**
  String get paysArgentine;

  /// No description provided for @paysArmenie.
  ///
  /// In fr, this message translates to:
  /// **'Arménie'**
  String get paysArmenie;

  /// No description provided for @paysAruba.
  ///
  /// In fr, this message translates to:
  /// **'Aruba'**
  String get paysAruba;

  /// No description provided for @paysAustralie.
  ///
  /// In fr, this message translates to:
  /// **'Australie'**
  String get paysAustralie;

  /// No description provided for @paysAutriche.
  ///
  /// In fr, this message translates to:
  /// **'Autriche'**
  String get paysAutriche;

  /// No description provided for @paysAzerbaidjan.
  ///
  /// In fr, this message translates to:
  /// **'Azerbaïdjan'**
  String get paysAzerbaidjan;

  /// No description provided for @paysBahamas.
  ///
  /// In fr, this message translates to:
  /// **'Bahamas'**
  String get paysBahamas;

  /// No description provided for @paysBahrein.
  ///
  /// In fr, this message translates to:
  /// **'Bahreïn'**
  String get paysBahrein;

  /// No description provided for @paysBangladesh.
  ///
  /// In fr, this message translates to:
  /// **'Bangladesh'**
  String get paysBangladesh;

  /// No description provided for @paysBarbade.
  ///
  /// In fr, this message translates to:
  /// **'Barbade'**
  String get paysBarbade;

  /// No description provided for @paysBaykonurCosmodrome.
  ///
  /// In fr, this message translates to:
  /// **'Baykonur Cosmodrome'**
  String get paysBaykonurCosmodrome;

  /// No description provided for @paysBelgique.
  ///
  /// In fr, this message translates to:
  /// **'Belgique'**
  String get paysBelgique;

  /// No description provided for @paysBelize.
  ///
  /// In fr, this message translates to:
  /// **'Belize'**
  String get paysBelize;

  /// No description provided for @paysBenin.
  ///
  /// In fr, this message translates to:
  /// **'Bénin'**
  String get paysBenin;

  /// No description provided for @paysBermudes.
  ///
  /// In fr, this message translates to:
  /// **'Bermudes'**
  String get paysBermudes;

  /// No description provided for @paysBhoutan.
  ///
  /// In fr, this message translates to:
  /// **'Bhoutan'**
  String get paysBhoutan;

  /// No description provided for @paysBielorussie.
  ///
  /// In fr, this message translates to:
  /// **'Biélorussie'**
  String get paysBielorussie;

  /// No description provided for @paysBilan.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{pays} other{pays}}'**
  String paysBilan(int n);

  /// No description provided for @paysBirmanie.
  ///
  /// In fr, this message translates to:
  /// **'Birmanie'**
  String get paysBirmanie;

  /// No description provided for @paysBolivie.
  ///
  /// In fr, this message translates to:
  /// **'Bolivie'**
  String get paysBolivie;

  /// No description provided for @paysBosnieHerzegovine.
  ///
  /// In fr, this message translates to:
  /// **'Bosnie-Herzégovine'**
  String get paysBosnieHerzegovine;

  /// No description provided for @paysBotswana.
  ///
  /// In fr, this message translates to:
  /// **'Botswana'**
  String get paysBotswana;

  /// No description provided for @paysBresil.
  ///
  /// In fr, this message translates to:
  /// **'Brésil'**
  String get paysBresil;

  /// No description provided for @paysBrunei.
  ///
  /// In fr, this message translates to:
  /// **'Brunei'**
  String get paysBrunei;

  /// No description provided for @paysBulgarie.
  ///
  /// In fr, this message translates to:
  /// **'Bulgarie'**
  String get paysBulgarie;

  /// No description provided for @paysBurkinaFaso.
  ///
  /// In fr, this message translates to:
  /// **'Burkina Faso'**
  String get paysBurkinaFaso;

  /// No description provided for @paysBurundi.
  ///
  /// In fr, this message translates to:
  /// **'Burundi'**
  String get paysBurundi;

  /// No description provided for @paysCambodge.
  ///
  /// In fr, this message translates to:
  /// **'Cambodge'**
  String get paysCambodge;

  /// No description provided for @paysCameroun.
  ///
  /// In fr, this message translates to:
  /// **'Cameroun'**
  String get paysCameroun;

  /// No description provided for @paysCanada.
  ///
  /// In fr, this message translates to:
  /// **'Canada'**
  String get paysCanada;

  /// No description provided for @paysCapVert.
  ///
  /// In fr, this message translates to:
  /// **'Cap-Vert'**
  String get paysCapVert;

  /// No description provided for @paysChili.
  ///
  /// In fr, this message translates to:
  /// **'Chili'**
  String get paysChili;

  /// No description provided for @paysChine.
  ///
  /// In fr, this message translates to:
  /// **'Chine'**
  String get paysChine;

  /// No description provided for @paysChypre.
  ///
  /// In fr, this message translates to:
  /// **'Chypre'**
  String get paysChypre;

  /// No description provided for @paysChypreDuNord.
  ///
  /// In fr, this message translates to:
  /// **'Chypre du Nord'**
  String get paysChypreDuNord;

  /// No description provided for @paysCiteDuVatican.
  ///
  /// In fr, this message translates to:
  /// **'Cité du Vatican'**
  String get paysCiteDuVatican;

  /// No description provided for @paysClippertonIsland.
  ///
  /// In fr, this message translates to:
  /// **'Clipperton Island'**
  String get paysClippertonIsland;

  /// No description provided for @paysColombie.
  ///
  /// In fr, this message translates to:
  /// **'Colombie'**
  String get paysColombie;

  /// No description provided for @paysComores.
  ///
  /// In fr, this message translates to:
  /// **'Comores'**
  String get paysComores;

  /// No description provided for @paysCoralSeaIslands.
  ///
  /// In fr, this message translates to:
  /// **'Coral Sea Islands'**
  String get paysCoralSeaIslands;

  /// No description provided for @paysCoreeDuNord.
  ///
  /// In fr, this message translates to:
  /// **'Corée du Nord'**
  String get paysCoreeDuNord;

  /// No description provided for @paysCoreeDuSud.
  ///
  /// In fr, this message translates to:
  /// **'Corée du Sud'**
  String get paysCoreeDuSud;

  /// No description provided for @paysCostaRica.
  ///
  /// In fr, this message translates to:
  /// **'Costa Rica'**
  String get paysCostaRica;

  /// No description provided for @paysCoteDIvoire.
  ///
  /// In fr, this message translates to:
  /// **'Côte d\'Ivoire'**
  String get paysCoteDIvoire;

  /// No description provided for @paysCroatie.
  ///
  /// In fr, this message translates to:
  /// **'Croatie'**
  String get paysCroatie;

  /// No description provided for @paysCuba.
  ///
  /// In fr, this message translates to:
  /// **'Cuba'**
  String get paysCuba;

  /// No description provided for @paysCuracao.
  ///
  /// In fr, this message translates to:
  /// **'Curaçao'**
  String get paysCuracao;

  /// No description provided for @paysDanemark.
  ///
  /// In fr, this message translates to:
  /// **'Danemark'**
  String get paysDanemark;

  /// No description provided for @paysDhekeliaSovereignBaseArea.
  ///
  /// In fr, this message translates to:
  /// **'Dhekelia Sovereign Base Area'**
  String get paysDhekeliaSovereignBaseArea;

  /// No description provided for @paysDjibouti.
  ///
  /// In fr, this message translates to:
  /// **'Djibouti'**
  String get paysDjibouti;

  /// No description provided for @paysDominique.
  ///
  /// In fr, this message translates to:
  /// **'Dominique'**
  String get paysDominique;

  /// No description provided for @paysEgypte.
  ///
  /// In fr, this message translates to:
  /// **'Égypte'**
  String get paysEgypte;

  /// No description provided for @paysEmiratsArabesUnis.
  ///
  /// In fr, this message translates to:
  /// **'Émirats arabes unis'**
  String get paysEmiratsArabesUnis;

  /// No description provided for @paysEquateur.
  ///
  /// In fr, this message translates to:
  /// **'Équateur'**
  String get paysEquateur;

  /// No description provided for @paysErythree.
  ///
  /// In fr, this message translates to:
  /// **'Érythrée'**
  String get paysErythree;

  /// No description provided for @paysEspagne.
  ///
  /// In fr, this message translates to:
  /// **'Espagne'**
  String get paysEspagne;

  /// No description provided for @paysEstonie.
  ///
  /// In fr, this message translates to:
  /// **'Estonie'**
  String get paysEstonie;

  /// No description provided for @paysEswatini.
  ///
  /// In fr, this message translates to:
  /// **'Eswatini'**
  String get paysEswatini;

  /// No description provided for @paysEtatsFederesDeMicronesie.
  ///
  /// In fr, this message translates to:
  /// **'États fédérés de Micronésie'**
  String get paysEtatsFederesDeMicronesie;

  /// No description provided for @paysEtatsUnis.
  ///
  /// In fr, this message translates to:
  /// **'États-Unis'**
  String get paysEtatsUnis;

  /// No description provided for @paysEthiopie.
  ///
  /// In fr, this message translates to:
  /// **'Éthiopie'**
  String get paysEthiopie;

  /// No description provided for @paysFidji.
  ///
  /// In fr, this message translates to:
  /// **'Fidji'**
  String get paysFidji;

  /// No description provided for @paysFinlande.
  ///
  /// In fr, this message translates to:
  /// **'Finlande'**
  String get paysFinlande;

  /// No description provided for @paysFrance.
  ///
  /// In fr, this message translates to:
  /// **'France'**
  String get paysFrance;

  /// No description provided for @paysGabon.
  ///
  /// In fr, this message translates to:
  /// **'Gabon'**
  String get paysGabon;

  /// No description provided for @paysGambie.
  ///
  /// In fr, this message translates to:
  /// **'Gambie'**
  String get paysGambie;

  /// No description provided for @paysGeorgie.
  ///
  /// In fr, this message translates to:
  /// **'Géorgie'**
  String get paysGeorgie;

  /// No description provided for @paysGeorgieDuSudEtLesIlesSandwichDuSud.
  ///
  /// In fr, this message translates to:
  /// **'Géorgie du Sud-et-les Îles Sandwich du Sud'**
  String get paysGeorgieDuSudEtLesIlesSandwichDuSud;

  /// No description provided for @paysGhana.
  ///
  /// In fr, this message translates to:
  /// **'Ghana'**
  String get paysGhana;

  /// No description provided for @paysGibraltar.
  ///
  /// In fr, this message translates to:
  /// **'Gibraltar'**
  String get paysGibraltar;

  /// No description provided for @paysGlacierDeSiachen.
  ///
  /// In fr, this message translates to:
  /// **'glacier de Siachen'**
  String get paysGlacierDeSiachen;

  /// No description provided for @paysGrece.
  ///
  /// In fr, this message translates to:
  /// **'Grèce'**
  String get paysGrece;

  /// No description provided for @paysGrenade.
  ///
  /// In fr, this message translates to:
  /// **'Grenade'**
  String get paysGrenade;

  /// No description provided for @paysGroenland.
  ///
  /// In fr, this message translates to:
  /// **'Groenland'**
  String get paysGroenland;

  /// No description provided for @paysGuam.
  ///
  /// In fr, this message translates to:
  /// **'Guam'**
  String get paysGuam;

  /// No description provided for @paysGuatemala.
  ///
  /// In fr, this message translates to:
  /// **'Guatemala'**
  String get paysGuatemala;

  /// No description provided for @paysGuernesey.
  ///
  /// In fr, this message translates to:
  /// **'Guernesey'**
  String get paysGuernesey;

  /// No description provided for @paysGuinee.
  ///
  /// In fr, this message translates to:
  /// **'Guinée'**
  String get paysGuinee;

  /// No description provided for @paysGuineeBissau.
  ///
  /// In fr, this message translates to:
  /// **'Guinée-Bissau'**
  String get paysGuineeBissau;

  /// No description provided for @paysGuineeEquatoriale.
  ///
  /// In fr, this message translates to:
  /// **'Guinée équatoriale'**
  String get paysGuineeEquatoriale;

  /// No description provided for @paysGuyana.
  ///
  /// In fr, this message translates to:
  /// **'Guyana'**
  String get paysGuyana;

  /// No description provided for @paysHaiti.
  ///
  /// In fr, this message translates to:
  /// **'Haïti'**
  String get paysHaiti;

  /// No description provided for @paysHonduras.
  ///
  /// In fr, this message translates to:
  /// **'Honduras'**
  String get paysHonduras;

  /// No description provided for @paysHongKong.
  ///
  /// In fr, this message translates to:
  /// **'Hong Kong'**
  String get paysHongKong;

  /// No description provided for @paysHongrie.
  ///
  /// In fr, this message translates to:
  /// **'Hongrie'**
  String get paysHongrie;

  /// No description provided for @paysIleDeMan.
  ///
  /// In fr, this message translates to:
  /// **'île de Man'**
  String get paysIleDeMan;

  /// No description provided for @paysIleNorfolk.
  ///
  /// In fr, this message translates to:
  /// **'Île Norfolk'**
  String get paysIleNorfolk;

  /// No description provided for @paysIlesAshmoreEtCartier.
  ///
  /// In fr, this message translates to:
  /// **'Îles Ashmore-et-Cartier'**
  String get paysIlesAshmoreEtCartier;

  /// No description provided for @paysIlesCaimans.
  ///
  /// In fr, this message translates to:
  /// **'îles Caïmans'**
  String get paysIlesCaimans;

  /// No description provided for @paysIlesCook.
  ///
  /// In fr, this message translates to:
  /// **'Îles Cook'**
  String get paysIlesCook;

  /// No description provided for @paysIlesFeroe.
  ///
  /// In fr, this message translates to:
  /// **'îles Féroé'**
  String get paysIlesFeroe;

  /// No description provided for @paysIlesHeardEtMacdonald.
  ///
  /// In fr, this message translates to:
  /// **'îles Heard-et-MacDonald'**
  String get paysIlesHeardEtMacdonald;

  /// No description provided for @paysIlesMalouines.
  ///
  /// In fr, this message translates to:
  /// **'îles Malouines'**
  String get paysIlesMalouines;

  /// No description provided for @paysIlesMariannesDuNord.
  ///
  /// In fr, this message translates to:
  /// **'îles Mariannes du Nord'**
  String get paysIlesMariannesDuNord;

  /// No description provided for @paysIlesMarshall.
  ///
  /// In fr, this message translates to:
  /// **'Îles Marshall'**
  String get paysIlesMarshall;

  /// No description provided for @paysIlesPitcairn.
  ///
  /// In fr, this message translates to:
  /// **'Iles Pitcairn'**
  String get paysIlesPitcairn;

  /// No description provided for @paysIlesSalomon.
  ///
  /// In fr, this message translates to:
  /// **'Îles Salomon'**
  String get paysIlesSalomon;

  /// No description provided for @paysIlesTurquesEtCaiques.
  ///
  /// In fr, this message translates to:
  /// **'îles Turques-et-Caïques'**
  String get paysIlesTurquesEtCaiques;

  /// No description provided for @paysIlesViergesBritanniques.
  ///
  /// In fr, this message translates to:
  /// **'îles Vierges britanniques'**
  String get paysIlesViergesBritanniques;

  /// No description provided for @paysIlesViergesDesEtatsUnis.
  ///
  /// In fr, this message translates to:
  /// **'îles Vierges des États-Unis'**
  String get paysIlesViergesDesEtatsUnis;

  /// No description provided for @paysInde.
  ///
  /// In fr, this message translates to:
  /// **'Inde'**
  String get paysInde;

  /// No description provided for @paysIndonesie.
  ///
  /// In fr, this message translates to:
  /// **'Indonésie'**
  String get paysIndonesie;

  /// No description provided for @paysIrak.
  ///
  /// In fr, this message translates to:
  /// **'Irak'**
  String get paysIrak;

  /// No description provided for @paysIran.
  ///
  /// In fr, this message translates to:
  /// **'Iran'**
  String get paysIran;

  /// No description provided for @paysIrlande.
  ///
  /// In fr, this message translates to:
  /// **'Irlande'**
  String get paysIrlande;

  /// No description provided for @paysIslande.
  ///
  /// In fr, this message translates to:
  /// **'Islande'**
  String get paysIslande;

  /// No description provided for @paysIsrael.
  ///
  /// In fr, this message translates to:
  /// **'Israël'**
  String get paysIsrael;

  /// No description provided for @paysItalie.
  ///
  /// In fr, this message translates to:
  /// **'Italie'**
  String get paysItalie;

  /// No description provided for @paysJamaique.
  ///
  /// In fr, this message translates to:
  /// **'Jamaïque'**
  String get paysJamaique;

  /// No description provided for @paysJapon.
  ///
  /// In fr, this message translates to:
  /// **'Japon'**
  String get paysJapon;

  /// No description provided for @paysJersey.
  ///
  /// In fr, this message translates to:
  /// **'Jersey'**
  String get paysJersey;

  /// No description provided for @paysJordanie.
  ///
  /// In fr, this message translates to:
  /// **'Jordanie'**
  String get paysJordanie;

  /// No description provided for @paysKazakhstan.
  ///
  /// In fr, this message translates to:
  /// **'Kazakhstan'**
  String get paysKazakhstan;

  /// No description provided for @paysKenya.
  ///
  /// In fr, this message translates to:
  /// **'Kenya'**
  String get paysKenya;

  /// No description provided for @paysKirghizistan.
  ///
  /// In fr, this message translates to:
  /// **'Kirghizistan'**
  String get paysKirghizistan;

  /// No description provided for @paysKiribati.
  ///
  /// In fr, this message translates to:
  /// **'Kiribati'**
  String get paysKiribati;

  /// No description provided for @paysKosovo.
  ///
  /// In fr, this message translates to:
  /// **'Kosovo'**
  String get paysKosovo;

  /// No description provided for @paysKoweit.
  ///
  /// In fr, this message translates to:
  /// **'Koweït'**
  String get paysKoweit;

  /// No description provided for @paysLaos.
  ///
  /// In fr, this message translates to:
  /// **'Laos'**
  String get paysLaos;

  /// No description provided for @paysLesotho.
  ///
  /// In fr, this message translates to:
  /// **'Lesotho'**
  String get paysLesotho;

  /// No description provided for @paysLettonie.
  ///
  /// In fr, this message translates to:
  /// **'Lettonie'**
  String get paysLettonie;

  /// No description provided for @paysLiban.
  ///
  /// In fr, this message translates to:
  /// **'Liban'**
  String get paysLiban;

  /// No description provided for @paysLiberia.
  ///
  /// In fr, this message translates to:
  /// **'Liberia'**
  String get paysLiberia;

  /// No description provided for @paysLibye.
  ///
  /// In fr, this message translates to:
  /// **'Libye'**
  String get paysLibye;

  /// No description provided for @paysLiechtenstein.
  ///
  /// In fr, this message translates to:
  /// **'Liechtenstein'**
  String get paysLiechtenstein;

  /// No description provided for @paysLituanie.
  ///
  /// In fr, this message translates to:
  /// **'Lituanie'**
  String get paysLituanie;

  /// No description provided for @paysLuxembourg.
  ///
  /// In fr, this message translates to:
  /// **'Luxembourg'**
  String get paysLuxembourg;

  /// No description provided for @paysMacao.
  ///
  /// In fr, this message translates to:
  /// **'Macao'**
  String get paysMacao;

  /// No description provided for @paysMacedoineDuNord.
  ///
  /// In fr, this message translates to:
  /// **'Macédoine du Nord'**
  String get paysMacedoineDuNord;

  /// No description provided for @paysMadagascar.
  ///
  /// In fr, this message translates to:
  /// **'Madagascar'**
  String get paysMadagascar;

  /// No description provided for @paysMalaisie.
  ///
  /// In fr, this message translates to:
  /// **'Malaisie'**
  String get paysMalaisie;

  /// No description provided for @paysMalawi.
  ///
  /// In fr, this message translates to:
  /// **'Malawi'**
  String get paysMalawi;

  /// No description provided for @paysMaldives.
  ///
  /// In fr, this message translates to:
  /// **'Maldives'**
  String get paysMaldives;

  /// No description provided for @paysMali.
  ///
  /// In fr, this message translates to:
  /// **'Mali'**
  String get paysMali;

  /// No description provided for @paysMalte.
  ///
  /// In fr, this message translates to:
  /// **'Malte'**
  String get paysMalte;

  /// No description provided for @paysMaroc.
  ///
  /// In fr, this message translates to:
  /// **'Maroc'**
  String get paysMaroc;

  /// No description provided for @paysMaurice.
  ///
  /// In fr, this message translates to:
  /// **'Maurice'**
  String get paysMaurice;

  /// No description provided for @paysMauritanie.
  ///
  /// In fr, this message translates to:
  /// **'Mauritanie'**
  String get paysMauritanie;

  /// No description provided for @paysMexique.
  ///
  /// In fr, this message translates to:
  /// **'Mexique'**
  String get paysMexique;

  /// No description provided for @paysMoldavie.
  ///
  /// In fr, this message translates to:
  /// **'Moldavie'**
  String get paysMoldavie;

  /// No description provided for @paysMonaco.
  ///
  /// In fr, this message translates to:
  /// **'Monaco'**
  String get paysMonaco;

  /// No description provided for @paysMongolie.
  ///
  /// In fr, this message translates to:
  /// **'Mongolie'**
  String get paysMongolie;

  /// No description provided for @paysMontenegro.
  ///
  /// In fr, this message translates to:
  /// **'Monténégro'**
  String get paysMontenegro;

  /// No description provided for @paysMontserrat.
  ///
  /// In fr, this message translates to:
  /// **'Montserrat'**
  String get paysMontserrat;

  /// No description provided for @paysMozambique.
  ///
  /// In fr, this message translates to:
  /// **'Mozambique'**
  String get paysMozambique;

  /// No description provided for @paysNamibie.
  ///
  /// In fr, this message translates to:
  /// **'Namibie'**
  String get paysNamibie;

  /// No description provided for @paysNauru.
  ///
  /// In fr, this message translates to:
  /// **'Nauru'**
  String get paysNauru;

  /// No description provided for @paysNepal.
  ///
  /// In fr, this message translates to:
  /// **'Népal'**
  String get paysNepal;

  /// No description provided for @paysNicaragua.
  ///
  /// In fr, this message translates to:
  /// **'Nicaragua'**
  String get paysNicaragua;

  /// No description provided for @paysNiger.
  ///
  /// In fr, this message translates to:
  /// **'Niger'**
  String get paysNiger;

  /// No description provided for @paysNigeria.
  ///
  /// In fr, this message translates to:
  /// **'Nigeria'**
  String get paysNigeria;

  /// No description provided for @paysNiue.
  ///
  /// In fr, this message translates to:
  /// **'Niue'**
  String get paysNiue;

  /// No description provided for @paysNorvege.
  ///
  /// In fr, this message translates to:
  /// **'Norvège'**
  String get paysNorvege;

  /// No description provided for @paysNouvelleCaledonie.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle-Calédonie'**
  String get paysNouvelleCaledonie;

  /// No description provided for @paysNouvelleZelande.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle-Zélande'**
  String get paysNouvelleZelande;

  /// No description provided for @paysOman.
  ///
  /// In fr, this message translates to:
  /// **'Oman'**
  String get paysOman;

  /// No description provided for @paysOuganda.
  ///
  /// In fr, this message translates to:
  /// **'Ouganda'**
  String get paysOuganda;

  /// No description provided for @paysOuzbekistan.
  ///
  /// In fr, this message translates to:
  /// **'Ouzbékistan'**
  String get paysOuzbekistan;

  /// No description provided for @paysPakistan.
  ///
  /// In fr, this message translates to:
  /// **'Pakistan'**
  String get paysPakistan;

  /// No description provided for @paysPalaos.
  ///
  /// In fr, this message translates to:
  /// **'Palaos'**
  String get paysPalaos;

  /// No description provided for @paysPalestine.
  ///
  /// In fr, this message translates to:
  /// **'Palestine'**
  String get paysPalestine;

  /// No description provided for @paysPanama.
  ///
  /// In fr, this message translates to:
  /// **'Panama'**
  String get paysPanama;

  /// No description provided for @paysPapouasieNouvelleGuinee.
  ///
  /// In fr, this message translates to:
  /// **'Papouasie-Nouvelle-Guinée'**
  String get paysPapouasieNouvelleGuinee;

  /// No description provided for @paysParaguay.
  ///
  /// In fr, this message translates to:
  /// **'Paraguay'**
  String get paysParaguay;

  /// No description provided for @paysPaysBas.
  ///
  /// In fr, this message translates to:
  /// **'Pays-Bas'**
  String get paysPaysBas;

  /// No description provided for @paysPerou.
  ///
  /// In fr, this message translates to:
  /// **'Pérou'**
  String get paysPerou;

  /// No description provided for @paysPhilippines.
  ///
  /// In fr, this message translates to:
  /// **'Philippines'**
  String get paysPhilippines;

  /// No description provided for @paysPologne.
  ///
  /// In fr, this message translates to:
  /// **'Pologne'**
  String get paysPologne;

  /// No description provided for @paysPolynesieFrancaise.
  ///
  /// In fr, this message translates to:
  /// **'Polynésie française'**
  String get paysPolynesieFrancaise;

  /// No description provided for @paysPortoRico.
  ///
  /// In fr, this message translates to:
  /// **'Porto Rico'**
  String get paysPortoRico;

  /// No description provided for @paysPortugal.
  ///
  /// In fr, this message translates to:
  /// **'Portugal'**
  String get paysPortugal;

  /// No description provided for @paysQatar.
  ///
  /// In fr, this message translates to:
  /// **'Qatar'**
  String get paysQatar;

  /// No description provided for @paysRepubliqueCentrafricaine.
  ///
  /// In fr, this message translates to:
  /// **'République centrafricaine'**
  String get paysRepubliqueCentrafricaine;

  /// No description provided for @paysRepubliqueDemocratiqueDuCongo.
  ///
  /// In fr, this message translates to:
  /// **'République démocratique du Congo'**
  String get paysRepubliqueDemocratiqueDuCongo;

  /// No description provided for @paysRepubliqueDominicaine.
  ///
  /// In fr, this message translates to:
  /// **'République dominicaine'**
  String get paysRepubliqueDominicaine;

  /// No description provided for @paysRepubliqueDuCongo.
  ///
  /// In fr, this message translates to:
  /// **'République du Congo'**
  String get paysRepubliqueDuCongo;

  /// No description provided for @paysRoumanie.
  ///
  /// In fr, this message translates to:
  /// **'Roumanie'**
  String get paysRoumanie;

  /// No description provided for @paysRoyaumeUni.
  ///
  /// In fr, this message translates to:
  /// **'Royaume-Uni'**
  String get paysRoyaumeUni;

  /// No description provided for @paysRussie.
  ///
  /// In fr, this message translates to:
  /// **'Russie'**
  String get paysRussie;

  /// No description provided for @paysRwanda.
  ///
  /// In fr, this message translates to:
  /// **'Rwanda'**
  String get paysRwanda;

  /// No description provided for @paysSaharaOccidental.
  ///
  /// In fr, this message translates to:
  /// **'Sahara occidental'**
  String get paysSaharaOccidental;

  /// No description provided for @paysSaintBarthelemy.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Barthélemy'**
  String get paysSaintBarthelemy;

  /// No description provided for @paysSaintChristopheEtNieves.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Christophe-et-Niévès'**
  String get paysSaintChristopheEtNieves;

  /// No description provided for @paysSainteHelene.
  ///
  /// In fr, this message translates to:
  /// **'Sainte-Hélène'**
  String get paysSainteHelene;

  /// No description provided for @paysSainteLucie.
  ///
  /// In fr, this message translates to:
  /// **'Sainte-Lucie'**
  String get paysSainteLucie;

  /// No description provided for @paysSaintMarin.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Marin'**
  String get paysSaintMarin;

  /// No description provided for @paysSaintMartin.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Martin'**
  String get paysSaintMartin;

  /// No description provided for @paysSaintPierreEtMiquelon.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Pierre-et-Miquelon'**
  String get paysSaintPierreEtMiquelon;

  /// No description provided for @paysSaintVincentEtLesGrenadines.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Vincent-et-les-Grenadines'**
  String get paysSaintVincentEtLesGrenadines;

  /// No description provided for @paysSalvador.
  ///
  /// In fr, this message translates to:
  /// **'Salvador'**
  String get paysSalvador;

  /// No description provided for @paysSamoa.
  ///
  /// In fr, this message translates to:
  /// **'Samoa'**
  String get paysSamoa;

  /// No description provided for @paysSamoaAmericaines.
  ///
  /// In fr, this message translates to:
  /// **'Samoa américaines'**
  String get paysSamoaAmericaines;

  /// No description provided for @paysSaoTomeEtPrincipe.
  ///
  /// In fr, this message translates to:
  /// **'Sao Tomé-et-Principe'**
  String get paysSaoTomeEtPrincipe;

  /// No description provided for @paysSenegal.
  ///
  /// In fr, this message translates to:
  /// **'Sénégal'**
  String get paysSenegal;

  /// No description provided for @paysSerbie.
  ///
  /// In fr, this message translates to:
  /// **'Serbie'**
  String get paysSerbie;

  /// No description provided for @paysSeychelles.
  ///
  /// In fr, this message translates to:
  /// **'Seychelles'**
  String get paysSeychelles;

  /// No description provided for @paysSierraLeone.
  ///
  /// In fr, this message translates to:
  /// **'Sierra Leone'**
  String get paysSierraLeone;

  /// No description provided for @paysSingapour.
  ///
  /// In fr, this message translates to:
  /// **'Singapour'**
  String get paysSingapour;

  /// No description provided for @paysSlovaquie.
  ///
  /// In fr, this message translates to:
  /// **'Slovaquie'**
  String get paysSlovaquie;

  /// No description provided for @paysSlovenie.
  ///
  /// In fr, this message translates to:
  /// **'Slovénie'**
  String get paysSlovenie;

  /// No description provided for @paysSomalie.
  ///
  /// In fr, this message translates to:
  /// **'Somalie'**
  String get paysSomalie;

  /// No description provided for @paysSomaliland.
  ///
  /// In fr, this message translates to:
  /// **'Somaliland'**
  String get paysSomaliland;

  /// No description provided for @paysSoudan.
  ///
  /// In fr, this message translates to:
  /// **'Soudan'**
  String get paysSoudan;

  /// No description provided for @paysSoudanDuSud.
  ///
  /// In fr, this message translates to:
  /// **'Soudan du Sud'**
  String get paysSoudanDuSud;

  /// No description provided for @paysSpratlyIs.
  ///
  /// In fr, this message translates to:
  /// **'Spratly Is.'**
  String get paysSpratlyIs;

  /// No description provided for @paysSriLanka.
  ///
  /// In fr, this message translates to:
  /// **'Sri Lanka'**
  String get paysSriLanka;

  /// No description provided for @paysSuede.
  ///
  /// In fr, this message translates to:
  /// **'Suède'**
  String get paysSuede;

  /// No description provided for @paysSuisse.
  ///
  /// In fr, this message translates to:
  /// **'Suisse'**
  String get paysSuisse;

  /// No description provided for @paysSuriname.
  ///
  /// In fr, this message translates to:
  /// **'Suriname'**
  String get paysSuriname;

  /// No description provided for @paysSyrie.
  ///
  /// In fr, this message translates to:
  /// **'Syrie'**
  String get paysSyrie;

  /// No description provided for @paysTadjikistan.
  ///
  /// In fr, this message translates to:
  /// **'Tadjikistan'**
  String get paysTadjikistan;

  /// No description provided for @paysTaiwan.
  ///
  /// In fr, this message translates to:
  /// **'Taïwan'**
  String get paysTaiwan;

  /// No description provided for @paysTanzanie.
  ///
  /// In fr, this message translates to:
  /// **'Tanzanie'**
  String get paysTanzanie;

  /// No description provided for @paysTchad.
  ///
  /// In fr, this message translates to:
  /// **'Tchad'**
  String get paysTchad;

  /// No description provided for @paysTchequie.
  ///
  /// In fr, this message translates to:
  /// **'Tchéquie'**
  String get paysTchequie;

  /// No description provided for @paysTerresAustralesEtAntarctiquesFrancaises.
  ///
  /// In fr, this message translates to:
  /// **'Terres australes et antarctiques françaises'**
  String get paysTerresAustralesEtAntarctiquesFrancaises;

  /// No description provided for @paysTerritoireBritanniqueDeLOceanIndien.
  ///
  /// In fr, this message translates to:
  /// **'Territoire britannique de l’océan Indien'**
  String get paysTerritoireBritanniqueDeLOceanIndien;

  /// No description provided for @paysTerritoiresExterieursAustraliensDeLOceanIndien.
  ///
  /// In fr, this message translates to:
  /// **'Territoires extérieurs australiens de l\'Océan Indien'**
  String get paysTerritoiresExterieursAustraliensDeLOceanIndien;

  /// No description provided for @paysThailande.
  ///
  /// In fr, this message translates to:
  /// **'Thaïlande'**
  String get paysThailande;

  /// No description provided for @paysTimorOriental.
  ///
  /// In fr, this message translates to:
  /// **'Timor oriental'**
  String get paysTimorOriental;

  /// No description provided for @paysTogo.
  ///
  /// In fr, this message translates to:
  /// **'Togo'**
  String get paysTogo;

  /// No description provided for @paysTonga.
  ///
  /// In fr, this message translates to:
  /// **'Tonga'**
  String get paysTonga;

  /// No description provided for @paysTriniteEtTobago.
  ///
  /// In fr, this message translates to:
  /// **'Trinité-et-Tobago'**
  String get paysTriniteEtTobago;

  /// No description provided for @paysTunisie.
  ///
  /// In fr, this message translates to:
  /// **'Tunisie'**
  String get paysTunisie;

  /// No description provided for @paysTurkmenistan.
  ///
  /// In fr, this message translates to:
  /// **'Turkménistan'**
  String get paysTurkmenistan;

  /// No description provided for @paysTurquie.
  ///
  /// In fr, this message translates to:
  /// **'Turquie'**
  String get paysTurquie;

  /// No description provided for @paysTuvalu.
  ///
  /// In fr, this message translates to:
  /// **'Tuvalu'**
  String get paysTuvalu;

  /// No description provided for @paysUkraine.
  ///
  /// In fr, this message translates to:
  /// **'Ukraine'**
  String get paysUkraine;

  /// No description provided for @paysUnitedStatesMinorOutlyingIslands.
  ///
  /// In fr, this message translates to:
  /// **'United States Minor Outlying Islands'**
  String get paysUnitedStatesMinorOutlyingIslands;

  /// No description provided for @paysUruguay.
  ///
  /// In fr, this message translates to:
  /// **'Uruguay'**
  String get paysUruguay;

  /// No description provided for @paysUsNavalBaseGuantanamoBay.
  ///
  /// In fr, this message translates to:
  /// **'US Naval Base Guantanamo Bay'**
  String get paysUsNavalBaseGuantanamoBay;

  /// No description provided for @paysVanuatu.
  ///
  /// In fr, this message translates to:
  /// **'Vanuatu'**
  String get paysVanuatu;

  /// No description provided for @paysVenezuela.
  ///
  /// In fr, this message translates to:
  /// **'Venezuela'**
  String get paysVenezuela;

  /// No description provided for @paysVietNam.
  ///
  /// In fr, this message translates to:
  /// **'Viêt Nam'**
  String get paysVietNam;

  /// No description provided for @paysVisites.
  ///
  /// In fr, this message translates to:
  /// **'Pays visités'**
  String get paysVisites;

  /// No description provided for @paysWallisEtFutuna.
  ///
  /// In fr, this message translates to:
  /// **'Wallis-et-Futuna'**
  String get paysWallisEtFutuna;

  /// No description provided for @paysYemen.
  ///
  /// In fr, this message translates to:
  /// **'Yémen'**
  String get paysYemen;

  /// No description provided for @paysZambie.
  ///
  /// In fr, this message translates to:
  /// **'Zambie'**
  String get paysZambie;

  /// No description provided for @paysZimbabwe.
  ///
  /// In fr, this message translates to:
  /// **'Zimbabwe'**
  String get paysZimbabwe;

  /// No description provided for @periode.
  ///
  /// In fr, this message translates to:
  /// **'Période'**
  String get periode;

  /// No description provided for @periodeCouverte.
  ///
  /// In fr, this message translates to:
  /// **'Période couverte'**
  String get periodeCouverte;

  /// No description provided for @personnaliserMaCouverture.
  ///
  /// In fr, this message translates to:
  /// **'Personnaliser ma couverture'**
  String get personnaliserMaCouverture;

  /// No description provided for @personneATaguerPourL.
  ///
  /// In fr, this message translates to:
  /// **'Personne à taguer pour l\'instant : suivez des gens pour les retrouver ici.'**
  String get personneATaguerPourL;

  /// No description provided for @personneDeCeNom.
  ///
  /// In fr, this message translates to:
  /// **'Personne de ce nom'**
  String get personneDeCeNom;

  /// No description provided for @personneDeVotreReseauEtendu.
  ///
  /// In fr, this message translates to:
  /// **'personne de votre réseau étendu y est allée'**
  String get personneDeVotreReseauEtendu;

  /// No description provided for @personneDeVotreReseauN.
  ///
  /// In fr, this message translates to:
  /// **'Personne de votre réseau n\'y est allé'**
  String get personneDeVotreReseauN;

  /// No description provided for @personneNAEncoreAime.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'a encore aimé'**
  String get personneNAEncoreAime;

  /// No description provided for @personneNAEncoreTague.
  ///
  /// In fr, this message translates to:
  /// **'Personne n’a encore tagué {prenom}.'**
  String personneNAEncoreTague(Object prenom);

  /// No description provided for @personneNeVousSuitEncore.
  ///
  /// In fr, this message translates to:
  /// **'Personne ne vous suit encore'**
  String get personneNeVousSuitEncore;

  /// No description provided for @personneNYAEncore.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'y a encore publié de moment sur Tabl'**
  String get personneNYAEncore;

  /// No description provided for @personneNYEstEncore.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'y est encore allé.'**
  String get personneNYEstEncore;

  /// No description provided for @personnePourLInstantSuivez.
  ///
  /// In fr, this message translates to:
  /// **'Personne pour l\'instant : suivez des gens pour les choisir ici.'**
  String get personnePourLInstantSuivez;

  /// No description provided for @personnesDeVotreReseauEtendu.
  ///
  /// In fr, this message translates to:
  /// **'personnes de votre réseau étendu y sont allées'**
  String get personnesDeVotreReseauEtendu;

  /// No description provided for @petitDejeuner.
  ///
  /// In fr, this message translates to:
  /// **'petit-déjeuner'**
  String get petitDejeuner;

  /// No description provided for @petitDejeunerMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Petit-déjeuner'**
  String get petitDejeunerMajuscule;

  /// No description provided for @peuDAdressesIciLe.
  ///
  /// In fr, this message translates to:
  /// **'Peu d’adresses ici : le réseau étendu s’ajoute'**
  String get peuDAdressesIciLe;

  /// No description provided for @peuventVoir.
  ///
  /// In fr, this message translates to:
  /// **'Peuvent voir'**
  String get peuventVoir;

  /// No description provided for @photoDeProfilMiseA.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil mise à jour.'**
  String get photoDeProfilMiseA;

  /// No description provided for @photoGardee.
  ///
  /// In fr, this message translates to:
  /// **'photo gardée'**
  String get photoGardee;

  /// No description provided for @photoNumeroN.
  ///
  /// In fr, this message translates to:
  /// **'Photo {n}'**
  String photoNumeroN(int n);

  /// No description provided for @photoPrincipale.
  ///
  /// In fr, this message translates to:
  /// **'Photo principale'**
  String get photoPrincipale;

  /// No description provided for @photosDeLaListe.
  ///
  /// In fr, this message translates to:
  /// **'Photos de la liste'**
  String get photosDeLaListe;

  /// No description provided for @photosGardees.
  ///
  /// In fr, this message translates to:
  /// **'photos gardées'**
  String get photosGardees;

  /// No description provided for @photosLeMaximumPubliable.
  ///
  /// In fr, this message translates to:
  /// **'photos · le maximum publiable'**
  String get photosLeMaximumPubliable;

  /// No description provided for @photosRetirezEnValeurPour.
  ///
  /// In fr, this message translates to:
  /// **'photos · retirez-en {valeur} pour publier'**
  String photosRetirezEnValeurPour(Object valeur);

  /// No description provided for @photoSupprimee.
  ///
  /// In fr, this message translates to:
  /// **'Photo supprimée'**
  String get photoSupprimee;

  /// No description provided for @phototheque.
  ///
  /// In fr, this message translates to:
  /// **'Photothèque'**
  String get phototheque;

  /// No description provided for @photoValeur.
  ///
  /// In fr, this message translates to:
  /// **'Photo {valeur}'**
  String photoValeur(Object valeur);

  /// No description provided for @photoValeurDeLaRecette.
  ///
  /// In fr, this message translates to:
  /// **'Photo {valeur} de la recette, en grand'**
  String photoValeurDeLaRecette(Object valeur);

  /// No description provided for @photoValeurSurEnregistreesNombre.
  ///
  /// In fr, this message translates to:
  /// **'Photo {valeur} sur {enregistreesNombre}'**
  String photoValeurSurEnregistreesNombre(
    Object valeur,
    Object enregistreesNombre,
  );

  /// No description provided for @pincezPourZoomerTouchezUne.
  ///
  /// In fr, this message translates to:
  /// **'Pincez pour zoomer · touchez une ville pour l\'ouvrir'**
  String get pincezPourZoomerTouchezUne;

  /// No description provided for @piqueNique.
  ///
  /// In fr, this message translates to:
  /// **'Pique-nique'**
  String get piqueNique;

  /// No description provided for @placerIci.
  ///
  /// In fr, this message translates to:
  /// **'Placer ici'**
  String get placerIci;

  /// No description provided for @placerSurLaCarte.
  ///
  /// In fr, this message translates to:
  /// **'Placer sur la carte'**
  String get placerSurLaCarte;

  /// No description provided for @plat.
  ///
  /// In fr, this message translates to:
  /// **'Plat'**
  String get plat;

  /// No description provided for @plats.
  ///
  /// In fr, this message translates to:
  /// **'Plats'**
  String get plats;

  /// No description provided for @plus.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get plus;

  /// No description provided for @plusDeMondeATable.
  ///
  /// In fr, this message translates to:
  /// **'Plus de monde à table'**
  String get plusDeMondeATable;

  /// No description provided for @plusMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'plus'**
  String get plusMinuscule;

  /// No description provided for @plusNAutresAdresses.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{+ {n} autre adresse} other{+ {n} autres adresses}}'**
  String plusNAutresAdresses(int n);

  /// No description provided for @plusProches.
  ///
  /// In fr, this message translates to:
  /// **'Plus proches'**
  String get plusProches;

  /// No description provided for @plusTard.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get plusTard;

  /// No description provided for @plusTot.
  ///
  /// In fr, this message translates to:
  /// **'Plus tôt'**
  String get plusTot;

  /// No description provided for @politiqueDeConfidentialite.
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get politiqueDeConfidentialite;

  /// No description provided for @pourRendreTablMeilleur.
  ///
  /// In fr, this message translates to:
  /// **'Pour rendre Tabl meilleur'**
  String get pourRendreTablMeilleur;

  /// No description provided for @pourVotreVisite.
  ///
  /// In fr, this message translates to:
  /// **'Pour votre visite'**
  String get pourVotreVisite;

  /// No description provided for @pratique.
  ///
  /// In fr, this message translates to:
  /// **'Pratique'**
  String get pratique;

  /// No description provided for @premiereFoisEnValeurYear.
  ///
  /// In fr, this message translates to:
  /// **'Première fois en {valeur} {year}'**
  String premiereFoisEnValeurYear(Object valeur, Object year);

  /// No description provided for @premiersPas.
  ///
  /// In fr, this message translates to:
  /// **'Premiers pas'**
  String get premiersPas;

  /// No description provided for @prendreUnePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get prendreUnePhoto;

  /// No description provided for @prenezAuMoinsUnePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Prenez au moins une photo.'**
  String get prenezAuMoinsUnePhoto;

  /// No description provided for @prenezLAssietteEnPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Prenez l’assiette en photo, ou choisissez-la dans vos photos, juste en dessous à gauche.'**
  String get prenezLAssietteEnPhoto;

  /// No description provided for @preparationDeVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Préparation de vos photos…'**
  String get preparationDeVosPhotos;

  /// No description provided for @presDeVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'PRÈS DE VOS PHOTOS'**
  String get presDeVosPhotos;

  /// No description provided for @presDeVosPhotosMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Près de vos photos'**
  String get presDeVosPhotosMajuscule;

  /// No description provided for @presDeVous.
  ///
  /// In fr, this message translates to:
  /// **'PRÈS DE VOUS'**
  String get presDeVous;

  /// No description provided for @presDeVousMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Près de vous'**
  String get presDeVousMajuscule;

  /// No description provided for @presDUneAutrePhoto.
  ///
  /// In fr, this message translates to:
  /// **'PRÈS D\'UNE AUTRE PHOTO'**
  String get presDUneAutrePhoto;

  /// No description provided for @presentation.
  ///
  /// In fr, this message translates to:
  /// **'Présentation'**
  String get presentation;

  /// No description provided for @prevuValeur.
  ///
  /// In fr, this message translates to:
  /// **'Prévu {valeur}'**
  String prevuValeur(Object valeur);

  /// No description provided for @prevuValeurAHeure.
  ///
  /// In fr, this message translates to:
  /// **'Prévu {valeur} à {heure}'**
  String prevuValeurAHeure(Object valeur, Object heure);

  /// No description provided for @principale.
  ///
  /// In fr, this message translates to:
  /// **'Principale'**
  String get principale;

  /// No description provided for @prixDUnPlatValeur.
  ///
  /// In fr, this message translates to:
  /// **'Prix d\'un plat : {valeur}'**
  String prixDUnPlatValeur(Object valeur);

  /// No description provided for @prixSurQuatre.
  ///
  /// In fr, this message translates to:
  /// **'{prix} sur 4'**
  String prixSurQuatre(Object prix);

  /// No description provided for @prochesProches.
  ///
  /// In fr, this message translates to:
  /// **'{proches} proches'**
  String prochesProches(Object proches);

  /// No description provided for @prochesYSontAlles.
  ///
  /// In fr, this message translates to:
  /// **'proches y sont allés'**
  String get prochesYSontAlles;

  /// No description provided for @procheYEstAlle.
  ///
  /// In fr, this message translates to:
  /// **'proche y est allé'**
  String get procheYEstAlle;

  /// No description provided for @profil.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profil;

  /// No description provided for @profilIntrouvableContacteLeSupport.
  ///
  /// In fr, this message translates to:
  /// **'Profil introuvable. Contacte le support.'**
  String get profilIntrouvableContacteLeSupport;

  /// No description provided for @profilPrive.
  ///
  /// In fr, this message translates to:
  /// **'Profil privé'**
  String get profilPrive;

  /// No description provided for @profilPublic.
  ///
  /// In fr, this message translates to:
  /// **'Profil public'**
  String get profilPublic;

  /// No description provided for @progressionSoumisProgressionEligiblesOnt.
  ///
  /// In fr, this message translates to:
  /// **'{progressionSoumis}/{progressionEligibles} ont répondu'**
  String progressionSoumisProgressionEligiblesOnt(
    Object progressionSoumis,
    Object progressionEligibles,
  );

  /// No description provided for @propose.
  ///
  /// In fr, this message translates to:
  /// **'Proposé'**
  String get propose;

  /// No description provided for @proposeADeuxEtNbAutres.
  ///
  /// In fr, this message translates to:
  /// **'Proposé à {premier}, {second} et {n, plural, one{{n} autre} other{{n} autres}}.'**
  String proposeADeuxEtNbAutres(Object premier, Object second, int n);

  /// No description provided for @proposeAFirst.
  ///
  /// In fr, this message translates to:
  /// **'Proposé à {first}.'**
  String proposeAFirst(Object first);

  /// No description provided for @proposeAValeurEtValeur2.
  ///
  /// In fr, this message translates to:
  /// **'Proposé à {valeur} et {valeur2}.'**
  String proposeAValeurEtValeur2(Object valeur, Object valeur2);

  /// No description provided for @proposeDApresVotrePosition.
  ///
  /// In fr, this message translates to:
  /// **'Proposé d’après votre position. Touchez-le pour en changer.'**
  String get proposeDApresVotrePosition;

  /// No description provided for @proposeParPeutProposerDe.
  ///
  /// In fr, this message translates to:
  /// **'{proposePar} peut proposer de nouvelles dates.'**
  String proposeParPeutProposerDe(Object proposePar);

  /// No description provided for @proposerDAutresDates.
  ///
  /// In fr, this message translates to:
  /// **'Proposer d\'autres dates'**
  String get proposerDAutresDates;

  /// No description provided for @proposerDeNouvellesDates.
  ///
  /// In fr, this message translates to:
  /// **'Proposer de nouvelles dates'**
  String get proposerDeNouvellesDates;

  /// No description provided for @proposerDesDates.
  ///
  /// In fr, this message translates to:
  /// **'Proposer des dates'**
  String get proposerDesDates;

  /// No description provided for @proposerPropose.
  ///
  /// In fr, this message translates to:
  /// **'Proposer'**
  String get proposerPropose;

  /// No description provided for @proposerSuggest.
  ///
  /// In fr, this message translates to:
  /// **'Proposer'**
  String get proposerSuggest;

  /// No description provided for @proposerUnRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Proposer un restaurant'**
  String get proposerUnRestaurant;

  /// No description provided for @proposerValeur.
  ///
  /// In fr, this message translates to:
  /// **'Proposer · {valeur}'**
  String proposerValeur(Object valeur);

  /// No description provided for @proposezLaALaTable.
  ///
  /// In fr, this message translates to:
  /// **'Proposez-la à la Table.'**
  String get proposezLaALaTable;

  /// No description provided for @propositionsTableNombrePropositions.
  ///
  /// In fr, this message translates to:
  /// **'{propositionsTableNombre} propositions'**
  String propositionsTableNombrePropositions(Object propositionsTableNombre);

  /// No description provided for @pseudoALanceUneNouvelle.
  ///
  /// In fr, this message translates to:
  /// **'{pseudo} a lancé une nouvelle recherche de dates.'**
  String pseudoALanceUneNouvelle(Object pseudo);

  /// No description provided for @pseudoEtNbAutres.
  ///
  /// In fr, this message translates to:
  /// **'{pseudo} et {n, plural, one{{n} autre} other{{n} autres}}'**
  String pseudoEtNbAutres(Object pseudo, int n);

  /// No description provided for @pseudoNAuraPlusAcces.
  ///
  /// In fr, this message translates to:
  /// **'{pseudo} n\'aura plus accès à cette Table.'**
  String pseudoNAuraPlusAcces(Object pseudo);

  /// No description provided for @pseudoNeVerraPlusVos.
  ///
  /// In fr, this message translates to:
  /// **'{pseudo} ne verra plus vos moments réservés à vos abonnés. Aucune notification ne lui est envoyée.'**
  String pseudoNeVerraPlusVos(Object pseudo);

  /// No description provided for @pseudoVousSuitDesormais.
  ///
  /// In fr, this message translates to:
  /// **'{pseudo} vous suit désormais.'**
  String pseudoVousSuitDesormais(Object pseudo);

  /// No description provided for @pseudoYEstAlle.
  ///
  /// In fr, this message translates to:
  /// **'{qui} {n, plural, one{y est allé} other{y sont allés}}'**
  String pseudoYEstAlle(Object qui, int n);

  /// No description provided for @publicationAnnuleeVotreMomentEst.
  ///
  /// In fr, this message translates to:
  /// **'Publication annulée. Votre moment est gardé sur ce téléphone.'**
  String get publicationAnnuleeVotreMomentEst;

  /// No description provided for @publicationDePseudo.
  ///
  /// In fr, this message translates to:
  /// **'Publication de {pseudo}'**
  String publicationDePseudo(Object pseudo);

  /// No description provided for @publicationDUnSouvenir.
  ///
  /// In fr, this message translates to:
  /// **'Publication d\'un souvenir'**
  String get publicationDUnSouvenir;

  /// No description provided for @publicationEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Publication en cours'**
  String get publicationEnCours;

  /// No description provided for @publicationInterrompueBrouillonGarde.
  ///
  /// In fr, this message translates to:
  /// **'Publication interrompue : votre brouillon est gardé.'**
  String get publicationInterrompueBrouillonGarde;

  /// No description provided for @publications.
  ///
  /// In fr, this message translates to:
  /// **'Publications'**
  String get publications;

  /// No description provided for @publieMaisImpossibleDeLe.
  ///
  /// In fr, this message translates to:
  /// **'Publié, mais impossible de le partager avec {valeur}.'**
  String publieMaisImpossibleDeLe(Object valeur);

  /// No description provided for @publieMaisLAjoutA.
  ///
  /// In fr, this message translates to:
  /// **'Publié, mais l\'ajout à l\'une de vos Tables n\'a pas abouti.'**
  String get publieMaisLAjoutA;

  /// No description provided for @publieMaisLAjoutAN.
  ///
  /// In fr, this message translates to:
  /// **'Publié, mais l\'ajout à {n} de vos Tables n\'a pas abouti.'**
  String publieMaisLAjoutAN(Object n);

  /// No description provided for @publier.
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get publier;

  /// No description provided for @publierQuandMeme.
  ///
  /// In fr, this message translates to:
  /// **'Publier quand même'**
  String get publierQuandMeme;

  /// No description provided for @publierLeCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Publier le commentaire'**
  String get publierLeCommentaire;

  /// No description provided for @publierUnMoment.
  ///
  /// In fr, this message translates to:
  /// **'Publier un moment'**
  String get publierUnMoment;

  /// No description provided for @publierUnMomentUnBrouillon.
  ///
  /// In fr, this message translates to:
  /// **'Publier un moment, un brouillon à terminer'**
  String get publierUnMomentUnBrouillon;

  /// No description provided for @publiezLePremierMomentSur.
  ///
  /// In fr, this message translates to:
  /// **'Publiez le premier moment sur Tabl : la découverte sera à votre nom.'**
  String get publiezLePremierMomentSur;

  /// No description provided for @qualitePrix.
  ///
  /// In fr, this message translates to:
  /// **'Qualité-prix'**
  String get qualitePrix;

  /// No description provided for @quandEtaitCe.
  ///
  /// In fr, this message translates to:
  /// **'Quand était-ce ?'**
  String get quandEtaitCe;

  /// No description provided for @quandQuelquUnVousTague.
  ///
  /// In fr, this message translates to:
  /// **'Quand quelqu’un vous tague dans un moment, il arrive ici.'**
  String get quandQuelquUnVousTague;

  /// No description provided for @quatreCartes.
  ///
  /// In fr, this message translates to:
  /// **'Quatre cartes'**
  String get quatreCartes;

  /// No description provided for @quAvezVousRemarque.
  ///
  /// In fr, this message translates to:
  /// **'Qu\'avez-vous remarqué ?'**
  String get quAvezVousRemarque;

  /// No description provided for @quelLieuDansQuelleVille.
  ///
  /// In fr, this message translates to:
  /// **'Quel lieu, dans quelle ville, et qu’est-ce qui ne va pas ?'**
  String get quelLieuDansQuelleVille;

  /// No description provided for @quelMomentOuQuelCompte.
  ///
  /// In fr, this message translates to:
  /// **'Quel moment ou quel compte, et pourquoi ?'**
  String get quelMomentOuQuelCompte;

  /// No description provided for @quelqueChoseNeMarchePas.
  ///
  /// In fr, this message translates to:
  /// **'Quelque chose ne marche pas'**
  String get quelqueChoseNeMarchePas;

  /// No description provided for @quelquesMotsSiVousLe.
  ///
  /// In fr, this message translates to:
  /// **'Quelques mots, si vous le souhaitez'**
  String get quelquesMotsSiVousLe;

  /// No description provided for @quelRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Quel restaurant ?'**
  String get quelRestaurant;

  /// No description provided for @queSEstIlPasse.
  ///
  /// In fr, this message translates to:
  /// **'Que s’est-il passé ? Qu’attendais-tu à la place ?'**
  String get queSEstIlPasse;

  /// No description provided for @quEssayaisTuDeFaire.
  ///
  /// In fr, this message translates to:
  /// **'Qu’essayais-tu de faire, et qu’est-ce qui t’a perdu ?'**
  String get quEssayaisTuDeFaire;

  /// No description provided for @quiEtaitLa.
  ///
  /// In fr, this message translates to:
  /// **'Qui était là'**
  String get quiEtaitLa;

  /// No description provided for @quiEtVousYEtes.
  ///
  /// In fr, this message translates to:
  /// **'{qui} et vous y êtes allés'**
  String quiEtVousYEtes(Object qui);

  /// No description provided for @quiPeutVoir.
  ///
  /// In fr, this message translates to:
  /// **'Qui peut voir ?'**
  String get quiPeutVoir;

  /// No description provided for @quiPeutVoirLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Qui peut voir ? {libelle}'**
  String quiPeutVoirLibelle(Object libelle);

  /// No description provided for @quiPeutVoirSeul.
  ///
  /// In fr, this message translates to:
  /// **'Qui peut voir'**
  String get quiPeutVoirSeul;

  /// No description provided for @quitter.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get quitter;

  /// No description provided for @quitterLaTable.
  ///
  /// In fr, this message translates to:
  /// **'Quitter la Table'**
  String get quitterLaTable;

  /// No description provided for @quitterLImportation.
  ///
  /// In fr, this message translates to:
  /// **'Quitter l\'importation ?'**
  String get quitterLImportation;

  /// No description provided for @quitterNom.
  ///
  /// In fr, this message translates to:
  /// **'Quitter {nom} ?'**
  String quitterNom(Object nom);

  /// No description provided for @quiYEstAlle.
  ///
  /// In fr, this message translates to:
  /// **'Qui y est allé'**
  String get quiYEstAlle;

  /// No description provided for @raconteNousTonIdeeQu.
  ///
  /// In fr, this message translates to:
  /// **'Raconte-nous ton idée : qu’est-ce que ça changerait pour toi ?'**
  String get raconteNousTonIdeeQu;

  /// No description provided for @rapprochezVousPourVoirLes.
  ///
  /// In fr, this message translates to:
  /// **'Rapprochez-vous pour voir les restaurants'**
  String get rapprochezVousPourVoirLes;

  /// No description provided for @reagir.
  ///
  /// In fr, this message translates to:
  /// **'Réagir'**
  String get reagir;

  /// No description provided for @reagirAvecEmoji.
  ///
  /// In fr, this message translates to:
  /// **'Réagir avec {emoji}'**
  String reagirAvecEmoji(Object emoji);

  /// No description provided for @recemmentATableAvecVous.
  ///
  /// In fr, this message translates to:
  /// **'Récemment à table avec vous'**
  String get recemmentATableAvecVous;

  /// No description provided for @recents.
  ///
  /// In fr, this message translates to:
  /// **'Récents'**
  String get recents;

  /// No description provided for @recette.
  ///
  /// In fr, this message translates to:
  /// **'Recette'**
  String get recette;

  /// No description provided for @recevezUnCodePourChoisir.
  ///
  /// In fr, this message translates to:
  /// **'Vous recevrez par e-mail un code pour en choisir un nouveau.'**
  String get recevezUnCodePourChoisir;

  /// No description provided for @recevoirUnCode.
  ///
  /// In fr, this message translates to:
  /// **'Recevoir un code'**
  String get recevoirUnCode;

  /// No description provided for @rechercheDuRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Recherche du restaurant…'**
  String get rechercheDuRestaurant;

  /// No description provided for @rechercher.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get rechercher;

  /// No description provided for @reduire.
  ///
  /// In fr, this message translates to:
  /// **'Réduire'**
  String get reduire;

  /// No description provided for @reessayer.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get reessayer;

  /// No description provided for @refuser.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get refuser;

  /// No description provided for @reglages.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get reglages;

  /// No description provided for @remettre.
  ///
  /// In fr, this message translates to:
  /// **'Remettre'**
  String get remettre;

  /// No description provided for @rendrePrivee.
  ///
  /// In fr, this message translates to:
  /// **'Rendre privée'**
  String get rendrePrivee;

  /// No description provided for @rendrePublic.
  ///
  /// In fr, this message translates to:
  /// **'Rendre public'**
  String get rendrePublic;

  /// No description provided for @rendrePublique.
  ///
  /// In fr, this message translates to:
  /// **'Rendre publique'**
  String get rendrePublique;

  /// No description provided for @rendreVotreProfilPublic.
  ///
  /// In fr, this message translates to:
  /// **'Rendre votre profil public ?'**
  String get rendreVotreProfilPublic;

  /// No description provided for @renommer.
  ///
  /// In fr, this message translates to:
  /// **'Renommer'**
  String get renommer;

  /// No description provided for @renvoyerLeCode.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code'**
  String get renvoyerLeCode;

  /// No description provided for @repasEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Repas en cours'**
  String get repasEnCours;

  /// No description provided for @repasNombreRepas.
  ///
  /// In fr, this message translates to:
  /// **'{n} repas'**
  String repasNombreRepas(int n);

  /// No description provided for @repasRetrouves.
  ///
  /// In fr, this message translates to:
  /// **'Repas retrouvés'**
  String get repasRetrouves;

  /// No description provided for @replanifier.
  ///
  /// In fr, this message translates to:
  /// **'Replanifier ?'**
  String get replanifier;

  /// No description provided for @replanifierSeul.
  ///
  /// In fr, this message translates to:
  /// **'Replanifier'**
  String get replanifierSeul;

  /// No description provided for @repondezEnUnToucherVotre.
  ///
  /// In fr, this message translates to:
  /// **'Répondez en un toucher. Votre réponse reste privée.'**
  String get repondezEnUnToucherVotre;

  /// No description provided for @repondre.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get repondre;

  /// No description provided for @reponse.
  ///
  /// In fr, this message translates to:
  /// **'Réponse'**
  String get reponse;

  /// No description provided for @reponseEnvoyeeADemandeur.
  ///
  /// In fr, this message translates to:
  /// **'Réponse envoyée à {demandeur}.'**
  String reponseEnvoyeeADemandeur(Object demandeur);

  /// No description provided for @reprendre.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get reprendre;

  /// No description provided for @reseauEtendu.
  ///
  /// In fr, this message translates to:
  /// **'Réseau étendu'**
  String get reseauEtendu;

  /// No description provided for @reseauPriveEntreAmis.
  ///
  /// In fr, this message translates to:
  /// **'Réseau privé entre amis'**
  String get reseauPriveEntreAmis;

  /// No description provided for @reservationConseillee.
  ///
  /// In fr, this message translates to:
  /// **'Réservation conseillée'**
  String get reservationConseillee;

  /// No description provided for @reserver.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get reserver;

  /// No description provided for @ressentiEmoji.
  ///
  /// In fr, this message translates to:
  /// **'Ressenti {emoji}'**
  String ressentiEmoji(Object emoji);

  /// No description provided for @ressentiEmojiVisite.
  ///
  /// In fr, this message translates to:
  /// **'Ressenti {emoji}, {visite}'**
  String ressentiEmojiVisite(Object emoji, Object visite);

  /// No description provided for @restaurant.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant'**
  String get restaurant;

  /// No description provided for @restaurantMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'restaurant'**
  String get restaurantMinuscule;

  /// No description provided for @restaurantNomEstDejaPropose.
  ///
  /// In fr, this message translates to:
  /// **'{restaurantNom} est déjà proposé dans cette Table.'**
  String restaurantNomEstDejaPropose(Object restaurantNom);

  /// No description provided for @restaurantNomMaintenant.
  ///
  /// In fr, this message translates to:
  /// **'{restaurantNom} · maintenant'**
  String restaurantNomMaintenant(Object restaurantNom);

  /// No description provided for @restaurantNomNombreFoisFois.
  ///
  /// In fr, this message translates to:
  /// **'{restaurantNom} · {nombreFois} fois ensemble'**
  String restaurantNomNombreFoisFois(Object restaurantNom, int nombreFois);

  /// No description provided for @restaurantNomVilleProposePar.
  ///
  /// In fr, this message translates to:
  /// **'{restaurantNom} {ville}, proposé par {proposePar}.'**
  String restaurantNomVilleProposePar(
    Object restaurantNom,
    Object ville,
    Object proposePar,
  );

  /// No description provided for @restaurantOuVille.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant ou ville'**
  String get restaurantOuVille;

  /// No description provided for @restaurants.
  ///
  /// In fr, this message translates to:
  /// **'Restaurants'**
  String get restaurants;

  /// No description provided for @restaurantsDeVotreCercle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurants de votre cercle'**
  String get restaurantsDeVotreCercle;

  /// No description provided for @restaurantsMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'restaurants'**
  String get restaurantsMinuscule;

  /// No description provided for @resto.
  ///
  /// In fr, this message translates to:
  /// **'resto'**
  String get resto;

  /// No description provided for @resultats.
  ///
  /// In fr, this message translates to:
  /// **'Résultats'**
  String get resultats;

  /// No description provided for @resumeDuoJour.
  ///
  /// In fr, this message translates to:
  /// **'{moments} ensemble, dans {adresses}. Le dernier : {restaurant}, le {jour} {mois}.'**
  String resumeDuoJour(
    Object moments,
    Object adresses,
    Object restaurant,
    Object jour,
    Object mois,
  );

  /// No description provided for @resumeDuoMois.
  ///
  /// In fr, this message translates to:
  /// **'{moments} ensemble, dans {adresses}. Le dernier : {restaurant}, en {mois}.'**
  String resumeDuoMois(
    Object moments,
    Object adresses,
    Object restaurant,
    Object mois,
  );

  /// No description provided for @resumeDuoSansLieu.
  ///
  /// In fr, this message translates to:
  /// **'{moments} ensemble.'**
  String resumeDuoSansLieu(Object moments);

  /// No description provided for @retablir.
  ///
  /// In fr, this message translates to:
  /// **'Rétablir'**
  String get retablir;

  /// No description provided for @retire.
  ///
  /// In fr, this message translates to:
  /// **'Retiré'**
  String get retire;

  /// No description provided for @retireDeVosEnvies.
  ///
  /// In fr, this message translates to:
  /// **'Retiré de vos envies.'**
  String get retireDeVosEnvies;

  /// No description provided for @retirees.
  ///
  /// In fr, this message translates to:
  /// **'Retirées'**
  String get retirees;

  /// No description provided for @retirer.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get retirer;

  /// No description provided for @retirerCettePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette photo'**
  String get retirerCettePhoto;

  /// No description provided for @retirerDeMesAbonnes.
  ///
  /// In fr, this message translates to:
  /// **'Retirer de mes abonnés'**
  String get retirerDeMesAbonnes;

  /// No description provided for @retirerDeMesEnvies.
  ///
  /// In fr, this message translates to:
  /// **'Retirer de mes envies'**
  String get retirerDeMesEnvies;

  /// No description provided for @retirerEmoji.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {emoji}'**
  String retirerEmoji(Object emoji);

  /// No description provided for @retirerLaCapture.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la capture'**
  String get retirerLaCapture;

  /// No description provided for @retirerLaPhotoRang.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo {rang}'**
  String retirerLaPhotoRang(Object rang);

  /// No description provided for @retirerLeFiltreLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le filtre {libelle}'**
  String retirerLeFiltreLibelle(Object libelle);

  /// No description provided for @retirerLEpingle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l\'épingle'**
  String get retirerLEpingle;

  /// No description provided for @retirerLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer : {libelle}'**
  String retirerLibelle(Object libelle);

  /// No description provided for @retirerMonNomDeCe.
  ///
  /// In fr, this message translates to:
  /// **'Retirer mon nom de ce lieu'**
  String get retirerMonNomDeCe;

  /// No description provided for @retirerMonTag.
  ///
  /// In fr, this message translates to:
  /// **'Retirer mon tag'**
  String get retirerMonTag;

  /// No description provided for @retirerPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {pseudo} ?'**
  String retirerPseudo(Object pseudo);

  /// No description provided for @retirerVotreNom.
  ///
  /// In fr, this message translates to:
  /// **'Retirer votre nom ?'**
  String get retirerVotreNom;

  /// No description provided for @retour.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get retour;

  /// No description provided for @retourAVotreProfil.
  ///
  /// In fr, this message translates to:
  /// **'Retour à votre profil'**
  String get retourAVotreProfil;

  /// No description provided for @retournerLaCamera.
  ///
  /// In fr, this message translates to:
  /// **'Retourner la caméra'**
  String get retournerLaCamera;

  /// No description provided for @revenir.
  ///
  /// In fr, this message translates to:
  /// **'Revenir'**
  String get revenir;

  /// No description provided for @revenusParmiVenus.
  ///
  /// In fr, this message translates to:
  /// **'{revenus} des {venus} abonnements venus ici {revenus, plural, one{y est retourné} other{y sont retournés}}.'**
  String revenusParmiVenus(int revenus, int venus);

  /// No description provided for @revoirLesExplications.
  ///
  /// In fr, this message translates to:
  /// **'Revoir les explications'**
  String get revoirLesExplications;

  /// No description provided for @revoirTousLesMoments.
  ///
  /// In fr, this message translates to:
  /// **'Revoir tous les moments'**
  String get revoirTousLesMoments;

  /// No description provided for @revoirVosMoments.
  ///
  /// In fr, this message translates to:
  /// **'Revoir vos moments'**
  String get revoirVosMoments;

  /// No description provided for @rienDeNeufPourL.
  ///
  /// In fr, this message translates to:
  /// **'Rien de neuf pour l\'instant'**
  String get rienDeNeufPourL;

  /// No description provided for @rienDeNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Rien de nouveau'**
  String get rienDeNouveau;

  /// No description provided for @rienDeNouveauPourLe.
  ///
  /// In fr, this message translates to:
  /// **'Rien de nouveau pour le moment.'**
  String get rienDeNouveauPourLe;

  /// No description provided for @rienNEntreDansVotre.
  ///
  /// In fr, this message translates to:
  /// **'Rien n\'entre dans votre profil sans votre accord, repas par repas.'**
  String get rienNEntreDansVotre;

  /// No description provided for @romantique.
  ///
  /// In fr, this message translates to:
  /// **'Romantique'**
  String get romantique;

  /// No description provided for @rondBlancLaOuVous.
  ///
  /// In fr, this message translates to:
  /// **'Rond blanc : là où vous êtes'**
  String get rondBlancLaOuVous;

  /// No description provided for @rondBlancLEndroitDe.
  ///
  /// In fr, this message translates to:
  /// **'Rond blanc : l\'endroit de vos photos'**
  String get rondBlancLEndroitDe;

  /// No description provided for @rondsBlancsLesEndroitsDe.
  ///
  /// In fr, this message translates to:
  /// **'Ronds blancs : les endroits de vos photos'**
  String get rondsBlancsLesEndroitsDe;

  /// No description provided for @saCarte.
  ///
  /// In fr, this message translates to:
  /// **'Sa carte'**
  String get saCarte;

  /// No description provided for @sansAbonnementsVotreProfilPeut.
  ///
  /// In fr, this message translates to:
  /// **'Sans abonnements, votre profil peut déjà se remplir.'**
  String get sansAbonnementsVotreProfilPeut;

  /// No description provided for @sansGluten.
  ///
  /// In fr, this message translates to:
  /// **'Sans gluten'**
  String get sansGluten;

  /// No description provided for @sansMarche.
  ///
  /// In fr, this message translates to:
  /// **'Sans marche'**
  String get sansMarche;

  /// No description provided for @saPhotoSeraEffaceeDe.
  ///
  /// In fr, this message translates to:
  /// **'Sa photo sera effacée de ce téléphone.'**
  String get saPhotoSeraEffaceeDe;

  /// No description provided for @saPremiereAdresseANom.
  ///
  /// In fr, this message translates to:
  /// **'Sa première adresse à {nom}'**
  String saPremiereAdresseANom(Object nom);

  /// No description provided for @seConnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter  →'**
  String get seConnecter;

  /// No description provided for @seConnecterVariante.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get seConnecterVariante;

  /// No description provided for @seDeconnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get seDeconnecter;

  /// No description provided for @selectionnezTousLesJoursOu.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez tous les jours où vous êtes disponible.'**
  String get selectionnezTousLesJoursOu;

  /// No description provided for @service.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get service;

  /// No description provided for @sesMomentsEtSesCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'Ses moments et ses commentaires vous sont cachés.'**
  String get sesMomentsEtSesCommentaires;

  /// No description provided for @sesMomentsEtSesCommentairesDisparaitront.
  ///
  /// In fr, this message translates to:
  /// **'Ses moments et ses commentaires disparaîtront pour vous, et les vôtres pour ce compte. Vos abonnements mutuels seront retirés. Personne n’en est averti.'**
  String get sesMomentsEtSesCommentairesDisparaitront;

  /// No description provided for @sesMomentsPourrontDeNouveau.
  ///
  /// In fr, this message translates to:
  /// **'Ses moments pourront de nouveau apparaître. Vos abonnements, eux, ne reviennent pas.'**
  String get sesMomentsPourrontDeNouveau;

  /// No description provided for @sesNPhotosSerontEffacees.
  ///
  /// In fr, this message translates to:
  /// **'Ses {n} photos seront effacées de ce téléphone.'**
  String sesNPhotosSerontEffacees(Object n);

  /// No description provided for @sesReponsesPartirontAvecLui.
  ///
  /// In fr, this message translates to:
  /// **'Ses réponses partiront avec lui.'**
  String get sesReponsesPartirontAvecLui;

  /// No description provided for @seulE.
  ///
  /// In fr, this message translates to:
  /// **'Seul·e'**
  String get seulE;

  /// No description provided for @seulement.
  ///
  /// In fr, this message translates to:
  /// **'Seulement…'**
  String get seulement;

  /// No description provided for @seulementPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Seulement {pseudo}'**
  String seulementPseudo(Object pseudo);

  /// No description provided for @seulementValeurValeur2.
  ///
  /// In fr, this message translates to:
  /// **'Seulement {valeur} +{valeur2}'**
  String seulementValeurValeur2(Object valeur, Object valeur2);

  /// No description provided for @seulesLesPersonnesQueVous.
  ///
  /// In fr, this message translates to:
  /// **'Seules les personnes que vous acceptez voient vos moments.'**
  String get seulesLesPersonnesQueVous;

  /// No description provided for @signaler.
  ///
  /// In fr, this message translates to:
  /// **'Signaler'**
  String get signaler;

  /// No description provided for @signalerDesignation.
  ///
  /// In fr, this message translates to:
  /// **'Signaler {designation}'**
  String signalerDesignation(Object designation);

  /// No description provided for @signalerUnContenu.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un contenu'**
  String get signalerUnContenu;

  /// No description provided for @sInscrire.
  ///
  /// In fr, this message translates to:
  /// **'S\'inscrire'**
  String get sInscrire;

  /// No description provided for @siVousVoulez.
  ///
  /// In fr, this message translates to:
  /// **'Si vous voulez'**
  String get siVousVoulez;

  /// No description provided for @sombre.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get sombre;

  /// No description provided for @sonProfilEstPriveVous.
  ///
  /// In fr, this message translates to:
  /// **'Son profil est privé : vous ne verrez plus ses moments, sauf en renvoyant une demande.'**
  String get sonProfilEstPriveVous;

  /// No description provided for @sorteCanton.
  ///
  /// In fr, this message translates to:
  /// **'Canton'**
  String get sorteCanton;

  /// No description provided for @sorteComte.
  ///
  /// In fr, this message translates to:
  /// **'Comté'**
  String get sorteComte;

  /// No description provided for @sorteDepartement.
  ///
  /// In fr, this message translates to:
  /// **'Département'**
  String get sorteDepartement;

  /// No description provided for @sorteDistrict.
  ///
  /// In fr, this message translates to:
  /// **'District'**
  String get sorteDistrict;

  /// No description provided for @sorteEtat.
  ///
  /// In fr, this message translates to:
  /// **'État'**
  String get sorteEtat;

  /// No description provided for @sortePrefecture.
  ///
  /// In fr, this message translates to:
  /// **'Préfecture'**
  String get sortePrefecture;

  /// No description provided for @sorteProvince.
  ///
  /// In fr, this message translates to:
  /// **'Province'**
  String get sorteProvince;

  /// No description provided for @sorteRegion.
  ///
  /// In fr, this message translates to:
  /// **'Région'**
  String get sorteRegion;

  /// No description provided for @souhaiteVousSuivre.
  ///
  /// In fr, this message translates to:
  /// **' souhaite vous suivre.'**
  String get souhaiteVousSuivre;

  /// No description provided for @souvenir.
  ///
  /// In fr, this message translates to:
  /// **'Souvenir'**
  String get souvenir;

  /// No description provided for @souvenirAjoute.
  ///
  /// In fr, this message translates to:
  /// **'souvenir ajouté'**
  String get souvenirAjoute;

  /// No description provided for @souvenirAjouteVariante.
  ///
  /// In fr, this message translates to:
  /// **'Souvenir ajouté.'**
  String get souvenirAjouteVariante;

  /// No description provided for @souvenirDApresVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Souvenir · d\'après vos photos'**
  String get souvenirDApresVosPhotos;

  /// No description provided for @souvenirs.
  ///
  /// In fr, this message translates to:
  /// **'Souvenirs'**
  String get souvenirs;

  /// No description provided for @souvenirsAjoutes.
  ///
  /// In fr, this message translates to:
  /// **'souvenirs ajoutés'**
  String get souvenirsAjoutes;

  /// No description provided for @souvenirsDApresVosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Souvenirs · d\'après vos photos'**
  String get souvenirsDApresVosPhotos;

  /// No description provided for @souvenirSupprime.
  ///
  /// In fr, this message translates to:
  /// **'Souvenir supprimé.'**
  String get souvenirSupprime;

  /// No description provided for @spamOuArnaque.
  ///
  /// In fr, this message translates to:
  /// **'Spam ou arnaque'**
  String get spamOuArnaque;

  /// No description provided for @suisCeQueTesAmis.
  ///
  /// In fr, this message translates to:
  /// **'Suis ce que tes amis mangent et où ils sortent.'**
  String get suisCeQueTesAmis;

  /// No description provided for @suivant.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get suivant;

  /// No description provided for @suivezCellesQueVousConnaissez.
  ///
  /// In fr, this message translates to:
  /// **'Suivez celles que vous connaissez : leurs repas rempliront votre Fil.'**
  String get suivezCellesQueVousConnaissez;

  /// No description provided for @suivezDesPersonnesPourPouvoir.
  ///
  /// In fr, this message translates to:
  /// **'Suivez des personnes pour pouvoir les inviter.'**
  String get suivezDesPersonnesPourPouvoir;

  /// No description provided for @suivezPseudoPourVoirSes.
  ///
  /// In fr, this message translates to:
  /// **'Suivez {pseudo} pour voir ses moments.'**
  String suivezPseudoPourVoirSes(Object pseudo);

  /// No description provided for @suivezQuelquUnPourLui.
  ///
  /// In fr, this message translates to:
  /// **'Suivez quelqu\'un pour lui proposer une adresse.'**
  String get suivezQuelquUnPourLui;

  /// No description provided for @suiviDe.
  ///
  /// In fr, this message translates to:
  /// **' : « {texte} »'**
  String suiviDe(Object texte);

  /// No description provided for @suiviParFirst.
  ///
  /// In fr, this message translates to:
  /// **'Suivi par {first}'**
  String suiviParFirst(Object first);

  /// No description provided for @suiviParFirstEtAutres.
  ///
  /// In fr, this message translates to:
  /// **'Suivi par {first} et {autres} autres'**
  String suiviParFirstEtAutres(Object first, Object autres);

  /// No description provided for @suiviParValeurEtValeur2.
  ///
  /// In fr, this message translates to:
  /// **'Suivi par {valeur} et {valeur2}'**
  String suiviParValeurEtValeur2(Object valeur, Object valeur2);

  /// No description provided for @suivre.
  ///
  /// In fr, this message translates to:
  /// **'Suivre'**
  String get suivre;

  /// No description provided for @suivreEnRetour.
  ///
  /// In fr, this message translates to:
  /// **'Suivre en retour'**
  String get suivreEnRetour;

  /// No description provided for @supprimer.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get supprimer;

  /// No description provided for @supprimerCeBrouillon.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce brouillon ?'**
  String get supprimerCeBrouillon;

  /// No description provided for @supprimerCeBrouillonSeul.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce brouillon'**
  String get supprimerCeBrouillonSeul;

  /// No description provided for @supprimerCeCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce commentaire ?'**
  String get supprimerCeCommentaire;

  /// No description provided for @supprimerCetInstant.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cet Instant'**
  String get supprimerCetInstant;

  /// No description provided for @supprimerCettePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette photo'**
  String get supprimerCettePhoto;

  /// No description provided for @supprimerCettePhotoQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette photo ?'**
  String get supprimerCettePhotoQuestion;

  /// No description provided for @supprimerLaListe.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la liste'**
  String get supprimerLaListe;

  /// No description provided for @supprimerLaPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la photo'**
  String get supprimerLaPhoto;

  /// No description provided for @supprimerLaTable.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la Table'**
  String get supprimerLaTable;

  /// No description provided for @supprimerMonCompte.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get supprimerMonCompte;

  /// No description provided for @supprimerNom.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {nom} » ?'**
  String supprimerNom(Object nom);

  /// No description provided for @supprimerQuoi.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {quoi} ?'**
  String supprimerQuoi(Object quoi);

  /// No description provided for @supprimerSuite.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer…'**
  String get supprimerSuite;

  /// No description provided for @supprimerVotreCompte.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer votre compte ?'**
  String get supprimerVotreCompte;

  /// No description provided for @surLaCarte.
  ///
  /// In fr, this message translates to:
  /// **'Sur la carte'**
  String get surLaCarte;

  /// No description provided for @surPlace.
  ///
  /// In fr, this message translates to:
  /// **'Sur place'**
  String get surPlace;

  /// No description provided for @surValeurPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'sur {valeur} personnes'**
  String surValeurPersonnes(Object valeur);

  /// No description provided for @surVotreProfilLOnglet.
  ///
  /// In fr, this message translates to:
  /// **'Sur votre profil, l’onglet Listes range vos restaurants comme vous l’entendez.'**
  String get surVotreProfilLOnglet;

  /// No description provided for @tablCEstLeCarnet.
  ///
  /// In fr, this message translates to:
  /// **'Tabl, c\'est le carnet de tes sorties resto, entre amis.'**
  String get tablCEstLeCarnet;

  /// No description provided for @tables.
  ///
  /// In fr, this message translates to:
  /// **'Tables'**
  String get tables;

  /// No description provided for @tablEstPriveParDefaut.
  ///
  /// In fr, this message translates to:
  /// **'Tabl est privé par défaut : tu choisis qui voit ce que tu publies.'**
  String get tablEstPriveParDefaut;

  /// No description provided for @tablLesRangeEnRepas.
  ///
  /// In fr, this message translates to:
  /// **'Tabl les range en repas'**
  String get tablLesRangeEnRepas;

  /// No description provided for @tablNeLitQueLa.
  ///
  /// In fr, this message translates to:
  /// **'Tabl ne lit que la date et le lieu des photos choisies.'**
  String get tablNeLitQueLa;

  /// No description provided for @tablRangeVosPhotosEn.
  ///
  /// In fr, this message translates to:
  /// **'Tabl range vos photos en repas, vous vérifiez.'**
  String get tablRangeVosPhotosEn;

  /// No description provided for @tablReserveAuxPlusDe.
  ///
  /// In fr, this message translates to:
  /// **'Tabl est réservé aux personnes de {age} ans ou plus.'**
  String tablReserveAuxPlusDe(int age);

  /// No description provided for @tags.
  ///
  /// In fr, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @telQueLaListeEstRangee.
  ///
  /// In fr, this message translates to:
  /// **'Tel que la liste est rangée'**
  String get telQueLaListeEstRangee;

  /// No description provided for @termine.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get termine;

  /// No description provided for @terminer.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get terminer;

  /// No description provided for @terminerValeur.
  ///
  /// In fr, this message translates to:
  /// **'Terminer · {valeur}'**
  String terminerValeur(Object valeur);

  /// No description provided for @terrasse.
  ///
  /// In fr, this message translates to:
  /// **'Terrasse'**
  String get terrasse;

  /// No description provided for @toi.
  ///
  /// In fr, this message translates to:
  /// **'Toi'**
  String get toi;

  /// No description provided for @toilettes.
  ///
  /// In fr, this message translates to:
  /// **'Toilettes'**
  String get toilettes;

  /// No description provided for @toilettesAdaptees.
  ///
  /// In fr, this message translates to:
  /// **'Toilettes adaptées'**
  String get toilettesAdaptees;

  /// No description provided for @toiMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'toi'**
  String get toiMinuscule;

  /// No description provided for @toiSonPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Toi & {sonPseudo}'**
  String toiSonPseudo(Object sonPseudo);

  /// No description provided for @tonMessage.
  ///
  /// In fr, this message translates to:
  /// **'Ton message'**
  String get tonMessage;

  /// No description provided for @tonMessageEstBienArrive.
  ///
  /// In fr, this message translates to:
  /// **'Ton message est bien arrivé : toute l’équipe va le lire.'**
  String get tonMessageEstBienArrive;

  /// No description provided for @tonProfilGardeUneTrace.
  ///
  /// In fr, this message translates to:
  /// **'Ton profil garde une trace de tes découvertes culinaires.'**
  String get tonProfilGardeUneTrace;

  /// No description provided for @top.
  ///
  /// In fr, this message translates to:
  /// **'TOP'**
  String get top;

  /// No description provided for @top3.
  ///
  /// In fr, this message translates to:
  /// **'TOP 3'**
  String get top3;

  /// No description provided for @top3DuFil.
  ///
  /// In fr, this message translates to:
  /// **'Top 3 du Fil'**
  String get top3DuFil;

  /// No description provided for @top3Restaurants.
  ///
  /// In fr, this message translates to:
  /// **'Top 3 restaurants'**
  String get top3Restaurants;

  /// No description provided for @top3Villes.
  ///
  /// In fr, this message translates to:
  /// **'Top 3 villes'**
  String get top3Villes;

  /// No description provided for @topPalier.
  ///
  /// In fr, this message translates to:
  /// **'Top {palier} %'**
  String topPalier(Object palier);

  /// No description provided for @totalInstants.
  ///
  /// In fr, this message translates to:
  /// **'{total} Instants'**
  String totalInstants(Object total);

  /// No description provided for @touchez.
  ///
  /// In fr, this message translates to:
  /// **'Touchez'**
  String get touchez;

  /// No description provided for @touchezAbonnements.
  ///
  /// In fr, this message translates to:
  /// **'Touchez abonnements'**
  String get touchezAbonnements;

  /// No description provided for @touchezCeQueVousAvez.
  ///
  /// In fr, this message translates to:
  /// **'Touchez ce que vous avez vu.'**
  String get touchezCeQueVousAvez;

  /// No description provided for @touchezCeQuiVousConcerne.
  ///
  /// In fr, this message translates to:
  /// **'Touchez ce qui vous concerne.'**
  String get touchezCeQuiVousConcerne;

  /// No description provided for @touchezEnUneSurLa.
  ///
  /// In fr, this message translates to:
  /// **'Touchez-en une sur la carte, ou voyez-les toutes ici, en liste.'**
  String get touchezEnUneSurLa;

  /// No description provided for @touchezLaBoussole.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la boussole'**
  String get touchezLaBoussole;

  /// No description provided for @touchezLe.
  ///
  /// In fr, this message translates to:
  /// **'Touchez-le'**
  String get touchezLe;

  /// No description provided for @touchezLeMarquePageD.
  ///
  /// In fr, this message translates to:
  /// **'Touchez le marque-page d’une publication : le restaurant rejoint vos Envies, dans Explorer.'**
  String get touchezLeMarquePageD;

  /// No description provided for @touchezLEmoji.
  ///
  /// In fr, this message translates to:
  /// **'Touchez l’émoji'**
  String get touchezLEmoji;

  /// No description provided for @touchezMaCarte.
  ///
  /// In fr, this message translates to:
  /// **'Touchez Ma carte'**
  String get touchezMaCarte;

  /// No description provided for @touchezOuGlissezSurLes.
  ///
  /// In fr, this message translates to:
  /// **'Touchez ou glissez sur les étoiles. Tout est facultatif ; leur moyenne fait la note du moment, jamais montrée sur la fiche du restaurant.'**
  String get touchezOuGlissezSurLes;

  /// No description provided for @toujoursEnBrouillonPubliezLe.
  ///
  /// In fr, this message translates to:
  /// **'Toujours en brouillon. Publiez-le tant que le souvenir est frais.'**
  String get toujoursEnBrouillonPubliezLe;

  /// No description provided for @tous.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get tous;

  /// No description provided for @tousLesRestaurants.
  ///
  /// In fr, this message translates to:
  /// **'Tous les restaurants'**
  String get tousLesRestaurants;

  /// No description provided for @tousLesUtilisateursDeTabl.
  ///
  /// In fr, this message translates to:
  /// **'Tous les utilisateurs de Tabl pourront voir vos moments partagés avec \"Tout le monde\" et vous suivre sans demande. Les demandes en attente seront acceptées.'**
  String get tousLesUtilisateursDeTabl;

  /// No description provided for @tousLesUtilisateursDeTablPeuvent.
  ///
  /// In fr, this message translates to:
  /// **'Tous les utilisateurs de Tabl peuvent voir vos moments et vous suivre.'**
  String get tousLesUtilisateursDeTablPeuvent;

  /// No description provided for @tout.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get tout;

  /// No description provided for @toutEffacer.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get toutEffacer;

  /// No description provided for @toutes.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get toutes;

  /// No description provided for @toutesAnneesValeurValeur2.
  ///
  /// In fr, this message translates to:
  /// **'Toutes années {valeur} · {valeur2}'**
  String toutesAnneesValeurValeur2(Object valeur, Object valeur2);

  /// No description provided for @toutesVosRelationsSontDeja.
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos relations sont déjà dans cette Table.'**
  String get toutesVosRelationsSontDeja;

  /// No description provided for @toutLeMonde.
  ///
  /// In fr, this message translates to:
  /// **'Tout le monde'**
  String get toutLeMonde;

  /// No description provided for @toutLeMondeSauf.
  ///
  /// In fr, this message translates to:
  /// **'Tout le monde sauf…'**
  String get toutLeMondeSauf;

  /// No description provided for @toutLeMondeSaufNbPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'Tout le monde sauf {n, plural, one{{n} personne} other{{n} personnes}}'**
  String toutLeMondeSaufNbPersonnes(int n);

  /// No description provided for @toutLeMondeSeulementQuelques.
  ///
  /// In fr, this message translates to:
  /// **'Tout le monde, seulement quelques personnes, ou tout le monde sauf certaines.'**
  String get toutLeMondeSeulementQuelques;

  /// No description provided for @toutPartDeCetteBarre.
  ///
  /// In fr, this message translates to:
  /// **'Tout part de cette barre : le Fil, la carte, + pour publier, vos Tables et votre profil.'**
  String get toutPartDeCetteBarre;

  /// No description provided for @toutPartDIci.
  ///
  /// In fr, this message translates to:
  /// **'Tout part d’ici'**
  String get toutPartDIci;

  /// No description provided for @tresBienNotes.
  ///
  /// In fr, this message translates to:
  /// **'Très bien notés'**
  String get tresBienNotes;

  /// No description provided for @triePar.
  ///
  /// In fr, this message translates to:
  /// **'Trié par '**
  String get triePar;

  /// No description provided for @troisTempsEtRienSans.
  ///
  /// In fr, this message translates to:
  /// **'Trois temps, et rien sans votre accord.'**
  String get troisTempsEtRienSans;

  /// No description provided for @tropDeTentativesRecentesReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives récentes. Réessayez dans quelques minutes.'**
  String get tropDeTentativesRecentesReessayez;

  /// No description provided for @trouverDesPersonnes.
  ///
  /// In fr, this message translates to:
  /// **'Trouver des personnes'**
  String get trouverDesPersonnes;

  /// No description provided for @tuMeConseillesDAller.
  ///
  /// In fr, this message translates to:
  /// **'Tu me conseilles d\'aller chez {restaurant} ?'**
  String tuMeConseillesDAller(Object restaurant);

  /// No description provided for @typeBrunch.
  ///
  /// In fr, this message translates to:
  /// **'Brunch'**
  String get typeBrunch;

  /// No description provided for @typeBurger.
  ///
  /// In fr, this message translates to:
  /// **'Burger'**
  String get typeBurger;

  /// No description provided for @typeGrillades.
  ///
  /// In fr, this message translates to:
  /// **'Grillades'**
  String get typeGrillades;

  /// No description provided for @typePoisson.
  ///
  /// In fr, this message translates to:
  /// **'Poisson'**
  String get typePoisson;

  /// No description provided for @typeSandwich.
  ///
  /// In fr, this message translates to:
  /// **'Sandwichs'**
  String get typeSandwich;

  /// No description provided for @typeVegetarien.
  ///
  /// In fr, this message translates to:
  /// **'Végétarien'**
  String get typeVegetarien;

  /// No description provided for @unBug.
  ///
  /// In fr, this message translates to:
  /// **'Un bug'**
  String get unBug;

  /// No description provided for @unBugUneIdeeUne.
  ///
  /// In fr, this message translates to:
  /// **'Un bug, une idée, une question'**
  String get unBugUneIdeeUne;

  /// No description provided for @unCompteBloqueNeVoit.
  ///
  /// In fr, this message translates to:
  /// **'Un compte bloqué ne voit plus vos moments, et vous ne voyez plus les siens.'**
  String get unCompteBloqueNeVoit;

  /// No description provided for @unCompteExisteDejaAvec.
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec cette adresse.'**
  String get unCompteExisteDejaAvec;

  /// No description provided for @uneAdresseAGarder.
  ///
  /// In fr, this message translates to:
  /// **'Une adresse à garder ?'**
  String get uneAdresseAGarder;

  /// No description provided for @uneAdresseEnTete.
  ///
  /// In fr, this message translates to:
  /// **'Une adresse en tête ?'**
  String get uneAdresseEnTete;

  /// No description provided for @uneAstuce.
  ///
  /// In fr, this message translates to:
  /// **'Une astuce'**
  String get uneAstuce;

  /// No description provided for @uneAutrePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Une autre photo ?'**
  String get uneAutrePhoto;

  /// No description provided for @uneCuisineLesAdressesOu.
  ///
  /// In fr, this message translates to:
  /// **'Une cuisine, les adresses où l’on revient, le réseau étendu…'**
  String get uneCuisineLesAdressesOu;

  /// No description provided for @uneDateConvientATout.
  ///
  /// In fr, this message translates to:
  /// **'Une date convient à tout le monde.'**
  String get uneDateConvientATout;

  /// No description provided for @uneDemande.
  ///
  /// In fr, this message translates to:
  /// **'Une demande'**
  String get uneDemande;

  /// No description provided for @uneErreurEstSurvenueReessayez.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Réessayez.'**
  String get uneErreurEstSurvenueReessayez;

  /// No description provided for @uneEtoileParRestaurantRangees.
  ///
  /// In fr, this message translates to:
  /// **'Une étoile par restaurant, rangées par pays : votre ciel grandit à chaque repas.'**
  String get uneEtoileParRestaurantRangees;

  /// No description provided for @uneFete.
  ///
  /// In fr, this message translates to:
  /// **'Une fête'**
  String get uneFete;

  /// No description provided for @uneFois.
  ///
  /// In fr, this message translates to:
  /// **'Une fois'**
  String get uneFois;

  /// No description provided for @uneIdee.
  ///
  /// In fr, this message translates to:
  /// **'Une idée'**
  String get uneIdee;

  /// No description provided for @unToucherPourAimer.
  ///
  /// In fr, this message translates to:
  /// **'Un toucher pour aimer. Restez appuyé pour choisir un autre émoji.'**
  String get unToucherPourAimer;

  /// No description provided for @unePersonne.
  ///
  /// In fr, this message translates to:
  /// **'Une personne'**
  String get unePersonne;

  /// No description provided for @unePhotoDuTelephone.
  ///
  /// In fr, this message translates to:
  /// **'Une photo du téléphone'**
  String get unePhotoDuTelephone;

  /// No description provided for @unePhraseSuffitAExpliquer.
  ///
  /// In fr, this message translates to:
  /// **'Une phrase suffit à expliquer le « ça dépend »'**
  String get unePhraseSuffitAExpliquer;

  /// No description provided for @uneQuestionUnMotPour.
  ///
  /// In fr, this message translates to:
  /// **'Une question, un mot pour l’équipe'**
  String get uneQuestionUnMotPour;

  /// No description provided for @uneTable.
  ///
  /// In fr, this message translates to:
  /// **'Une Table'**
  String get uneTable;

  /// No description provided for @uneVilleUnQuartierUne.
  ///
  /// In fr, this message translates to:
  /// **'Une ville, un quartier, une rue, ou le nom d’un restaurant.'**
  String get uneVilleUnQuartierUne;

  /// No description provided for @unInstantDeVotreExperience.
  ///
  /// In fr, this message translates to:
  /// **'Un instant de votre expérience — quelques secondes, puis c\'est gardé.'**
  String get unInstantDeVotreExperience;

  /// No description provided for @unLieuACorriger.
  ///
  /// In fr, this message translates to:
  /// **'Un lieu à corriger'**
  String get unLieuACorriger;

  /// No description provided for @unLieuAVousComme.
  ///
  /// In fr, this message translates to:
  /// **'Un lieu à vous, comme « Chez mes parents ». Seul son nom apparaît sur vos souvenirs : jamais d\'adresse ni de position, et personne d\'autre ne le retrouve.'**
  String get unLieuAVousComme;

  /// No description provided for @unMomentOuUnCompte.
  ///
  /// In fr, this message translates to:
  /// **'Un moment ou un compte qui pose problème'**
  String get unMomentOuUnCompte;

  /// No description provided for @unMotDesNotesQui.
  ///
  /// In fr, this message translates to:
  /// **'Un mot, des notes, qui était là : tout est facultatif.'**
  String get unMotDesNotesQui;

  /// No description provided for @unNouveauDrapeauSurVotre.
  ///
  /// In fr, this message translates to:
  /// **'Un nouveau drapeau sur votre couverture'**
  String get unNouveauDrapeauSurVotre;

  /// No description provided for @unPetitDejeunerEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Un petit-déjeuner en cours ? Partagez-le avec +'**
  String get unPetitDejeunerEnCours;

  /// No description provided for @unRepasParCarteVerifiez.
  ///
  /// In fr, this message translates to:
  /// **'Un repas par carte. Vérifiez le restaurant, puis ajoutez-le ; touchez une photo pour la déplacer.'**
  String get unRepasParCarteVerifiez;

  /// No description provided for @unSouciUneIdee.
  ///
  /// In fr, this message translates to:
  /// **'Un souci, une idée ?'**
  String get unSouciUneIdee;

  /// No description provided for @valeurConnaitCetteAdresse.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} connaît cette adresse'**
  String valeurConnaitCetteAdresse(Object valeur);

  /// No description provided for @valeurEtLast.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} et {last}'**
  String valeurEtLast(Object valeur, Object last);

  /// No description provided for @valeurEtValeur2ConnaissentCette.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} et {valeur2} connaissent cette adresse'**
  String valeurEtValeur2ConnaissentCette(Object valeur, Object valeur2);

  /// No description provided for @valeurH.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} h'**
  String valeurH(Object valeur);

  /// No description provided for @valeurHValeur2H.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} h {valeur2}'**
  String valeurHValeur2H(Object valeur, Object valeur2);

  /// No description provided for @valeurMieuxNoteParmi.
  ///
  /// In fr, this message translates to:
  /// **'{valeur} mieux noté {parmi}.'**
  String valeurMieuxNoteParmi(Object valeur, Object parmi);

  /// No description provided for @valeurRepasRepasValeur2.
  ///
  /// In fr, this message translates to:
  /// **'{tables} · {repas} repas · {villes}'**
  String valeurRepasRepasValeur2(Object tables, int repas, Object villes);

  /// No description provided for @valeurValeur2EtValeur3.
  ///
  /// In fr, this message translates to:
  /// **'{valeur}, {valeur2} et {valeur3}'**
  String valeurValeur2EtValeur3(Object valeur, Object valeur2, Object valeur3);

  /// No description provided for @valeurValeur2EtValeur3Autres.
  ///
  /// In fr, this message translates to:
  /// **'{valeur}, {valeur2} et {n, plural, one{{n} autre} other{{n} autres}} connaissent cette adresse'**
  String valeurValeur2EtValeur3Autres(Object valeur, Object valeur2, int n);

  /// No description provided for @valider.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get valider;

  /// No description provided for @vegan.
  ///
  /// In fr, this message translates to:
  /// **'Vegan'**
  String get vegan;

  /// No description provided for @vegetarien.
  ///
  /// In fr, this message translates to:
  /// **'Végétarien'**
  String get vegetarien;

  /// No description provided for @verifieTaBoiteMail.
  ///
  /// In fr, this message translates to:
  /// **'Vérifie ta boîte mail'**
  String get verifieTaBoiteMail;

  /// No description provided for @verifiezLOrthographeDuPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez l\'orthographe du pseudo.'**
  String get verifiezLOrthographeDuPseudo;

  /// No description provided for @verifiezVotreConnexion.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre connexion.'**
  String get verifiezVotreConnexion;

  /// No description provided for @verteMate.
  ///
  /// In fr, this message translates to:
  /// **'Verte mate'**
  String get verteMate;

  /// No description provided for @veutVousSuivre.
  ///
  /// In fr, this message translates to:
  /// **'Veut vous suivre'**
  String get veutVousSuivre;

  /// No description provided for @ville.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get ville;

  /// No description provided for @villeAixLaChapelle.
  ///
  /// In fr, this message translates to:
  /// **'Aix-la-Chapelle'**
  String get villeAixLaChapelle;

  /// No description provided for @villeAlost.
  ///
  /// In fr, this message translates to:
  /// **'Alost'**
  String get villeAlost;

  /// No description provided for @villeAmsterdam.
  ///
  /// In fr, this message translates to:
  /// **'Amsterdam'**
  String get villeAmsterdam;

  /// No description provided for @villeAnvers.
  ///
  /// In fr, this message translates to:
  /// **'Anvers'**
  String get villeAnvers;

  /// No description provided for @villeArlon.
  ///
  /// In fr, this message translates to:
  /// **'Arlon'**
  String get villeArlon;

  /// No description provided for @villeAthenes.
  ///
  /// In fr, this message translates to:
  /// **'Athènes'**
  String get villeAthenes;

  /// No description provided for @villeAudenarde.
  ///
  /// In fr, this message translates to:
  /// **'Audenarde'**
  String get villeAudenarde;

  /// No description provided for @villeAuderghem.
  ///
  /// In fr, this message translates to:
  /// **'Auderghem'**
  String get villeAuderghem;

  /// No description provided for @villeBale.
  ///
  /// In fr, this message translates to:
  /// **'Bâle'**
  String get villeBale;

  /// No description provided for @villeBarcelone.
  ///
  /// In fr, this message translates to:
  /// **'Barcelone'**
  String get villeBarcelone;

  /// No description provided for @villeBerchemSainteAgathe.
  ///
  /// In fr, this message translates to:
  /// **'Berchem-Sainte-Agathe'**
  String get villeBerchemSainteAgathe;

  /// No description provided for @villeBerlin.
  ///
  /// In fr, this message translates to:
  /// **'Berlin'**
  String get villeBerlin;

  /// No description provided for @villeBologne.
  ///
  /// In fr, this message translates to:
  /// **'Bologne'**
  String get villeBologne;

  /// No description provided for @villeBordeaux.
  ///
  /// In fr, this message translates to:
  /// **'Bordeaux'**
  String get villeBordeaux;

  /// No description provided for @villeBruges.
  ///
  /// In fr, this message translates to:
  /// **'Bruges'**
  String get villeBruges;

  /// No description provided for @villeBruxelles.
  ///
  /// In fr, this message translates to:
  /// **'Bruxelles'**
  String get villeBruxelles;

  /// No description provided for @villeCologne.
  ///
  /// In fr, this message translates to:
  /// **'Cologne'**
  String get villeCologne;

  /// No description provided for @villeCopenhague.
  ///
  /// In fr, this message translates to:
  /// **'Copenhague'**
  String get villeCopenhague;

  /// No description provided for @villeCourtrai.
  ///
  /// In fr, this message translates to:
  /// **'Courtrai'**
  String get villeCourtrai;

  /// No description provided for @villeCracovie.
  ///
  /// In fr, this message translates to:
  /// **'Cracovie'**
  String get villeCracovie;

  /// No description provided for @villeDixmude.
  ///
  /// In fr, this message translates to:
  /// **'Dixmude'**
  String get villeDixmude;

  /// No description provided for @villeDublin.
  ///
  /// In fr, this message translates to:
  /// **'Dublin'**
  String get villeDublin;

  /// No description provided for @villeDunkerque.
  ///
  /// In fr, this message translates to:
  /// **'Dunkerque'**
  String get villeDunkerque;

  /// No description provided for @villeEdimbourg.
  ///
  /// In fr, this message translates to:
  /// **'Édimbourg'**
  String get villeEdimbourg;

  /// No description provided for @villeFlorence.
  ///
  /// In fr, this message translates to:
  /// **'Florence'**
  String get villeFlorence;

  /// No description provided for @villeForest.
  ///
  /// In fr, this message translates to:
  /// **'Forest'**
  String get villeForest;

  /// No description provided for @villeFrancfort.
  ///
  /// In fr, this message translates to:
  /// **'Francfort'**
  String get villeFrancfort;

  /// No description provided for @villeFurnes.
  ///
  /// In fr, this message translates to:
  /// **'Furnes'**
  String get villeFurnes;

  /// No description provided for @villeGand.
  ///
  /// In fr, this message translates to:
  /// **'Gand'**
  String get villeGand;

  /// No description provided for @villeGenes.
  ///
  /// In fr, this message translates to:
  /// **'Gênes'**
  String get villeGenes;

  /// No description provided for @villeGeneve.
  ///
  /// In fr, this message translates to:
  /// **'Genève'**
  String get villeGeneve;

  /// No description provided for @villeGrammont.
  ///
  /// In fr, this message translates to:
  /// **'Grammont'**
  String get villeGrammont;

  /// No description provided for @villeHal.
  ///
  /// In fr, this message translates to:
  /// **'Hal'**
  String get villeHal;

  /// No description provided for @villeHambourg.
  ///
  /// In fr, this message translates to:
  /// **'Hambourg'**
  String get villeHambourg;

  /// No description provided for @villeIstanbul.
  ///
  /// In fr, this message translates to:
  /// **'Istanbul'**
  String get villeIstanbul;

  /// No description provided for @villeIxelles.
  ///
  /// In fr, this message translates to:
  /// **'Ixelles'**
  String get villeIxelles;

  /// No description provided for @villeLaHaye.
  ///
  /// In fr, this message translates to:
  /// **'La Haye'**
  String get villeLaHaye;

  /// No description provided for @villeLiege.
  ///
  /// In fr, this message translates to:
  /// **'Liège'**
  String get villeLiege;

  /// No description provided for @villeLierre.
  ///
  /// In fr, this message translates to:
  /// **'Lierre'**
  String get villeLierre;

  /// No description provided for @villeLille.
  ///
  /// In fr, this message translates to:
  /// **'Lille'**
  String get villeLille;

  /// No description provided for @villeLisbonne.
  ///
  /// In fr, this message translates to:
  /// **'Lisbonne'**
  String get villeLisbonne;

  /// No description provided for @villeLondres.
  ///
  /// In fr, this message translates to:
  /// **'Londres'**
  String get villeLondres;

  /// No description provided for @villeLouvain.
  ///
  /// In fr, this message translates to:
  /// **'Louvain'**
  String get villeLouvain;

  /// No description provided for @villeLuxembourg.
  ///
  /// In fr, this message translates to:
  /// **'Luxembourg'**
  String get villeLuxembourg;

  /// No description provided for @villeMalines.
  ///
  /// In fr, this message translates to:
  /// **'Malines'**
  String get villeMalines;

  /// No description provided for @villeMarrakech.
  ///
  /// In fr, this message translates to:
  /// **'Marrakech'**
  String get villeMarrakech;

  /// No description provided for @villeMarseille.
  ///
  /// In fr, this message translates to:
  /// **'Marseille'**
  String get villeMarseille;

  /// No description provided for @villeMenin.
  ///
  /// In fr, this message translates to:
  /// **'Menin'**
  String get villeMenin;

  /// No description provided for @villeMexico.
  ///
  /// In fr, this message translates to:
  /// **'Mexico'**
  String get villeMexico;

  /// No description provided for @villeMilan.
  ///
  /// In fr, this message translates to:
  /// **'Milan'**
  String get villeMilan;

  /// No description provided for @villeMolenbeekSaintJean.
  ///
  /// In fr, this message translates to:
  /// **'Molenbeek-Saint-Jean'**
  String get villeMolenbeekSaintJean;

  /// No description provided for @villeMons.
  ///
  /// In fr, this message translates to:
  /// **'Mons'**
  String get villeMons;

  /// No description provided for @villeMoscou.
  ///
  /// In fr, this message translates to:
  /// **'Moscou'**
  String get villeMoscou;

  /// No description provided for @villeMunich.
  ///
  /// In fr, this message translates to:
  /// **'Munich'**
  String get villeMunich;

  /// No description provided for @villeNamur.
  ///
  /// In fr, this message translates to:
  /// **'Namur'**
  String get villeNamur;

  /// No description provided for @villeNaples.
  ///
  /// In fr, this message translates to:
  /// **'Naples'**
  String get villeNaples;

  /// No description provided for @villeNewYork.
  ///
  /// In fr, this message translates to:
  /// **'New York'**
  String get villeNewYork;

  /// No description provided for @villeNice.
  ///
  /// In fr, this message translates to:
  /// **'Nice'**
  String get villeNice;

  /// No description provided for @villeNivelles.
  ///
  /// In fr, this message translates to:
  /// **'Nivelles'**
  String get villeNivelles;

  /// No description provided for @villeOstende.
  ///
  /// In fr, this message translates to:
  /// **'Ostende'**
  String get villeOstende;

  /// No description provided for @villePalerme.
  ///
  /// In fr, this message translates to:
  /// **'Palerme'**
  String get villePalerme;

  /// No description provided for @villeParis.
  ///
  /// In fr, this message translates to:
  /// **'Paris'**
  String get villeParis;

  /// No description provided for @villePrague.
  ///
  /// In fr, this message translates to:
  /// **'Prague'**
  String get villePrague;

  /// No description provided for @villeProposeParProposePar.
  ///
  /// In fr, this message translates to:
  /// **'{ville} · Proposé par {proposePar}'**
  String villeProposeParProposePar(Object ville, Object proposePar);

  /// No description provided for @villeQuartierAdresse.
  ///
  /// In fr, this message translates to:
  /// **'Ville, quartier, adresse'**
  String get villeQuartierAdresse;

  /// No description provided for @villeRenaix.
  ///
  /// In fr, this message translates to:
  /// **'Renaix'**
  String get villeRenaix;

  /// No description provided for @villeRepasRepas.
  ///
  /// In fr, this message translates to:
  /// **'{ville} · {repas} repas'**
  String villeRepasRepas(Object ville, int repas);

  /// No description provided for @villeRome.
  ///
  /// In fr, this message translates to:
  /// **'Rome'**
  String get villeRome;

  /// No description provided for @villeSaintGilles.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Gilles'**
  String get villeSaintGilles;

  /// No description provided for @villeSaintJosseTenNoode.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Josse-ten-Noode'**
  String get villeSaintJosseTenNoode;

  /// No description provided for @villeSaintTrond.
  ///
  /// In fr, this message translates to:
  /// **'Saint-Trond'**
  String get villeSaintTrond;

  /// No description provided for @villeSchaerbeek.
  ///
  /// In fr, this message translates to:
  /// **'Schaerbeek'**
  String get villeSchaerbeek;

  /// No description provided for @villeSeville.
  ///
  /// In fr, this message translates to:
  /// **'Séville'**
  String get villeSeville;

  /// No description provided for @villeStockholm.
  ///
  /// In fr, this message translates to:
  /// **'Stockholm'**
  String get villeStockholm;

  /// No description provided for @villeStrasbourg.
  ///
  /// In fr, this message translates to:
  /// **'Strasbourg'**
  String get villeStrasbourg;

  /// No description provided for @villeTermonde.
  ///
  /// In fr, this message translates to:
  /// **'Termonde'**
  String get villeTermonde;

  /// No description provided for @villeTirlemont.
  ///
  /// In fr, this message translates to:
  /// **'Tirlemont'**
  String get villeTirlemont;

  /// No description provided for @villeTokyo.
  ///
  /// In fr, this message translates to:
  /// **'Tokyo'**
  String get villeTokyo;

  /// No description provided for @villeTongres.
  ///
  /// In fr, this message translates to:
  /// **'Tongres'**
  String get villeTongres;

  /// No description provided for @villeTournai.
  ///
  /// In fr, this message translates to:
  /// **'Tournai'**
  String get villeTournai;

  /// No description provided for @villeTreves.
  ///
  /// In fr, this message translates to:
  /// **'Trèves'**
  String get villeTreves;

  /// No description provided for @villeTurin.
  ///
  /// In fr, this message translates to:
  /// **'Turin'**
  String get villeTurin;

  /// No description provided for @villeUccle.
  ///
  /// In fr, this message translates to:
  /// **'Uccle'**
  String get villeUccle;

  /// No description provided for @villeVarsovie.
  ///
  /// In fr, this message translates to:
  /// **'Varsovie'**
  String get villeVarsovie;

  /// No description provided for @villeVenise.
  ///
  /// In fr, this message translates to:
  /// **'Venise'**
  String get villeVenise;

  /// No description provided for @villeVerone.
  ///
  /// In fr, this message translates to:
  /// **'Vérone'**
  String get villeVerone;

  /// No description provided for @villeVienne.
  ///
  /// In fr, this message translates to:
  /// **'Vienne'**
  String get villeVienne;

  /// No description provided for @villeVilvorde.
  ///
  /// In fr, this message translates to:
  /// **'Vilvorde'**
  String get villeVilvorde;

  /// No description provided for @villeWatermaelBoitsfort.
  ///
  /// In fr, this message translates to:
  /// **'Watermael-Boitsfort'**
  String get villeWatermaelBoitsfort;

  /// No description provided for @villeWoluweSaintLambert.
  ///
  /// In fr, this message translates to:
  /// **'Woluwe-Saint-Lambert'**
  String get villeWoluweSaintLambert;

  /// No description provided for @villeWoluweSaintPierre.
  ///
  /// In fr, this message translates to:
  /// **'Woluwe-Saint-Pierre'**
  String get villeWoluweSaintPierre;

  /// No description provided for @villeYpres.
  ///
  /// In fr, this message translates to:
  /// **'Ypres'**
  String get villeYpres;

  /// No description provided for @villeZurich.
  ///
  /// In fr, this message translates to:
  /// **'Zurich'**
  String get villeZurich;

  /// No description provided for @vinBio.
  ///
  /// In fr, this message translates to:
  /// **'Vin bio'**
  String get vinBio;

  /// No description provided for @vinNature.
  ///
  /// In fr, this message translates to:
  /// **'Vin nature'**
  String get vinNature;

  /// No description provided for @vins.
  ///
  /// In fr, this message translates to:
  /// **'Vins'**
  String get vins;

  /// No description provided for @visibleSurVotreProfilJamais.
  ///
  /// In fr, this message translates to:
  /// **'Visible sur votre profil, jamais dans le Feed.'**
  String get visibleSurVotreProfilJamais;

  /// No description provided for @visite.
  ///
  /// In fr, this message translates to:
  /// **'visite'**
  String get visite;

  /// No description provided for @visites.
  ///
  /// In fr, this message translates to:
  /// **'Visites'**
  String get visites;

  /// No description provided for @visitesMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'VISITES'**
  String get visitesMajuscule;

  /// No description provided for @visitesMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'visites'**
  String get visitesMinuscule;

  /// No description provided for @voir.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get voir;

  /// No description provided for @voirDAutresInfos.
  ///
  /// In fr, this message translates to:
  /// **'Voir d\'autres infos'**
  String get voirDAutresInfos;

  /// No description provided for @voirLaFiche.
  ///
  /// In fr, this message translates to:
  /// **'Voir la fiche'**
  String get voirLaFiche;

  /// No description provided for @voirLaPhotoDeProfil.
  ///
  /// In fr, this message translates to:
  /// **'Voir la photo de profil'**
  String get voirLaPhotoDeProfil;

  /// No description provided for @voirLaPublication.
  ///
  /// In fr, this message translates to:
  /// **'Voir la publication'**
  String get voirLaPublication;

  /// No description provided for @voirLaRecette.
  ///
  /// In fr, this message translates to:
  /// **'Voir la recette'**
  String get voirLaRecette;

  /// No description provided for @voirLaReponse.
  ///
  /// In fr, this message translates to:
  /// **'Voir la réponse'**
  String get voirLaReponse;

  /// No description provided for @voirLeCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Voir le commentaire'**
  String get voirLeCommentaire;

  /// No description provided for @voirLeProfilDePseudo.
  ///
  /// In fr, this message translates to:
  /// **'Voir le profil de {pseudo}'**
  String voirLeProfilDePseudo(Object pseudo);

  /// No description provided for @voirLeRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Voir le restaurant'**
  String get voirLeRestaurant;

  /// No description provided for @voirLesAdresses.
  ///
  /// In fr, this message translates to:
  /// **'Voir les adresses'**
  String get voirLesAdresses;

  /// No description provided for @voirLesNCuisines.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{Voir la cuisine} other{Voir les {n} cuisines}}'**
  String voirLesNCuisines(int n);

  /// No description provided for @voirLesNombre.
  ///
  /// In fr, this message translates to:
  /// **'Voir les {nombre}'**
  String voirLesNombre(Object nombre);

  /// No description provided for @voirLesNombreCommentaires.
  ///
  /// In fr, this message translates to:
  /// **'Voir les {nombre} commentaires'**
  String voirLesNombreCommentaires(Object nombre);

  /// No description provided for @voirLesNombreReponses.
  ///
  /// In fr, this message translates to:
  /// **'Voir les {nombre} réponses'**
  String voirLesNombreReponses(Object nombre);

  /// No description provided for @voirLesNotes.
  ///
  /// In fr, this message translates to:
  /// **'Voir les notes'**
  String get voirLesNotes;

  /// No description provided for @voirLesNVilles.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{Voir la ville} other{Voir les {n} villes}}'**
  String voirLesNVilles(int n);

  /// No description provided for @voirLesVignettesNombrePhotos.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{Voir la photo de ce moment} other{Voir les {n} photos de ce moment}}'**
  String voirLesVignettesNombrePhotos(int n);

  /// No description provided for @voirLExperience.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'expérience'**
  String get voirLExperience;

  /// No description provided for @voirMaConstellation.
  ///
  /// In fr, this message translates to:
  /// **'Voir ma Constellation'**
  String get voirMaConstellation;

  /// No description provided for @voirMesSouvenirs.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes souvenirs'**
  String get voirMesSouvenirs;

  /// No description provided for @voirMesVilles.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes villes'**
  String get voirMesVilles;

  /// No description provided for @voirMoins.
  ///
  /// In fr, this message translates to:
  /// **'Voir moins'**
  String get voirMoins;

  /// No description provided for @voirSesAdresses.
  ///
  /// In fr, this message translates to:
  /// **'Voir ses adresses'**
  String get voirSesAdresses;

  /// No description provided for @voirLaPhotoEnGrand.
  ///
  /// In fr, this message translates to:
  /// **'Voir la photo en grand'**
  String get voirLaPhotoEnGrand;

  /// No description provided for @voirSesAvis.
  ///
  /// In fr, this message translates to:
  /// **'Voir ses avis'**
  String get voirSesAvis;

  /// No description provided for @voirSurLaCarte.
  ///
  /// In fr, this message translates to:
  /// **'Voir sur la carte'**
  String get voirSurLaCarte;

  /// No description provided for @voirSurLibelle.
  ///
  /// In fr, this message translates to:
  /// **'Voir sur {libelle}'**
  String voirSurLibelle(Object libelle);

  /// No description provided for @voirValeur.
  ///
  /// In fr, this message translates to:
  /// **'Voir {valeur}'**
  String voirValeur(Object valeur);

  /// No description provided for @vosAbonnements.
  ///
  /// In fr, this message translates to:
  /// **'VOS ABONNEMENTS'**
  String get vosAbonnements;

  /// No description provided for @vosAbonnementsMajuscule.
  ///
  /// In fr, this message translates to:
  /// **'Vos abonnements'**
  String get vosAbonnementsMajuscule;

  /// No description provided for @vosAbonnesEtAbonnements.
  ///
  /// In fr, this message translates to:
  /// **'Vos abonnés et abonnements'**
  String get vosAbonnesEtAbonnements;

  /// No description provided for @vosAdressesDansLeCiel.
  ///
  /// In fr, this message translates to:
  /// **'Vos adresses, dans le ciel'**
  String get vosAdressesDansLeCiel;

  /// No description provided for @vosAdressesEnListes.
  ///
  /// In fr, this message translates to:
  /// **'Vos adresses, en listes'**
  String get vosAdressesEnListes;

  /// No description provided for @vosAdressesYSontDeja.
  ///
  /// In fr, this message translates to:
  /// **'Vos adresses y sont déjà, sur la carte.'**
  String get vosAdressesYSontDeja;

  /// No description provided for @vosChiffres.
  ///
  /// In fr, this message translates to:
  /// **'Vos chiffres'**
  String get vosChiffres;

  /// No description provided for @vosDisponibilites.
  ///
  /// In fr, this message translates to:
  /// **'Vos disponibilités'**
  String get vosDisponibilites;

  /// No description provided for @vosMeilleuresAdressesVosVilles.
  ///
  /// In fr, this message translates to:
  /// **'Vos meilleures adresses, vos villes, vos pays. Changez son style dans ⋯.'**
  String get vosMeilleuresAdressesVosVilles;

  /// No description provided for @vosMomentsADeux.
  ///
  /// In fr, this message translates to:
  /// **'Vos moments à deux'**
  String get vosMomentsADeux;

  /// No description provided for @vosMomentsSeRangerontIci.
  ///
  /// In fr, this message translates to:
  /// **'Vos moments se rangeront ici, comme dans un album.'**
  String get vosMomentsSeRangerontIci;

  /// No description provided for @vosNotes.
  ///
  /// In fr, this message translates to:
  /// **'Vos notes'**
  String get vosNotes;

  /// No description provided for @vosPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Vos photos'**
  String get vosPhotos;

  /// No description provided for @vosPremiersPasSontFaits.
  ///
  /// In fr, this message translates to:
  /// **'Vos premiers pas sont faits'**
  String get vosPremiersPasSontFaits;

  /// No description provided for @vosProchesNOntEncore.
  ///
  /// In fr, this message translates to:
  /// **'Vos proches n\'ont encore partagé aucune adresse.'**
  String get vosProchesNOntEncore;

  /// No description provided for @vosRepasDAvant.
  ///
  /// In fr, this message translates to:
  /// **'Vos repas d’avant'**
  String get vosRepasDAvant;

  /// No description provided for @vosRepasDAvantTabl.
  ///
  /// In fr, this message translates to:
  /// **'Vos repas d’avant Tabl'**
  String get vosRepasDAvantTabl;

  /// No description provided for @vosRepasPassesSeRangent.
  ///
  /// In fr, this message translates to:
  /// **'Vos repas passés se rangent à leur date sur votre profil, jamais dans le Feed.'**
  String get vosRepasPassesSeRangent;

  /// No description provided for @vosRestaurantsEntreVous.
  ///
  /// In fr, this message translates to:
  /// **'Vos restaurants, entre vous.'**
  String get vosRestaurantsEntreVous;

  /// No description provided for @vosSouvenirsAjoutesSontConserves.
  ///
  /// In fr, this message translates to:
  /// **'Vos souvenirs ajoutés sont conservés ; les autres repas seront abandonnés.'**
  String get vosSouvenirsAjoutesSontConserves;

  /// No description provided for @vosSouvenirsApparaitrontIciA.
  ///
  /// In fr, this message translates to:
  /// **'Vos souvenirs apparaîtront ici, à leur place sur la carte.'**
  String get vosSouvenirsApparaitrontIciA;

  /// No description provided for @vosSouvenirsApparaitrontIciUne.
  ///
  /// In fr, this message translates to:
  /// **'Vos souvenirs apparaîtront ici, une étoile par restaurant.'**
  String get vosSouvenirsApparaitrontIciUne;

  /// No description provided for @vosSouvenirsOntTrouveLeur.
  ///
  /// In fr, this message translates to:
  /// **'Vos souvenirs ont trouvé leur place.'**
  String get vosSouvenirsOntTrouveLeur;

  /// No description provided for @vosSouvenirsVosMomentsEt.
  ///
  /// In fr, this message translates to:
  /// **'Vos souvenirs, vos moments et leurs photos, vos abonnés, vos abonnements, vos commentaires et vos réactions disparaîtront avec lui. C\'est définitif.'**
  String get vosSouvenirsVosMomentsEt;

  /// No description provided for @vosTables.
  ///
  /// In fr, this message translates to:
  /// **'Vos Tables'**
  String get vosTables;

  /// No description provided for @votreBilanPrive.
  ///
  /// In fr, this message translates to:
  /// **'Votre bilan · privé'**
  String get votreBilanPrive;

  /// No description provided for @votreChoix.
  ///
  /// In fr, this message translates to:
  /// **'Votre choix'**
  String get votreChoix;

  /// No description provided for @votreCiel.
  ///
  /// In fr, this message translates to:
  /// **'Votre ciel'**
  String get votreCiel;

  /// No description provided for @votreCommentaire.
  ///
  /// In fr, this message translates to:
  /// **'Votre commentaire…'**
  String get votreCommentaire;

  /// No description provided for @votreCompteAEteSupprime.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte a été supprimé.'**
  String get votreCompteAEteSupprime;

  /// No description provided for @votreConstellation.
  ///
  /// In fr, this message translates to:
  /// **'Votre Constellation'**
  String get votreConstellation;

  /// No description provided for @votreCouverture.
  ///
  /// In fr, this message translates to:
  /// **'Votre couverture'**
  String get votreCouverture;

  /// No description provided for @votreCouvertureAPrisVie.
  ///
  /// In fr, this message translates to:
  /// **'Votre couverture a pris vie'**
  String get votreCouvertureAPrisVie;

  /// No description provided for @votreHistoireCommenceIci.
  ///
  /// In fr, this message translates to:
  /// **'Votre histoire commence ici.'**
  String get votreHistoireCommenceIci;

  /// No description provided for @votreMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre message'**
  String get votreMessage;

  /// No description provided for @votreMomentChez.
  ///
  /// In fr, this message translates to:
  /// **'Votre moment {chez}'**
  String votreMomentChez(Object chez);

  /// No description provided for @votreMomentEstGardeSur.
  ///
  /// In fr, this message translates to:
  /// **'Votre moment est gardé sur ce téléphone.'**
  String get votreMomentEstGardeSur;

  /// No description provided for @votreMomentSeraEnvoyeDes.
  ///
  /// In fr, this message translates to:
  /// **'Votre moment sera envoyé dès que possible.'**
  String get votreMomentSeraEnvoyeDes;

  /// No description provided for @votreMomentVousAttend.
  ///
  /// In fr, this message translates to:
  /// **'Votre moment vous attend'**
  String get votreMomentVousAttend;

  /// No description provided for @votreNomEstRetireDe.
  ///
  /// In fr, this message translates to:
  /// **'Votre nom est retiré de ce lieu.'**
  String get votreNomEstRetireDe;

  /// No description provided for @votreNote.
  ///
  /// In fr, this message translates to:
  /// **'Votre note'**
  String get votreNote;

  /// No description provided for @votrePosition.
  ///
  /// In fr, this message translates to:
  /// **'Votre position'**
  String get votrePosition;

  /// No description provided for @votrePremier.
  ///
  /// In fr, this message translates to:
  /// **'Votre premier'**
  String get votrePremier;

  /// No description provided for @votrePremierMomentSePublie.
  ///
  /// In fr, this message translates to:
  /// **'Votre premier moment se publie avec +'**
  String get votrePremierMomentSePublie;

  /// No description provided for @votreProchainRepas.
  ///
  /// In fr, this message translates to:
  /// **'Votre prochain repas'**
  String get votreProchainRepas;

  /// No description provided for @votreProfilEstPriveTout.
  ///
  /// In fr, this message translates to:
  /// **'Votre profil est privé : « Tout le monde », ce sont vos abonnés.'**
  String get votreProfilEstPriveTout;

  /// No description provided for @votreQuestionPartAChoisis.
  ///
  /// In fr, this message translates to:
  /// **'Votre question part à {choisisNombre} proches. Leurs réponses resteront privées.'**
  String votreQuestionPartAChoisis(Object choisisNombre);

  /// No description provided for @votreQuestionPartAPseudo.
  ///
  /// In fr, this message translates to:
  /// **'Votre question part à {pseudo}. Sa réponse restera privée.'**
  String votreQuestionPartAPseudo(Object pseudo);

  /// No description provided for @votreReaction.
  ///
  /// In fr, this message translates to:
  /// **'Votre réaction'**
  String get votreReaction;

  /// No description provided for @votreReactionMien.
  ///
  /// In fr, this message translates to:
  /// **'Votre réaction : {mien}'**
  String votreReactionMien(Object mien);

  /// No description provided for @votreReponse.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse…'**
  String get votreReponse;

  /// No description provided for @votreRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Votre restaurant'**
  String get votreRestaurant;

  /// No description provided for @votreSessionAPrisFin.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a pris fin. Reconnectez-vous.'**
  String get votreSessionAPrisFin;

  /// No description provided for @votreTagEstRetire.
  ///
  /// In fr, this message translates to:
  /// **'Votre tag est retiré.'**
  String get votreTagEstRetire;

  /// No description provided for @votreTop3EstComplet.
  ///
  /// In fr, this message translates to:
  /// **'Votre Top 3 est complet'**
  String get votreTop3EstComplet;

  /// No description provided for @votreTop3VousAttend.
  ///
  /// In fr, this message translates to:
  /// **'Votre Top 3 vous attend'**
  String get votreTop3VousAttend;

  /// No description provided for @vous.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get vous;

  /// No description provided for @vousAvezAime.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez aimé'**
  String get vousAvezAime;

  /// No description provided for @vousAvezAtteintLeMaximum.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez atteint le maximum d\'Instants pour cette expérience.'**
  String get vousAvezAtteintLeMaximum;

  /// No description provided for @vousAvezDitNon.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez dit non'**
  String get vousAvezDitNon;

  /// No description provided for @vousChoisissezDesPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Vous choisissez des photos'**
  String get vousChoisissezDesPhotos;

  /// No description provided for @vousConfirmez.
  ///
  /// In fr, this message translates to:
  /// **'Vous confirmez'**
  String get vousConfirmez;

  /// No description provided for @vousDemandeVotreAvisOu.
  ///
  /// In fr, this message translates to:
  /// **' vous demande votre avis{ou}'**
  String vousDemandeVotreAvisOu(Object ou);

  /// No description provided for @vousEtesAJour.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes à jour.'**
  String get vousEtesAJour;

  /// No description provided for @vousEtesPartant.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes partant'**
  String get vousEtesPartant;

  /// No description provided for @vousEtiezAvecQui.
  ///
  /// In fr, this message translates to:
  /// **'Vous étiez avec qui ?'**
  String get vousEtiezAvecQui;

  /// No description provided for @vousEtNbAutresAvezAime.
  ///
  /// In fr, this message translates to:
  /// **'Vous et {n, plural, one{{n} autre} other{{n} autres}} avez aimé'**
  String vousEtNbAutresAvezAime(int n);

  /// No description provided for @vousLesConnaissezPeutEtre.
  ///
  /// In fr, this message translates to:
  /// **'Vous les connaissez peut-être'**
  String get vousLesConnaissezPeutEtre;

  /// No description provided for @vousMinuscule.
  ///
  /// In fr, this message translates to:
  /// **'vous'**
  String get vousMinuscule;

  /// No description provided for @vousNAurezPlusAcces.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'aurez plus accès à cette Table. Vos souvenirs déjà partagés y restent.'**
  String get vousNAurezPlusAcces;

  /// No description provided for @vousNeSuivezPersonne.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne suivez personne'**
  String get vousNeSuivezPersonne;

  /// No description provided for @vousNEtesEncoreAlle.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'êtes encore allé nulle part ici'**
  String get vousNEtesEncoreAlle;

  /// No description provided for @vousNEtesPasD.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’êtes pas d’accord'**
  String get vousNEtesPasD;

  /// No description provided for @vousProposeDAllerOu.
  ///
  /// In fr, this message translates to:
  /// **' vous propose d\'aller{ou}{valeur}'**
  String vousProposeDAllerOu(Object ou, Object valeur);

  /// No description provided for @vousSuit.
  ///
  /// In fr, this message translates to:
  /// **'Vous suit'**
  String get vousSuit;

  /// No description provided for @vousSuitDesormais.
  ///
  /// In fr, this message translates to:
  /// **' vous suit désormais.'**
  String get vousSuitDesormais;

  /// No description provided for @vousVerifiez.
  ///
  /// In fr, this message translates to:
  /// **'Vous vérifiez'**
  String get vousVerifiez;

  /// No description provided for @vousVousSuivez.
  ///
  /// In fr, this message translates to:
  /// **'Vous vous suivez'**
  String get vousVousSuivez;

  /// No description provided for @vousYEtesAlle.
  ///
  /// In fr, this message translates to:
  /// **'Vous y êtes allé'**
  String get vousYEtesAlle;

  /// No description provided for @vousYEtesAlleFois.
  ///
  /// In fr, this message translates to:
  /// **'Vous y êtes allé {fois} fois'**
  String vousYEtesAlleFois(Object fois);

  /// No description provided for @vousYEtesAlleUne.
  ///
  /// In fr, this message translates to:
  /// **'Vous y êtes allé une fois'**
  String get vousYEtesAlleUne;

  /// No description provided for @vousYEtiezComment.
  ///
  /// In fr, this message translates to:
  /// **'Vous y étiez comment ?'**
  String get vousYEtiezComment;

  /// No description provided for @vousYRetournez.
  ///
  /// In fr, this message translates to:
  /// **'Vous y retournez'**
  String get vousYRetournez;

  /// No description provided for @vu.
  ///
  /// In fr, this message translates to:
  /// **'vu'**
  String get vu;

  /// No description provided for @vuSurPlace.
  ///
  /// In fr, this message translates to:
  /// **'Vu sur place'**
  String get vuSurPlace;

  /// No description provided for @vuSurTikTok.
  ///
  /// In fr, this message translates to:
  /// **'Vu sur TikTok ?'**
  String get vuSurTikTok;
}

class _TraductionsDelegate extends LocalizationsDelegate<Traductions> {
  const _TraductionsDelegate();

  @override
  Future<Traductions> load(Locale locale) {
    return SynchronousFuture<Traductions>(lookupTraductions(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'nl',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_TraductionsDelegate old) => false;
}

Traductions lookupTraductions(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return TraductionsDe();
    case 'en':
      return TraductionsEn();
    case 'es':
      return TraductionsEs();
    case 'fr':
      return TraductionsFr();
    case 'it':
      return TraductionsIt();
    case 'nl':
      return TraductionsNl();
    case 'pt':
      return TraductionsPt();
  }

  throw FlutterError(
    'Traductions.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
