// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'traductions.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TraductionsEn extends Traductions {
  TraductionsEn([String locale = 'en']) : super(locale);

  @override
  String get aAccepteVotreDemandeDe => ' accepted your follow request.';

  @override
  String get aAime => 'liked this';

  @override
  String get aAimeVotreCommentaire => ' liked your comment';

  @override
  String aAimeVotreMomentOu(Object ou) {
    return ' liked your moment$ou.';
  }

  @override
  String get aAZ => 'A to Z';

  @override
  String get abandonner => 'Discard';

  @override
  String get abandonnerLesModifications => 'Discard changes?';

  @override
  String get aBoire => 'To drink';

  @override
  String get abonne => 'Following';

  @override
  String get abonnements => 'following';

  @override
  String abonnementsAbonnementsNombre(Object abonnementsNombre) {
    return 'Following · $abonnementsNombre';
  }

  @override
  String get abonnes => 'Followers';

  @override
  String abonnesAbonnesNombre(Object abonnesNombre) {
    return 'Followers · $abonnesNombre';
  }

  @override
  String get abonnesMinuscule => 'followers';

  @override
  String get accepter => 'Accept';

  @override
  String get accessibilite => 'Accessibility';

  @override
  String aCommenteVotreMomentOu(Object ou) {
    return ' commented on your moment$ou';
  }

  @override
  String get active => 'on';

  @override
  String get activeVariante => 'Active';

  @override
  String get aDecouvrir => 'To discover';

  @override
  String get admin => 'Admin';

  @override
  String get adoreParCeuxQueVous => 'Loved by the people you follow.';

  @override
  String get adressesDecouvertes => 'places\ndiscovered';

  @override
  String get affiche => 'Poster';

  @override
  String get afficherLeMotDePasse => 'Show password';

  @override
  String get aideEtContact => 'Help and contact';

  @override
  String get ailleurs => 'Elsewhere';

  @override
  String get aime => 'Liked';

  @override
  String aimerLeCommentaireDePseudo(Object pseudo) {
    return 'Like $pseudo’s comment';
  }

  @override
  String get ajoutAuCalendrierBientotDisponible =>
      'Adding to calendar is coming soon.';

  @override
  String get ajoute => 'Added';

  @override
  String get ajouteAVosEnregistrements => 'Added to your saved places.';

  @override
  String get ajouteAVosEnvies => 'Added to your saved places.';

  @override
  String ajouteMaisImpossibleDeLe(Object valeur) {
    return 'Added, but it could not be shared with $valeur.';
  }

  @override
  String get ajouter => 'Add';

  @override
  String get ajouterAMonProfil => 'Add to my profile';

  @override
  String get ajouterAuCalendrier => 'Add to calendar';

  @override
  String get ajouterCeRepas => 'Add this meal';

  @override
  String get ajouterDesAbonnements => 'Follow more people';

  @override
  String get ajouterDesPhotos => 'Add photos';

  @override
  String get ajouterDesRestaurants => 'Add restaurants';

  @override
  String get ajouterMaPremiereAdresse => '+ Add my first place';

  @override
  String get ajouterMesRepasDAvant => 'Add my past meals';

  @override
  String get ajouterMonMomentIci => 'Add my moment here';

  @override
  String ajouterN(Object n) {
    return 'Add · $n';
  }

  @override
  String get ajouterPlusieursDeManiereIntelligente =>
      'Add several the smart way';

  @override
  String get ajouterUnCommentaire => 'Add a comment…';

  @override
  String get ajouterUneCaptureDEcran => 'Add a screenshot';

  @override
  String get ajouterUneHeure => 'Add a time';

  @override
  String get ajouterUnMot => 'Add a word';

  @override
  String get ajouterUnMotQuestion => 'Add a word?';

  @override
  String get ajouterUnSouvenir => 'Add a memory';

  @override
  String ajoutesSouvenirsAjoutes(Object ajoutes) {
    return '$ajoutes memories added.';
  }

  @override
  String get ajoutezLe => 'Add it';

  @override
  String get ajoutezLesDepuisVosPhotos =>
      'Add them from your photos: the cover fills up.';

  @override
  String get aLaCarteHorsMenu => 'à la carte, not a set menu';

  @override
  String get aLInstant => 'just now';

  @override
  String get allerAilleurs => 'Go elsewhere';

  @override
  String get ambiance => 'Atmosphere';

  @override
  String get amis => 'Friends';

  @override
  String get amisEnregistrementMoiEtVotre =>
      'Friends, Saved, Me, and your Constellation.';

  @override
  String get anime => 'Lively';

  @override
  String get annulee => 'Canceled';

  @override
  String get annulerCancel => 'Cancel';

  @override
  String get annulerLaSortie => 'Cancel the outing?';

  @override
  String get annulerLaSortieSeul => 'Cancel the outing';

  @override
  String get annulerUndo => 'Undo';

  @override
  String get apero => 'drinks';

  @override
  String get aperos => 'drinks';

  @override
  String get aPied => 'On foot';

  @override
  String get appareilPhoto => 'Camera';

  @override
  String get apparence => 'Appearance';

  @override
  String get aPublieUnMomentChez => ' posted a moment at your place.';

  @override
  String get aQuitte => 'Left';

  @override
  String get ardoise => 'Chalkboard';

  @override
  String get aReponduAVotreCommentaire => ' replied to your comment';

  @override
  String aReponduOu(Object ou) {
    return ' replied$ou: ';
  }

  @override
  String get astuce => 'Tip';

  @override
  String get aTable => 'Let’s eat';

  @override
  String aTableEnsembleDepuisValeur(Object valeur, Object year) {
    return 'At the table together since $valeur $year';
  }

  @override
  String get aTableMaintenant => 'At the table now';

  @override
  String aTableMaintenantNombre(Object nombre) {
    return 'At the table now · $nombre';
  }

  @override
  String get aTablePourDejeunerPartagez =>
      'At the table for lunch? Share it with +';

  @override
  String get aTablePourDinerPartagez =>
      'At the table for dinner? Share it with +';

  @override
  String get aTester => 'To try';

  @override
  String get aucunCommentairePourLInstant => 'No comments yet.';

  @override
  String get aucunCompteBloque => 'No blocked accounts';

  @override
  String get aucunCompteTablNEst =>
      'No Tabl account is linked to this account. Create an account first.';

  @override
  String get aucunDeVosAbonnementsN =>
      'None of the people you follow has been there yet.';

  @override
  String get aucuneAdresse => 'No places';

  @override
  String get aucuneAdresseDeVosProches =>
      'None of the places of people close to you match these filters.';

  @override
  String get aucuneAdresseDeVosProchesIci =>
      'No places of people close to you here';

  @override
  String get aucuneConnexionInternet => 'No internet connection';

  @override
  String get aucuneDateNeConvientA => 'No date works for everyone.';

  @override
  String get aucuneEnvieIci => 'No saved places here';

  @override
  String get aucuneEnviePourLInstant =>
      'No saved places yet. Save a place to find it here.';

  @override
  String get aucuneListeACeNom => 'Nothing by that name in these lists.';

  @override
  String get aucuneListePourLInstant => 'No lists yet.';

  @override
  String get aucunePersonneTrouvee => 'No one found.';

  @override
  String get aucunePhotoPublieeEncore =>
      'Your posted photos will show up here. Or pick one from your phone.';

  @override
  String get aucunLienDansCePartage => 'No link in this share.';

  @override
  String get aucunMoment => 'No moments';

  @override
  String get aucunMomentAAfficher => 'No moments to show.';

  @override
  String aucunProcheNeSAppelle(Object requete) {
    return 'Nobody close to you is called “$requete”.';
  }

  @override
  String get aucunRepasRetrouve => 'No meals found';

  @override
  String get aucunRestaurantACeNom =>
      'No restaurant by that name. Try another way.';

  @override
  String get aucunRestaurantDansCetteListe => 'No restaurants in this list.';

  @override
  String aucunRestaurantDeVotreCercle(Object texte) {
    return 'No restaurant in your circle is called “$texte”.';
  }

  @override
  String get aucunRestaurantNeCorrespond => 'No restaurant matches.';

  @override
  String get aucunRestaurantPourLInstant => 'No restaurants yet.';

  @override
  String get aucunRestaurantTrouve => 'No restaurant found.';

  @override
  String get aucunRestaurantTrouvePresDe =>
      'No restaurant found near these photos.';

  @override
  String get aujourdHui => 'today';

  @override
  String get aujourdHuiMajuscule => 'Today';

  @override
  String get aujourdHuiVariante => 'today';

  @override
  String get auMenu => 'On the menu';

  @override
  String get auMoinsDeuxPersonnesQue =>
      'At least two people you follow loved it. You’ve never been there.';

  @override
  String auMoinsLongueurMinMot(Object longueurMinMotDePasse) {
    return 'At least $longueurMinMotDePasse characters.';
  }

  @override
  String auPlusLongueurMaxPseudo(Object longueurMaxPseudo) {
    return 'At most $longueurMaxPseudo characters.';
  }

  @override
  String get auRestaurantTouchezUnePhoto =>
      'At the restaurant, tap +: a photo, a feeling, and your followers see it.';

  @override
  String auteurPseudoCetteSemaine(Object auteurPseudo) {
    return '$auteurPseudo · this week';
  }

  @override
  String auteurPseudoYRetourne(Object auteurPseudo) {
    return '$auteurPseudo goes back';
  }

  @override
  String get automatique => 'Automatic';

  @override
  String get automatiqueMinuscule => 'auto';

  @override
  String get autorisezLaDansLesReglages =>
      'Allow it in your phone’s settings, or choose from your photos.';

  @override
  String get autourDeMoi => 'Around me';

  @override
  String get auTravail => 'At work';

  @override
  String get autreChose => 'Something else';

  @override
  String get autresRestaurants => 'Other places';

  @override
  String aValeurLibelle(Object valeur, Object libelle) {
    return '$valeur $libelle';
  }

  @override
  String get avecDesEnfants => 'With kids';

  @override
  String get avecLeRepasDApres => 'With the next meal';

  @override
  String get avecLeRepasDAvant => 'With the previous meal';

  @override
  String get avecMonChien => 'With my dog';

  @override
  String get avecQui => 'With whom';

  @override
  String avecValeur(Object valeur) {
    return 'with $valeur';
  }

  @override
  String get avecVous => 'With you';

  @override
  String avecVousDansMomentsCommuns(Object momentsCommuns) {
    return 'With you in $momentsCommuns moments';
  }

  @override
  String get avecVousDansUnMoment => 'With you in a moment';

  @override
  String get avisRetire => 'Review removed';

  @override
  String get aVousDeVoter => 'Your turn to vote';

  @override
  String get belleCarteDesVins => 'Great wine list';

  @override
  String get bien => 'Good';

  @override
  String get bientotIciDes => 'Coming soon here:';

  @override
  String get bientotSurLaCarteDes => 'Coming soon to the map:';

  @override
  String get bienvenue => 'Welcome';

  @override
  String get bienvenueSurTabl => 'Welcome to Tabl';

  @override
  String get bieres => 'Beers';

  @override
  String get bieresArtisanales => 'Craft beers';

  @override
  String get bleuNuit => 'Midnight blue';

  @override
  String get bloquer => 'Block';

  @override
  String bloquerAuteurPseudo(Object auteurPseudo) {
    return 'Block $auteurPseudo';
  }

  @override
  String bloquerPseudo(Object pseudo) {
    return 'Block $pseudo?';
  }

  @override
  String get bof => 'Meh';

  @override
  String get bonAppetit => 'Enjoy your meal';

  @override
  String get bonnesAdresses => 'great places';

  @override
  String get bonRetour => 'Welcome back';

  @override
  String get bordeaux => 'Burgundy';

  @override
  String get boucle => 'Hearing loop';

  @override
  String get boucleAuditive => 'Hearing loop';

  @override
  String get brouillonGardeRetrouvezLeAvec =>
      'Draft kept · find it again with “+”';

  @override
  String get brouillons => 'Drafts';

  @override
  String get brunch => 'brunch';

  @override
  String get brunchs => 'brunches';

  @override
  String get caDepend => 'It depends';

  @override
  String get cafe => 'coffee';

  @override
  String get cafes => 'coffees';

  @override
  String get calme => 'Quiet';

  @override
  String get capturesDEcran => 'Screenshots';

  @override
  String get carte => 'Map';

  @override
  String get carteTableNouvelle => 'NEW';

  @override
  String get carteTableVue => 'seen';

  @override
  String get casher => 'Kosher';

  @override
  String get categorieAfricanRestaurant => 'African';

  @override
  String get categorieAmericanRestaurant => 'American';

  @override
  String get categorieArepaRestaurant => 'Arepa';

  @override
  String get categorieAsianRestaurant => 'Asian';

  @override
  String get categorieBagelShop => 'Bagel Shop';

  @override
  String get categorieBakery => 'Bakery';

  @override
  String get categorieBar => 'Bar';

  @override
  String get categorieBarGrill => 'Bar & Grill';

  @override
  String get categorieBbqJoint => 'BBQ Joint';

  @override
  String get categorieBeachBar => 'Beach Bar';

  @override
  String get categorieBeerBar => 'Beer Bar';

  @override
  String get categorieBeerGarden => 'Beer Garden';

  @override
  String get categorieBelgianRestaurant => 'Belgian';

  @override
  String get categorieBistro => 'Bistro';

  @override
  String get categorieBrasserie => 'Brasserie';

  @override
  String get categorieBreakfastSpot => 'Breakfast Spot';

  @override
  String get categorieBrewery => 'Brewery';

  @override
  String get categorieBrunchSpot => 'Brunch Spot';

  @override
  String get categorieBubbleTeaShop => 'Bubble Tea Shop';

  @override
  String get categorieBuffet => 'Buffet';

  @override
  String get categorieBurgerJoint => 'Burger Joint';

  @override
  String get categorieBurritoRestaurant => 'Burrito';

  @override
  String get categorieCafe => 'Café';

  @override
  String get categorieCafeteria => 'Cafeteria';

  @override
  String get categorieCajunAndCreoleRestaurant => 'Cajun and Creole';

  @override
  String get categorieCakeShop => 'Cake Shop';

  @override
  String get categorieCandyStore => 'Candy Store';

  @override
  String get categorieCheesesteakSpot => 'Cheesesteak Spot';

  @override
  String get categorieChickenJoint => 'Chicken Joint';

  @override
  String get categorieChineseRestaurant => 'Chinese';

  @override
  String get categorieChocolateCafe => 'Chocolate Café';

  @override
  String get categorieChocolateStore => 'Chocolate Store';

  @override
  String get categorieChurrascaria => 'Churrascaria';

  @override
  String get categorieCocktailBar => 'Cocktail Bar';

  @override
  String get categorieCoffeeRoaster => 'Coffee Roaster';

  @override
  String get categorieCoffeeShop => 'Coffee Shop';

  @override
  String get categorieComfortFoodRestaurant => 'Comfort Food';

  @override
  String get categorieCreperie => 'Creperie';

  @override
  String get categorieCupcakeShop => 'Cupcake Shop';

  @override
  String get categorieDeli => 'Deli';

  @override
  String get categorieDelicatessen => 'Delicatessen';

  @override
  String get categorieDessertShop => 'Dessert Shop';

  @override
  String get categorieDimSumRestaurant => 'Dim Sum';

  @override
  String get categorieDiner => 'Diner';

  @override
  String get categorieDistillery => 'Distillery';

  @override
  String get categorieDiveBar => 'Dive Bar';

  @override
  String get categorieDonerRestaurant => 'Doner';

  @override
  String get categorieDonutShop => 'Donut Shop';

  @override
  String get categorieDumplingRestaurant => 'Dumpling';

  @override
  String get categorieEmpanadaRestaurant => 'Empanada';

  @override
  String get categorieFalafelRestaurant => 'Falafel';

  @override
  String get categorieFarmToTableRestaurant => 'Farm to Table';

  @override
  String get categorieFastFoodRestaurant => 'Fast Food';

  @override
  String get categorieFineDiningRestaurant => 'Fine Dining';

  @override
  String get categorieFishAndChipsShop => 'Fish and Chips Shop';

  @override
  String get categorieFondueRestaurant => 'Fondue';

  @override
  String get categorieFoodCourt => 'Food Court';

  @override
  String get categorieFoodStand => 'Food Stand';

  @override
  String get categorieFoodTruck => 'Food Truck';

  @override
  String get categorieFrenchRestaurant => 'French';

  @override
  String get categorieFriedChickenJoint => 'Fried Chicken Joint';

  @override
  String get categorieFriterie => 'Friterie';

  @override
  String get categorieFrozenYogurtShop => 'Frozen Yogurt Shop';

  @override
  String get categorieGastropub => 'Gastropub';

  @override
  String get categorieGayBar => 'Gay Bar';

  @override
  String get categorieGelatoShop => 'Gelato Shop';

  @override
  String get categorieGlutenFreeRestaurant => 'Gluten-Free';

  @override
  String get categorieGreekRestaurant => 'Greek';

  @override
  String get categorieHalalRestaurant => 'Halal';

  @override
  String get categorieHealthFoodRestaurant => 'Health Food';

  @override
  String get categorieHookahBar => 'Hookah Bar';

  @override
  String get categorieHotDogJoint => 'Hot Dog Joint';

  @override
  String get categorieHotel => 'Hotel';

  @override
  String get categorieHotPotRestaurant => 'Hot Pot';

  @override
  String get categorieIceCreamParlor => 'Ice Cream Parlor';

  @override
  String get categorieIceCreamShop => 'Ice Cream Shop';

  @override
  String get categorieIndianRestaurant => 'Indian';

  @override
  String get categorieIrishPub => 'Irish Pub';

  @override
  String get categorieItalianRestaurant => 'Italian';

  @override
  String get categorieIzakaya => 'Izakaya';

  @override
  String get categorieJapaneseRestaurant => 'Japanese';

  @override
  String get categorieJazzAndBluesVenue => 'Jazz and Blues Venue';

  @override
  String get categorieJuiceBar => 'Juice Bar';

  @override
  String get categorieKaraokeBar => 'Karaoke Bar';

  @override
  String get categorieKebabRestaurant => 'Kebab';

  @override
  String get categorieKoreanRestaurant => 'Korean';

  @override
  String get categorieLebaneseRestaurant => 'Lebanese';

  @override
  String get categorieLounge => 'Lounge';

  @override
  String get categorieMediterraneanRestaurant => 'Mediterranean';

  @override
  String get categorieMexicanRestaurant => 'Mexican';

  @override
  String get categorieMiddleEasternRestaurant => 'Middle Eastern';

  @override
  String get categorieModernEuropeanRestaurant => 'Modern European';

  @override
  String get categorieMolecularGastronomyRestaurant => 'Molecular Gastronomy';

  @override
  String get categorieMoroccanRestaurant => 'Moroccan';

  @override
  String get categorieNightClub => 'Night Club';

  @override
  String get categorieNoodleRestaurant => 'Noodle';

  @override
  String get categorieOysterBar => 'Oyster Bar';

  @override
  String get categoriePancakeHouse => 'Pancake House';

  @override
  String get categoriePastryShop => 'Pastry Shop';

  @override
  String get categoriePianoBar => 'Piano Bar';

  @override
  String get categoriePieShop => 'Pie Shop';

  @override
  String get categoriePizzaPlace => 'Pizza Place';

  @override
  String get categoriePizzeria => 'Pizzeria';

  @override
  String get categoriePokeRestaurant => 'Poke';

  @override
  String get categoriePortugueseRestaurant => 'Portuguese';

  @override
  String get categoriePoutinePlace => 'Poutine Place';

  @override
  String get categoriePretzelShop => 'Pretzel Shop';

  @override
  String get categoriePub => 'Pub';

  @override
  String get categorieRamenRestaurant => 'Ramen';

  @override
  String get categorieRawBar => 'Raw Bar';

  @override
  String get categorieRestaurant => 'Restaurant';

  @override
  String get categorieRooftopBar => 'Rooftop Bar';

  @override
  String get categorieSaladRestaurant => 'Salad';

  @override
  String get categorieSandwichPlace => 'Sandwich Place';

  @override
  String get categorieSandwichSpot => 'Sandwich Spot';

  @override
  String get categorieSeafoodRestaurant => 'Seafood';

  @override
  String get categorieShavedIceShop => 'Shaved Ice Shop';

  @override
  String get categorieSmoothieShop => 'Smoothie Shop';

  @override
  String get categorieSnackPlace => 'Snack Place';

  @override
  String get categorieSobaRestaurant => 'Soba';

  @override
  String get categorieSoulFoodRestaurant => 'Soul Food';

  @override
  String get categorieSoupPlace => 'Soup Place';

  @override
  String get categorieSpanishRestaurant => 'Spanish';

  @override
  String get categorieSpeakeasy => 'Speakeasy';

  @override
  String get categorieSportsBar => 'Sports Bar';

  @override
  String get categorieSteakhouse => 'Steakhouse';

  @override
  String get categorieSupperClub => 'Supper Club';

  @override
  String get categorieSushiRestaurant => 'Sushi';

  @override
  String get categorieTacoRestaurant => 'Taco';

  @override
  String get categorieTapasRestaurant => 'Tapas';

  @override
  String get categorieTeaRoom => 'Tea Room';

  @override
  String get categorieTeppanyakiRestaurant => 'Teppanyaki';

  @override
  String get categorieTexMexRestaurant => 'Tex-Mex';

  @override
  String get categorieThaiRestaurant => 'Thai';

  @override
  String get categorieTikiBar => 'Tiki Bar';

  @override
  String get categorieTurkishRestaurant => 'Turkish';

  @override
  String get categorieUdonRestaurant => 'Udon';

  @override
  String get categorieVeganAndVegetarianRestaurant => 'Vegan and Vegetarian';

  @override
  String get categorieVietnameseRestaurant => 'Vietnamese';

  @override
  String get categorieWaffleShop => 'Waffle Shop';

  @override
  String get categorieWhiskyBar => 'Whisky Bar';

  @override
  String get categorieWineBar => 'Wine Bar';

  @override
  String get categorieWinery => 'Winery';

  @override
  String get categorieWingsJoint => 'Wings Joint';

  @override
  String get categorieYakitoriRestaurant => 'Yakitori';

  @override
  String get ceCodeNEstPasValide => 'This code isn’t right: digits only';

  @override
  String get ceCommentaire => 'this comment';

  @override
  String get ceCompte => 'this account';

  @override
  String get ceLieuSeraVisibleSur =>
      'This place will be visible on the map to your followers.';

  @override
  String cellesDeVosRepasJusqu(Object nombreMaxPhotosImport) {
    return 'Those of your meals, up to $nombreMaxPhotosImport at a time, in the phone’s picker.';
  }

  @override
  String get ceMoment => 'this moment';

  @override
  String get ceMomentEtaitDejaPublie =>
      'This moment was already posted: it could not stay a draft.';

  @override
  String get ceMomentEtaitDejaPublieVos =>
      'This moment was already posted: your latest changes were not applied.';

  @override
  String get ceMomentNEstPlus => 'This moment is no longer available.';

  @override
  String get ceNEstPasLe => 'It’s not the right restaurant';

  @override
  String get cePlatEstDejaNote => 'This dish is already rated.';

  @override
  String get ceProfilEstPrive => 'This profile is private';

  @override
  String get cePseudoEstDejaPris => 'This username is already taken.';

  @override
  String get cePseudoEstDejaPrisContacte =>
      'This username is already taken. Contact support to choose another one.';

  @override
  String get ceQuiRessort => 'Highlights';

  @override
  String get noter => 'Rate';

  @override
  String get ceRestaurant => 'this restaurant';

  @override
  String get certainsParticipantsNePourrontPas =>
      'Some participants won’t be able to make it that day.';

  @override
  String get cesDatesSontPassees => 'These dates have passed.';

  @override
  String get ceSoir => 'Tonight';

  @override
  String get ceSoirCeWeekEnd => 'Tonight, this weekend…';

  @override
  String get ceSoirVariante => ' tonight';

  @override
  String get ceSouvenir => 'this memory';

  @override
  String get cesPhotosNOntNi =>
      'These photos have no usable date or location. They stay on your phone, nothing was added.';

  @override
  String get cesPhotosNOntPas => 'These photos have no location.';

  @override
  String get cesPhotosSontDejaDans =>
      'These photos are already in your memories.';

  @override
  String get cEstCommeCaQue =>
      'This is how your friends will find you on Tabl.';

  @override
  String get cEstDeLaQu => 'That’s where you find people to follow.';

  @override
  String get cEstQuelRestaurant => 'Which restaurant is it?';

  @override
  String get cetteAdresseEMailN => 'This email address is not valid.';

  @override
  String get cetteDateNEstPas => 'This date hasn’t happened yet.';

  @override
  String get cetteExperienceNEstPlus =>
      'This experience is no longer available.';

  @override
  String get cettePageEstEnConstruction =>
      'This page is under construction.\nIt’s coming soon.';

  @override
  String get cettePropositionNEstPlus =>
      'This proposal is no longer available.';

  @override
  String get cetteTableNEstPlus => 'This Table is no longer available.';

  @override
  String get cetteVersionNEstPlus => 'This version is no longer supported.';

  @override
  String get ceuxQuiVousSuiventApparaitront =>
      'People who follow you will appear here, with a way to follow them back.';

  @override
  String get ceWeekEnd => 'This weekend';

  @override
  String get ceWeekEndVariante => ' this weekend';

  @override
  String get chaiseHaute => 'High chair';

  @override
  String get changer => 'Change';

  @override
  String changerLaDateDateLisible(Object dateLisible) {
    return 'Change the date, $dateLisible';
  }

  @override
  String get changerLaPhotoDeProfil => 'Change profile photo';

  @override
  String get changerLeMotDePasse => 'Change password';

  @override
  String get changerLesPhotos => 'Change photos';

  @override
  String get changerLeTri => 'Change the sorting';

  @override
  String get chaqueRestaurantOuVousEtes =>
      'Every restaurant you’ve been to becomes a star there.';

  @override
  String get chargement => 'Loading…';

  @override
  String get chargementDesCommentaires => 'Loading comments';

  @override
  String get chargementDuFil => 'Loading the Feed';

  @override
  String chercherLesRestaurantsDontLe(Object texte) {
    return 'Search for restaurants named “$texte”';
  }

  @override
  String get chercherPlutotUnEndroit => 'Search for a place instead';

  @override
  String get chercherUnePersonne => 'Search for someone';

  @override
  String get chercherUnProche => 'Search for someone close to you';

  @override
  String get chercherUnRestaurant => 'Search for a restaurant';

  @override
  String get cherchezLeRestaurantDeLa =>
      'Search for the restaurant in the post.';

  @override
  String get cherchezUnPseudoCiDessus =>
      'Search for a username above to find people you know.';

  @override
  String chezHote(Object hote) {
    return 'At @$hote’s';
  }

  @override
  String get chezMesParents => 'My parents’ place';

  @override
  String get chezMoi => 'My place';

  @override
  String chezNAt(Object n) {
    return 'at $n';
  }

  @override
  String chezPseudo(Object pseudo) {
    return 'At $pseudo’s';
  }

  @override
  String get chezQuelquUn => 'At someone’s';

  @override
  String get chezQuelquUnMinuscule => 'at someone’s';

  @override
  String get chezQuiOuOu => 'Whose place, or where?';

  @override
  String chezValeurAtS(Object valeur) {
    return 'at $valeur’s';
  }

  @override
  String get chezVous => 'At your place';

  @override
  String get chezVousMinuscule => 'at your place';

  @override
  String get chiens => 'Dogs';

  @override
  String get chiensAcceptes => 'Dogs allowed';

  @override
  String get choisi => 'Selected';

  @override
  String get choisir => 'Choose';

  @override
  String get choisirCeRestaurant => 'Choose this restaurant';

  @override
  String get choisirDAutresPhotos => 'Choose other photos';

  @override
  String get choisirDesPhotos => 'Choose photos';

  @override
  String get choisirSurLaCarte => 'Choose on the map';

  @override
  String get choisirUnEmoji => 'Choose an emoji';

  @override
  String get choisisDAbordDeQuoi =>
      'First choose what it is about, then tell us.';

  @override
  String get choisissezAuMoinsUnePersonne => 'Choose at least one person';

  @override
  String get choisissezLesPhotosDeVos =>
      'Choose the photos of your restaurants: Tabl sorts them into meals.';

  @override
  String get choisissezLesPhotosDUn =>
      'Choose the photos of a meal: Tabl finds the restaurant, the day and the time. All you have to do is check.';

  @override
  String get choisissezPlutotDansVosPhotos =>
      'Choose from your photos instead.';

  @override
  String get choisissezUnAutreMotDePasse =>
      'Choose a password different from your old one.';

  @override
  String get choisissezUnProche => 'Choose someone';

  @override
  String get choisissezVosDates => 'Choose your dates';

  @override
  String get choisisTonPseudo => 'Choose your username';

  @override
  String get choisisUnPseudo => 'Choose a username.';

  @override
  String get cinqPlatsAuMaximum => 'Five dishes at most.';

  @override
  String get clair => 'Light';

  @override
  String get classement => 'Ranking';

  @override
  String get cochezAuMoinsUneCase => 'Check at least one box';

  @override
  String get cocktails => 'Cocktails';

  @override
  String codeEnvoyeSiCompte(Object email) {
    return 'If an account exists for $email, a code has just been sent there.';
  }

  @override
  String get codeFauxOuExpire =>
      'This code is wrong or has expired. Ask for a new one.';

  @override
  String get codeRecuParEMail => 'Code from the email';

  @override
  String get codeRenvoye => 'Code sent again';

  @override
  String get commencer => 'Get started';

  @override
  String get commencezParVosTroisRestaurants =>
      'Start with your three favorite restaurants.';

  @override
  String get commencezParVous => 'Start with yourself';

  @override
  String get commentaires => 'Comments';

  @override
  String get commentCEtait => 'How was it?';

  @override
  String get commentCEtaitVariante => 'How was it?';

  @override
  String get commenter => 'Comment';

  @override
  String get commentRetrouverVosSouvenirs =>
      'How do you want to find your memories?';

  @override
  String get commeVotreTelephone => 'Like your phone';

  @override
  String communesNombreDatesConviennentA(Object communesNombre) {
    return '$communesNombre dates work for everyone.';
  }

  @override
  String get compris => 'Got it';

  @override
  String get compteBloque => 'Account blocked';

  @override
  String get compteBloquePoint => 'Account blocked.';

  @override
  String get compteDebloque => 'Account unblocked.';

  @override
  String get comptesBloques => 'Blocked accounts';

  @override
  String get conditionsDUtilisation => 'Terms of Use';

  @override
  String get confirmee => 'Confirmed';

  @override
  String get confirmer => 'Confirm';

  @override
  String get confirmerLeMotDePasse => 'Confirm password';

  @override
  String get confirmerQuandMeme => 'Confirm anyway?';

  @override
  String get confirmerQuandMemeSeul => 'Confirm anyway';

  @override
  String get confirmeTonMotDePasse => 'Confirm your password.';

  @override
  String get confirmezDAbordVotreAdresse =>
      'First confirm your email address: the link is in your inbox.';

  @override
  String get connecteToiPourRetrouverLes =>
      'Log in to find your friends’ tables.';

  @override
  String get connexionAvecAppleImpossibleReessayez =>
      'Couldn’t log in with Apple. Try again.';

  @override
  String get connexionAvecGoogleImpossibleReessayez =>
      'Couldn’t log in with Google. Try again.';

  @override
  String get connexionImpossiblePourLeMoment =>
      'Couldn’t log in right now. Try again.';

  @override
  String get connexionImpossibleReessayez => 'Couldn’t log in. Try again.';

  @override
  String get constellation => 'Constellation';

  @override
  String get contenuChoquantOuInapproprie =>
      'Shocking or inappropriate content';

  @override
  String get continuer => 'Continue';

  @override
  String get continuerAvecApple => 'Continue with Apple';

  @override
  String get continuerAvecGoogle => 'Continue with Google';

  @override
  String get continuerLaRevue => 'Continue reviewing';

  @override
  String get coupsDeCoeur => 'Favorites';

  @override
  String get creationDuCompteImpossibleReessayez =>
      'Couldn’t create the account. Try again.';

  @override
  String get creer => 'Create';

  @override
  String get creerCeLieu => 'Create this place';

  @override
  String get creerMonCompte => 'Create my account';

  @override
  String get creerUnCompte => 'Create an account';

  @override
  String get creerUnCompteAvecUn => 'Sign up with email';

  @override
  String get creerUneTable => 'Create a Table';

  @override
  String get creerUnLieuPersonnel => 'Create a personal place';

  @override
  String get creezVotrePremiereTablePour =>
      'Create your first Table to keep track of your restaurants with the people close to you.';

  @override
  String get cuisine => 'Cuisine';

  @override
  String get cuisineAfghan => 'Afghan';

  @override
  String get cuisineAlgerian => 'Algerian';

  @override
  String get cuisineArgentinian => 'Argentinian';

  @override
  String get cuisineArmenian => 'Armenian';

  @override
  String get cuisineAustralian => 'Australian';

  @override
  String get cuisineAustrian => 'Austrian';

  @override
  String get cuisineBangladeshi => 'Bangladeshi';

  @override
  String get cuisineBasque => 'Basque';

  @override
  String get cuisineBolivian => 'Bolivian';

  @override
  String get cuisineBrazilian => 'Brazilian';

  @override
  String get cuisineBritish => 'British';

  @override
  String get cuisineBurmese => 'Burmese';

  @override
  String get cuisineCambodian => 'Cambodian';

  @override
  String get cuisineCantonese => 'Cantonese';

  @override
  String get cuisineCaribbean => 'Caribbean';

  @override
  String get cuisineChilean => 'Chilean';

  @override
  String get cuisineColombian => 'Colombian';

  @override
  String get cuisineCuban => 'Cuban';

  @override
  String get cuisineCzech => 'Czech';

  @override
  String get cuisineDanish => 'Danish';

  @override
  String get cuisineDominican => 'Dominican';

  @override
  String get cuisineDutch => 'Dutch';

  @override
  String get cuisineEcuadorian => 'Ecuadorian';

  @override
  String get cuisineEgyptian => 'Egyptian';

  @override
  String get cuisineEnglish => 'English';

  @override
  String get cuisineEritrean => 'Eritrean';

  @override
  String get cuisineEthiopian => 'Ethiopian';

  @override
  String get cuisineFilipino => 'Filipino';

  @override
  String get cuisineFinnish => 'Finnish';

  @override
  String get cuisineFusion => 'Fusion';

  @override
  String get cuisineGeorgian => 'Georgian';

  @override
  String get cuisineGerman => 'German';

  @override
  String get cuisineHaitian => 'Haitian';

  @override
  String get cuisineHawaiian => 'Hawaiian';

  @override
  String get cuisineHungarian => 'Hungarian';

  @override
  String get cuisineIndonesian => 'Indonesian';

  @override
  String get cuisineIranian => 'Iranian';

  @override
  String get cuisineIrish => 'Irish';

  @override
  String get cuisineIsraeli => 'Israeli';

  @override
  String get cuisineJamaican => 'Jamaican';

  @override
  String get cuisineJewish => 'Jewish';

  @override
  String get cuisineKosher => 'Kosher';

  @override
  String get cuisineLao => 'Lao';

  @override
  String get cuisineLatinAmerican => 'Latin American';

  @override
  String get cuisineMalaysian => 'Malaysian';

  @override
  String get cuisineMauritian => 'Mauritian';

  @override
  String get cuisineMongolian => 'Mongolian';

  @override
  String get cuisineNepalese => 'Nepalese';

  @override
  String get cuisineNewAmerican => 'New American';

  @override
  String get cuisineNigerian => 'Nigerian';

  @override
  String get cuisineNote => 'Food';

  @override
  String get cuisinePakistani => 'Pakistani';

  @override
  String get cuisinePersian => 'Persian';

  @override
  String get cuisinePeruvian => 'Peruvian';

  @override
  String get cuisinePolish => 'Polish';

  @override
  String get cuisinePreferee => 'Favorite cuisine';

  @override
  String get cuisinePuertoRican => 'Puerto Rican';

  @override
  String get cuisineRomanian => 'Romanian';

  @override
  String get cuisineRussian => 'Russian';

  @override
  String get cuisineSalvadoran => 'Salvadoran';

  @override
  String get cuisineScandinavian => 'Scandinavian';

  @override
  String get cuisineSenegalese => 'Senegalese';

  @override
  String get cuisineSerbian => 'Serbian';

  @override
  String get cuisineShanghainese => 'Shanghainese';

  @override
  String get cuisineSicilian => 'Sicilian';

  @override
  String get cuisineSingaporean => 'Singaporean';

  @override
  String get cuisineSomali => 'Somali';

  @override
  String get cuisineSouthAfrican => 'South African';

  @override
  String get cuisineSriLankan => 'Sri Lankan';

  @override
  String get cuisineSwiss => 'Swiss';

  @override
  String get cuisineSyrian => 'Syrian';

  @override
  String get cuisineSzechuan => 'Szechuan';

  @override
  String get cuisineTaiwanese => 'Taiwanese';

  @override
  String get cuisineTibetan => 'Tibetan';

  @override
  String get cuisineTunisian => 'Tunisian';

  @override
  String get cuisineUkrainian => 'Ukrainian';

  @override
  String get cuisineUzbek => 'Uzbek';

  @override
  String get cuisineVenezuelan => 'Venezuelan';

  @override
  String get cuisineYemeni => 'Yemeni';

  @override
  String get dansCeBrouillonPrivee => 'In this draft · private';

  @override
  String get dansExplorerLaConstellationFait =>
      'In Explore, the Constellation turns every restaurant you’ve been to into a star.';

  @override
  String get dansLeSelecteurCherchezNourriture =>
      'In the picker, search for “Food”: the iPhone finds your dishes there.';

  @override
  String get dansLOrdreAlphabetique => 'In alphabetical order';

  @override
  String get dansTouteLApp => 'Across the whole app';

  @override
  String get dansVosEnvies => 'In your saved places';

  @override
  String get dansVotreEntourage => 'In your circle';

  @override
  String get dApresLeurDateLeur =>
      'Based only on their date, time and location. The content of the images is not analyzed.';

  @override
  String dApresVosPhotosValeur(Object valeur) {
    return 'From your photos · $valeur';
  }

  @override
  String dateConfirmeeValeur(Object valeur) {
    return 'Date confirmed: $valeur.';
  }

  @override
  String dateCourteJourSemaine(Object jourSemaine, Object jour, Object mois) {
    return '$jourSemaine, $mois $jour';
  }

  @override
  String get dateInconnue => 'Unknown date';

  @override
  String dateJourMois(Object jour, Object mois) {
    return '$mois $jour';
  }

  @override
  String dateJourMoisAnnee(Object jour, Object mois, Object annee) {
    return '$mois $jour, $annee';
  }

  @override
  String dateJourSemaine(Object jourSemaine, Object jour) {
    return '$jourSemaine $jour';
  }

  @override
  String dateMoisAnnee(Object mois, Object annee) {
    return '$mois $annee';
  }

  @override
  String deAuteurPseudo(Object auteurPseudo) {
    return 'by $auteurPseudo';
  }

  @override
  String get debloquer => 'Unblock';

  @override
  String debloquerPseudo(Object pseudo) {
    return 'Unblock $pseudo?';
  }

  @override
  String get declinee => 'Declined';

  @override
  String get decontracte => 'Casual';

  @override
  String get decouvertPar => 'Discovered by ';

  @override
  String decouvertParQuiEnQuand(Object qui, Object quand) {
    return 'Discovered by $qui in $quand';
  }

  @override
  String get decouvertSurTabl => 'Discovered on Tabl';

  @override
  String decouvertSurTablEnAnnee(Object annee) {
    return 'Discovered on Tabl in $annee';
  }

  @override
  String get decrivezVotreExperience => 'Describe your experience…';

  @override
  String get decu => 'Disappointed';

  @override
  String get dejaConfirmeVerifierMaintenant => 'Already confirmed? Check now';

  @override
  String get dejaDansVosEnregistrements => 'Already in your saved places.';

  @override
  String dejaImporteesPhotosDejaImportees(Object dejaImportees) {
    return '$dejaImportees photos already imported were skipped.';
  }

  @override
  String get dejaMembre => 'ALREADY A MEMBER?';

  @override
  String get dejaUnCompte => 'Already have an account?';

  @override
  String get dejeuner => 'lunch';

  @override
  String get dejeunerMajuscule => 'Lunch';

  @override
  String get deLaPhoto => 'from the photo';

  @override
  String get demain => 'Tomorrow';

  @override
  String get demainVariante => ' tomorrow';

  @override
  String get demande => 'Request';

  @override
  String get demandeDeSuivi => 'Follow request';

  @override
  String get demandeEnvoyee => 'Request sent';

  @override
  String demandeEnvoyeeAPseudo(Object pseudo) {
    return 'Request sent to $pseudo.';
  }

  @override
  String demanderAuxN(Object n) {
    return 'Ask all $n';
  }

  @override
  String get demandeRefusee => 'Request declined.';

  @override
  String get demanderLeurAvis => 'Ask their opinion';

  @override
  String get demanderSonAvis => 'Ask their opinion';

  @override
  String get demanderUnAvis => 'Ask for an opinion';

  @override
  String get demandes => 'Requests';

  @override
  String demandesDemandesNombre(Object demandesNombre) {
    return 'Requests · $demandesNombre';
  }

  @override
  String get demandesDeSuivi => 'Follow requests';

  @override
  String demandeurVousDemande(Object demandeur) {
    return '$demandeur is asking you';
  }

  @override
  String get deplacerLEpingle => 'Move the pin';

  @override
  String depuisLibelle(Object libelle) {
    return 'From $libelle';
  }

  @override
  String get depuisUnePublication => 'From a post';

  @override
  String depuisValeur(Object valeur) {
    return 'since $valeur';
  }

  @override
  String get depuisVotreProfilAjoutezVos =>
      'From your profile, add your past meals from your photos. They stay on your profile.';

  @override
  String get deQuoiSAgitIl => 'What is it about?';

  @override
  String get dernieresVisites => 'Latest visits';

  @override
  String derniereVisiteLeValeur(Object valeur) {
    return 'Last visit on $valeur';
  }

  @override
  String derniereVisiteValeur(Object valeur) {
    return 'Last visit $valeur';
  }

  @override
  String get desactive => 'off';

  @override
  String desNombreRestaurantsOuVos(Object nombre, Object avisMinBadge) {
    return 'of the $nombre restaurants where the people you follow left at least $avisMinBadge reviews';
  }

  @override
  String get desPersonnes => 'Some people';

  @override
  String get desProches => 'People close to you';

  @override
  String get deVous => 'from you';

  @override
  String get diner => 'dinner';

  @override
  String get dinerMajuscule => 'Dinner';

  @override
  String get diners => 'dinners';

  @override
  String get discuter => 'Discuss';

  @override
  String get discutezDesDetailsPratiquesIci =>
      'Discuss the practical details here.';

  @override
  String get donnezLuiUnNom => 'Give it a name.';

  @override
  String get duPlusProcheAuPlus => 'From nearest to farthest from you';

  @override
  String get ecrisNousTouteLEquipe =>
      'Write to us: the whole team reads every message.';

  @override
  String get ecrivezLeNomDUn => 'Write the name of a dish.';

  @override
  String get effacer => 'Clear';

  @override
  String effacerLaNoteLibelle(Object libelle) {
    return 'Clear the rating: $libelle';
  }

  @override
  String get effacerLaRecherche => 'Clear the search';

  @override
  String get elleDisparaitDeCeMoment =>
      'It disappears from this moment. “Undo” puts it back right after.';

  @override
  String get ellesNYReviennentPas =>
      'They won’t come back, even if you go there again.';

  @override
  String get eMail => 'Email';

  @override
  String get emailExemple => 'you@example.com';

  @override
  String get eMailOuMotDe => 'Incorrect email or password.';

  @override
  String get emojiOptionnel => 'Emoji (optional)';

  @override
  String get enAmoureux => 'As a couple';

  @override
  String get enAttente => 'Pending';

  @override
  String enAttenteDeConfirmationDe(Object proposePar) {
    return 'Waiting for confirmation from $proposePar.';
  }

  @override
  String enAttenteDeDatesDe(Object proposePar) {
    return 'Waiting for dates from $proposePar.';
  }

  @override
  String get enAttenteDePremieresReponses => 'Waiting for the first answers.';

  @override
  String get enAttenteDeVotrePremier => 'Waiting for your first member.';

  @override
  String get enBaisse => 'Declining';

  @override
  String get enContinuantVousAcceptezNos =>
      'By continuing, you agree to our Terms of Use and our Privacy Policy.';

  @override
  String get enCreantUnCompteVous =>
      'By creating an account, you agree to our Terms of Use and our Privacy Policy.';

  @override
  String get enFaireUnRepasA => 'Make it a separate meal';

  @override
  String get enfants => 'Kids';

  @override
  String get enfantsBienvenus => 'Kids welcome';

  @override
  String get enFauteuilOuPoussette => 'In a wheelchair or with a stroller';

  @override
  String get enForme => 'On the rise';

  @override
  String get enGroupe => 'In a group';

  @override
  String get enPhoto => 'As a photo';

  @override
  String get enregistre => 'Saved';

  @override
  String get enregistree => 'Saved';

  @override
  String get enregistrement => 'Saved';

  @override
  String get enregistrer => 'Save';

  @override
  String enReponseADestinataire(Object destinataire) {
    return 'Replying to $destinataire';
  }

  @override
  String get ensuite => 'Next';

  @override
  String get ensuiteLExplorer => 'Next, Explore';

  @override
  String get entreeSansMarche => 'Step-free entrance';

  @override
  String entreGuillemets(Object texte) {
    return '“$texte”';
  }

  @override
  String get entreTonAdresseEMail => 'Enter your email address.';

  @override
  String get entreTonMotDePasse => 'Enter your password.';

  @override
  String get entreUnMotDePasse => 'Enter a password.';

  @override
  String get entrezLaVille => 'Enter the city.';

  @override
  String get entrezLeCodeRecu => 'Enter the code from the email';

  @override
  String get entrezLeNomDuRestaurant => 'Enter the restaurant’s name.';

  @override
  String get envoiDeLaPhoto => 'Uploading photo…';

  @override
  String get enVoiture => 'By car';

  @override
  String get enVoyage => 'Traveling';

  @override
  String get envoyer => 'Send';

  @override
  String envoyerAPseudo(Object pseudo) {
    return 'Send to $pseudo';
  }

  @override
  String envoyerAuxChoisisNombre(Object choisisNombre) {
    return 'Send to the $choisisNombre';
  }

  @override
  String get envoyerDesQuePossible => 'Send as soon as possible';

  @override
  String get envoyerMaReponse => 'Send my answer';

  @override
  String get envoyerMesDisponibilites => 'Send my availability';

  @override
  String get epinglee => 'Pinned';

  @override
  String get epingler => 'Pin';

  @override
  String get et => ' and ';

  @override
  String etatTexteNombreGoGo(Object etatTexte, Object nombreGo) {
    return '$etatTexte · $nombreGo GO';
  }

  @override
  String etAutresAutresPrecisez(Object autres) {
    return 'And $autres more · be more specific';
  }

  @override
  String etAutresAutresTapezUn(Object autres) {
    return 'And $autres more · type a first name';
  }

  @override
  String get etMaintenantDesPersonnes => 'And now, people';

  @override
  String etValeur(Object valeur) {
    return ' and $valeur';
  }

  @override
  String get exceptionnel => 'Exceptional';

  @override
  String get experience => 'experience';

  @override
  String get experiences => 'experiences';

  @override
  String get expiree => 'Expired';

  @override
  String get explorer => 'Explore';

  @override
  String get facultatif => 'Optional';

  @override
  String get facultatifMinuscule => 'optional';

  @override
  String facultatifNombreMaxCapturesAu(Object nombreMaxCaptures) {
    return 'Optional, $nombreMaxCaptures at most. For a bug, a screenshot is often better than a long text.';
  }

  @override
  String get facultatifSansEpingleIlN =>
      'Optional: without a pin, it doesn’t appear on any map.';

  @override
  String get familleAfricaine => 'African';

  @override
  String get familleAmericaineEtBurger => 'American and burgers';

  @override
  String get familleAsiatique => 'Asian';

  @override
  String get familleBar => 'Bar';

  @override
  String get familleBelgeEtFrancaise => 'Belgian and French';

  @override
  String get familleBrasserieEtBistrot => 'Brasserie and bistro';

  @override
  String get familleCafeEtSucre => 'Café and sweets';

  @override
  String get familleItalienneEtPizza => 'Italian and pizza';

  @override
  String get familleMediterraneenne => 'Mediterranean';

  @override
  String get familleMexicaineEtLatino => 'Mexican and Latin';

  @override
  String get familleOrientale => 'Middle Eastern';

  @override
  String get familleVegetarienne => 'Vegetarian';

  @override
  String get fauxCompteOuUsurpation => 'Fake account or impersonation';

  @override
  String get feed => 'Feed';

  @override
  String get fermer => 'Close';

  @override
  String get fermerLaPhoto => 'Close the photo';

  @override
  String get fermerLaRecherche => 'Close search';

  @override
  String get fil => 'Feed';

  @override
  String get filtres => 'Filters';

  @override
  String filtresActifsActifs(Object actifs) {
    return 'Filters, $actifs active';
  }

  @override
  String flashValeur(Object valeur) {
    return 'Flash $valeur';
  }

  @override
  String flashValeurVariante(Object valeur) {
    return 'Flash: $valeur';
  }

  @override
  String foisChezRestaurantNom(Object restaurantNom) {
    return 'time at\n$restaurantNom';
  }

  @override
  String foisFois(Object fois) {
    return '$fois times';
  }

  @override
  String get fondNuit => 'Night background';

  @override
  String get fondPapier => 'Paper background';

  @override
  String get garde => 'Saved ✓';

  @override
  String get garder => 'Save';

  @override
  String get garderEnBrouillon => 'Keep as draft';

  @override
  String get garderLAdresse => 'Save the place';

  @override
  String get garderPourPlusTard => 'Save for later';

  @override
  String get gererLaTable => 'Manage the Table';

  @override
  String get glissezLaVosVillesVos =>
      'Swipe it: your cities, your countries and your cuisine came with your meals.';

  @override
  String get glissezLeDoigtSurLes =>
      'Slide your finger over the faces, release on the right one.';

  @override
  String get glissezPourDeplacerPourSupprimer => 'Drag to move · × to delete';

  @override
  String get go => 'GO';

  @override
  String get gouter => 'afternoon snack';

  @override
  String get grandAngle => 'Wide angle';

  @override
  String get groupes => 'Groups';

  @override
  String get halal => 'Halal';

  @override
  String get halalEtCasherVotreAvis =>
      'Halal and kosher: your opinion, not a certification.';

  @override
  String get harcelementOuProposHaineux => 'Harassment or hate speech';

  @override
  String get heureAConfirmer => 'Time to be confirmed';

  @override
  String heureFixeeValeur(Object valeur) {
    return 'Time set: $valeur.';
  }

  @override
  String get hier => 'Yesterday';

  @override
  String get hierMinuscule => 'yesterday';

  @override
  String hourHValeur(Object hour, Object valeur) {
    return '$hour:$valeur';
  }

  @override
  String get iciCEstChez => 'THIS PLACE BELONGS TO';

  @override
  String get iciDefilerontLesRepasDes =>
      'Meals from the people you follow will scroll by here.';

  @override
  String get iciVosAdressesCellesDe =>
      'Here, your places. Those of the people you follow will come in “Friends”.';

  @override
  String get identifieVoitLeMoment => 'Tagged · sees the moment';

  @override
  String get ignorer => 'Skip';

  @override
  String get ilDisparaitraDeVotreProfil =>
      'It will disappear from your profile, along with its photos, reactions and comments. This cannot be undone.';

  @override
  String get ilNEstPasEncore =>
      'It isn’t posted yet: a few taps and it’s done.';

  @override
  String get ilSAllumeAvecUne =>
      'It lights up with a photo, the place and a feeling.';

  @override
  String get ilSeRemplitAvecVos =>
      'It fills up with your meals, even those from before Tabl.';

  @override
  String get ilsYRetournent => 'They go back';

  @override
  String ilYAAnsAns(Object ans) {
    return '$ans years ago';
  }

  @override
  String ilYAJoursJours(Object jours) {
    return '$jours days ago';
  }

  @override
  String get ilYAUnAn => 'a year ago';

  @override
  String ilYAValeurMois(Object valeur) {
    return '$valeur months ago';
  }

  @override
  String ilYAValeurSemaines(Object valeur) {
    return '$valeur weeks ago';
  }

  @override
  String get immortaliseUneTableUnPlat =>
      'Capture a table, a dish, a shared moment.';

  @override
  String get importerDAutresPhotos => 'Import other photos';

  @override
  String get importerDesPhotos => 'Import photos';

  @override
  String get impossibleDAfficherCeci => 'Couldn’t display this.';

  @override
  String get impossibleDeChargerVosTables => 'Couldn’t load your Tables.';

  @override
  String get impossibleDEnvoyerLE =>
      'Couldn’t send the confirmation email right now. Try again later, or continue with Google.';

  @override
  String get impossibleDOuvrirLApplication => 'Couldn’t open the maps app.';

  @override
  String get impossibleDOuvrirLeLien => 'Couldn’t open the link.';

  @override
  String inDaysJ(Object inDays) {
    return '$inDays d';
  }

  @override
  String inexploitablesPhotosSansDateNi(Object inexploitables) {
    return '$inexploitables photos with no usable date or place were left out.';
  }

  @override
  String get initialeDimanche => 'S';

  @override
  String get initialeJeudi => 'T';

  @override
  String get initialeLundi => 'M';

  @override
  String get initialeMardi => 'T';

  @override
  String get initialeMercredi => 'W';

  @override
  String get initialeSamedi => 'S';

  @override
  String get initialeVendredi => 'F';

  @override
  String get instant => 'Instant';

  @override
  String get invitationEnAttente => 'Pending invitation';

  @override
  String get invitations => 'Invitations';

  @override
  String get inviter => 'Invite';

  @override
  String get itineraire => 'Directions';

  @override
  String get ivoireEtRouge => 'Ivory and red';

  @override
  String get jAdore => 'Love it';

  @override
  String jAiAuMoinsAge(int age) {
    return 'I\'m $age or older';
  }

  @override
  String get jAime => 'Like';

  @override
  String get jamaisEssaye => 'Never tried';

  @override
  String get jamaisParVous => 'Never by you.';

  @override
  String get jeConfirme => 'I confirm';

  @override
  String get jeNeComprendsPasComment => 'I don’t understand how to do it';

  @override
  String get jeNeConseillePas => 'I don’t recommend it';

  @override
  String get jeNeTrouvePasMon => 'I can’t find my restaurant';

  @override
  String get jePasse => 'I’ll pass';

  @override
  String get jourCourtDimanche => 'Sun';

  @override
  String get jourCourtJeudi => 'Thu';

  @override
  String get jourCourtLundi => 'Mon';

  @override
  String get jourCourtMardi => 'Tue';

  @override
  String get jourCourtMercredi => 'Wed';

  @override
  String get jourCourtSamedi => 'Sat';

  @override
  String get jourCourtVendredi => 'Fri';

  @override
  String get jourDimanche => 'Sunday';

  @override
  String get jourJeudi => 'Thursday';

  @override
  String get jourLundi => 'Monday';

  @override
  String get jourMardi => 'Tuesday';

  @override
  String get jourMercredi => 'Wednesday';

  @override
  String jourPasse(Object jour) {
    return '$jour, past date';
  }

  @override
  String get jourSamedi => 'Saturday';

  @override
  String get jourVendredi => 'Friday';

  @override
  String get laCameraNEstPas => 'The camera is not available';

  @override
  String get laCarteDesAdressesDe =>
      'The map of the places of the people you follow.';

  @override
  String get lAccesALaCamera => 'Camera access is denied';

  @override
  String get laCuisine => 'The food';

  @override
  String get laDateConfirmeeSeraRetiree =>
      'The confirmed date will be removed and a new date poll will start.';

  @override
  String get lancezLaConversation => 'Start the conversation.';

  @override
  String get langue => 'Language';

  @override
  String get laOuLePlusDe => 'Where the most people close to you go back';

  @override
  String get laOuLePlusDeProches =>
      'Where the most people close to you have been';

  @override
  String get laOuLOnRevient => 'Where we keep coming back';

  @override
  String get laOuOnRevient => 'Where we keep coming back';

  @override
  String get laOuVotreCercleA => 'Where your circle has places';

  @override
  String get laPhotoNAPas => 'The photo could not be kept. Try again.';

  @override
  String get laPhotoNAPasPu => 'The photo could not be deleted.';

  @override
  String get laPhotoNEstPlus => 'The photo can no longer be recovered.';

  @override
  String get laPublicationNAPas =>
      'Posting failed. Nothing was shared; your moment is kept.';

  @override
  String get laRecette => 'The recipe';

  @override
  String get laSortieAEteAnnulee => 'The outing has been canceled.';

  @override
  String get laTableDisparaitPourTous =>
      'The Table disappears for all its members. The memories shared in it are not deleted.';

  @override
  String get lectureDeLaPublication => 'Reading the post…';

  @override
  String get lectureDeVosPhotos => 'Reading your photos';

  @override
  String get leFeedSeRemplitAvec =>
      'The Feed fills up with the people you follow.';

  @override
  String get leFilLaCartePour =>
      'The Feed, the map, + to post, your Tables and your profile.';

  @override
  String leLieuNeDiraPlus(Object lieu) {
    return 'The place will no longer say “$lieu” but “At someone’s”, on this moment and on those posted at the same place. No address is ever saved.';
  }

  @override
  String leMieuxNoteParmi(Object parmi) {
    return 'The highest rated $parmi.';
  }

  @override
  String get lEmojiDeLAuteur =>
      'The author’s emoji, and the number of their visits. Tap it to see their ratings.';

  @override
  String get lePlatDAbord => 'The dish first';

  @override
  String get lePrixDUnPlat => 'The price of a dish';

  @override
  String get leReseauEstLent => 'The network is slow…';

  @override
  String get leRessenti => 'The feeling';

  @override
  String get leRestaurant => 'The restaurant';

  @override
  String get leRestaurantRejointEnregistrementDans =>
      'The restaurant joins “Saved”, in Explore.';

  @override
  String get lesAdressesConnuesParLes =>
      'Places known by the members will appear here.';

  @override
  String get lesAdressesDesAbonnementsDe =>
      'Places of the people followed by the people you follow';

  @override
  String get lesAdressesDesPersonnesQue =>
      'The places of the people you follow will appear here, right where they are.';

  @override
  String get lesAdressesNOntPas => 'The places couldn’t be loaded';

  @override
  String get lesAdressesPresDeVous => 'Places near you';

  @override
  String get lesDernieresEnregistreesDAbord => 'Most recently saved first';

  @override
  String get lesDernieresVisitesDeVos =>
      'The latest visits of people close to you';

  @override
  String get lesDeuxMotsDePasse => 'The two passwords don’t match.';

  @override
  String get lesIngredientsLesEtapes => 'The ingredients, the steps…';

  @override
  String get lesInscriptionsSontFermeesPour => 'Sign-ups are closed for now.';

  @override
  String get lesJAimeLesCommentaires =>
      'Likes, comments and follow requests will show up here.';

  @override
  String get lesMieuxNoteesDAbord => 'Highest rated first';

  @override
  String get lesMieuxNoteesParVos =>
      'Highest rated by people close to you first';

  @override
  String get lesMomentsDesPersonnesQue =>
      'Moments from the people you follow will show up here.';

  @override
  String get lesParticipantsEnSerontInformes =>
      'Participants will be notified.';

  @override
  String get lesPersonnesQuiComptentVraiment => 'the people who really matter.';

  @override
  String get lesPhotosDejaImporteesSeront =>
      'Photos already imported will be skipped.';

  @override
  String get lesPhotosNOntPas => 'The photos could not be imported.';

  @override
  String get lesPhotosNOntPasPu => 'The photos could not be moved.';

  @override
  String get lesPlusConnus => 'Best known';

  @override
  String get lesPlusUtiles => 'Most useful';

  @override
  String get lesRestaurantsPartagesDansCette =>
      'Restaurants shared in this Table will appear here.';

  @override
  String get lesRestaurantsRestentSurVotre =>
      'The restaurants stay on your profile.';

  @override
  String get lesVotres => 'Yours';

  @override
  String get lettresChiffresTiretPointEt =>
      'Letters, numbers, hyphen, dot and underscore only.';

  @override
  String get leurReponseResteraPriveeRien =>
      'Their answer will stay private. Nothing will be posted.';

  @override
  String get leursAdresses => 'Their places';

  @override
  String get leWeb => 'the web';

  @override
  String libelleSelectionne(Object libelle) {
    return '$libelle, selected';
  }

  @override
  String get lieu => 'Place';

  @override
  String get lieuPersonnelJamaisPublic => 'Personal place · never public';

  @override
  String get liste => 'List';

  @override
  String listeDeAuteurPseudo(Object auteurPseudo) {
    return 'List by $auteurPseudo';
  }

  @override
  String get listeIndisponible => 'List unavailable';

  @override
  String get listePrivee => 'Private';

  @override
  String get listePublique => 'Public';

  @override
  String get listes => 'Lists';

  @override
  String get listesDeVosAbonnements => 'Lists from people you follow';

  @override
  String get listesEpinglees => 'Pinned lists';

  @override
  String get listesSupprimees => 'Deleted lists';

  @override
  String get listeVilleCuisine => 'List, city, cuisine…';

  @override
  String longueurMaxPlatCaracteresMaximum(Object longueurMaxPlat) {
    return '$longueurMaxPlat characters maximum.';
  }

  @override
  String longueurMinMotDePasse(Object longueurMinMotDePasse) {
    return '$longueurMinMotDePasse characters minimum';
  }

  @override
  String luesPhotosLuesSurTotal(Object lues, Object total) {
    return '$lues of $total photos read';
  }

  @override
  String get maCarte => 'My map';

  @override
  String get maCouverture => 'My cover';

  @override
  String get maintenirPourEnregistrerUneVideo => 'Hold to record a video';

  @override
  String get maintenirPourUneVideo => 'Hold for a video';

  @override
  String get manquantFermeMalPlace => 'Missing, closed, misplaced…';

  @override
  String get marbellaLesGarsFamille => 'Marbella, The guys, Family…';

  @override
  String get maReponse => 'my answer';

  @override
  String get masquerLeMotDePasse => 'Hide password';

  @override
  String get masquerLesNotes => 'Hide ratings';

  @override
  String get masquerLesReponses => 'Hide replies';

  @override
  String get maximum7DatesCandidates => 'Maximum 7 candidate dates.';

  @override
  String get meilleursCompromis => 'Best compromises';

  @override
  String get membre => 'Member';

  @override
  String get membres => 'Members';

  @override
  String get menuEnfant => 'Kids’ menu';

  @override
  String menuReseauEtendu(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people from your extended network have been there',
      one: 'One person from your extended network has been there',
    );
    return 'None of the people you follow has been there yet. $_temp0.';
  }

  @override
  String get merci => 'Thank you!';

  @override
  String get merciCEstConfirme => 'Thanks, it’s confirmed';

  @override
  String get merciCEstNote => 'Thanks, noted';

  @override
  String get merciLEquipeVaRegarder => 'Thank you, the team will take a look.';

  @override
  String get meRecentrer => 'Recenter';

  @override
  String get mesAbonnes => 'My followers';

  @override
  String get mesAdressesALiege => 'My places in Liège';

  @override
  String get mesEnvies => 'My saved places';

  @override
  String get mesLieux => 'MY PLACES';

  @override
  String get mesListes => 'My lists';

  @override
  String mesNotesNombreVisites(Object mesNotesNombre) {
    return '$mesNotesNombre visits';
  }

  @override
  String get message => 'Message…';

  @override
  String get mettezTablAJour => 'Update Tabl';

  @override
  String get mettreAJour => 'Update';

  @override
  String get mieuxNote => 'TOP RATED';

  @override
  String get mieuxNoteMajuscule => 'Top rated';

  @override
  String get mieuxNotes => 'Top rated';

  @override
  String mMin(Object m) {
    return '$m min';
  }

  @override
  String get modificationsEnregistrees => 'Changes saved.';

  @override
  String modifieMaisImpossibleDeLe(Object valeur) {
    return 'Edited, but it could not be shared with $valeur.';
  }

  @override
  String get modifier => 'Edit';

  @override
  String get modifierLAdresse => 'Use another email';

  @override
  String get modifierLeProfil => 'Edit profile';

  @override
  String get modifierMesDisponibilites => 'Edit my availability';

  @override
  String get modifierVotreCommentaire => 'Edit your comment';

  @override
  String get moi => 'Me';

  @override
  String get moisAout => 'August';

  @override
  String get moisAvril => 'April';

  @override
  String get moisCourtAout => 'Aug.';

  @override
  String get moisCourtAvril => 'Apr.';

  @override
  String get moisCourtDecembre => 'Dec.';

  @override
  String get moisCourtFevrier => 'Feb.';

  @override
  String get moisCourtJanvier => 'Jan.';

  @override
  String get moisCourtJuillet => 'Jul.';

  @override
  String get moisCourtJuin => 'Jun.';

  @override
  String get moisCourtMai => 'May';

  @override
  String get moisCourtMars => 'Mar.';

  @override
  String get moisCourtNovembre => 'Nov.';

  @override
  String get moisCourtOctobre => 'Oct.';

  @override
  String get moisCourtSeptembre => 'Sep.';

  @override
  String get moisDecembre => 'December';

  @override
  String get moiSeul => 'Only me';

  @override
  String get moisFevrier => 'February';

  @override
  String get moisJanvier => 'January';

  @override
  String get moisJuillet => 'July';

  @override
  String get moisJuin => 'June';

  @override
  String get moisMai => 'May';

  @override
  String get moisMars => 'March';

  @override
  String get moisNovembre => 'November';

  @override
  String get moisOctobre => 'October';

  @override
  String get moisPrecedent => 'Previous month';

  @override
  String get moisSeptembre => 'September';

  @override
  String get moisSuivant => 'Next month';

  @override
  String get moment => 'Meal';

  @override
  String get momentPublieEnVotreAbsence =>
      'Your moment was posted while you were away.';

  @override
  String get momentSupprime => 'Moment deleted.';

  @override
  String get motDePasse => 'Password';

  @override
  String get motDePasseChange => 'Password changed';

  @override
  String get motDePasseOublie => 'Forgot password?';

  @override
  String get motDePasseTropSimple =>
      'Password too simple: choose a longer one.';

  @override
  String get moutarde => 'Mustard';

  @override
  String get musique => 'Music';

  @override
  String get musiqueDj => 'Music, DJ';

  @override
  String get n1 => 'No. 1';

  @override
  String get n120CaracteresMaximum => '120 characters maximum.';

  @override
  String get n1Adresse => '1 place';

  @override
  String get n1AdresseConnueParVos => '1 place known by people close to you';

  @override
  String get n1AdresseGardeePourPlus => '1 place saved for later';

  @override
  String get n1AdresseOuVousEtes => '1 place you’ve been to';

  @override
  String get n1An => '1 year';

  @override
  String get n1Avis => '1 review';

  @override
  String get n1NouvelInstant => '1 new Instant';

  @override
  String get n1Personne => '1 person';

  @override
  String get n1PhotoDejaImporteeA => '1 photo already imported was skipped.';

  @override
  String get n1PhotoSansDateNi =>
      '1 photo with no usable date or place was left out.';

  @override
  String get n1PhotoSansPositionRattachee =>
      '1 photo without location, matched by time';

  @override
  String get n1Proche => '1 person close to you';

  @override
  String get n1ProcheYEstAlle => '1 person close to you has been there';

  @override
  String get n1ProcheYRetourne => '1 person close to you goes back';

  @override
  String get n1Proposition => '1 proposal';

  @override
  String get n1Sur2 => '1 of 2';

  @override
  String get n2AvisMin => '2 reviews min.';

  @override
  String get n2Sur2 => '2 of 2';

  @override
  String get n3DerniersMois => 'Last 3 months';

  @override
  String get n60CaracteresAuPlus => '60 characters at most.';

  @override
  String nAdressesGardeesPourPlus(Object n) {
    return '$n places saved for later';
  }

  @override
  String nAdressesOuVousEtes(Object n) {
    return '$n places you’ve been to';
  }

  @override
  String nAvis(Object n) {
    return '$n reviews';
  }

  @override
  String nbAdresses(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: '$n place',
    );
    return '$_temp0';
  }

  @override
  String nbAutres(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return '$_temp0';
  }

  @override
  String nbCommentaires(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n comments',
      one: '$n comment',
    );
    return '$_temp0';
  }

  @override
  String nbHabitues(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regulars',
      one: '$n regular',
    );
    return '$_temp0';
  }

  @override
  String nbInstants(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Instants',
      one: '$n Instant',
    );
    return '$_temp0';
  }

  @override
  String nbJaime(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n likes',
      one: '$n like',
    );
    return '$_temp0';
  }

  @override
  String nbListes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lists',
      one: '$n list',
    );
    return '$_temp0';
  }

  @override
  String nbMoments(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n moments',
      one: '$n moment',
    );
    return '$_temp0';
  }

  @override
  String nbPaysCiel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n countries',
      one: '$n country',
    );
    return '$_temp0';
  }

  @override
  String nbPaysVisites(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n countries visited',
      one: '$n country visited',
    );
    return '$_temp0';
  }

  @override
  String nbPersonnes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '$n person',
    );
    return '$_temp0';
  }

  @override
  String nbPhotos(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n photos',
      one: '$n photo',
    );
    return '$_temp0';
  }

  @override
  String nbSouvenirs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n memories',
      one: '$n memory',
    );
    return '$_temp0';
  }

  @override
  String nbTables(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Tables',
      one: '$n Table',
    );
    return '$_temp0';
  }

  @override
  String nbTablesCiel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: '$n place',
    );
    return '$_temp0';
  }

  @override
  String nbVilles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cities',
      one: '$n city',
    );
    return '$_temp0';
  }

  @override
  String nbVisites(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n visits',
      one: '$n visit',
    );
    return '$_temp0';
  }

  @override
  String nemeFois(Object rang) {
    return '$rang time';
  }

  @override
  String nemeFoisIci(Object rang) {
    return '$rang time here';
  }

  @override
  String nemeVilleSurLaCarteDe(Object rang, Object pseudo) {
    return '$rang city on $pseudo’s map';
  }

  @override
  String get nePlusAfficher => 'Don’t show again';

  @override
  String nePlusAimerLeCommentaire(Object pseudo) {
    return 'Unlike $pseudo’s comment';
  }

  @override
  String get nePlusModifier => 'Stop editing';

  @override
  String get nePlusRepondre => 'Stop replying';

  @override
  String get nePlusSuggerer => 'Stop suggesting';

  @override
  String get nePlusSuivre => 'Unfollow';

  @override
  String nePlusSuivrePseudo(Object pseudo) {
    return 'Unfollow $pseudo?';
  }

  @override
  String get neutre => 'Neutral';

  @override
  String get neVerrontPas => 'Won’t see';

  @override
  String get noireCraieJaune => 'Black, yellow chalk';

  @override
  String get nom => 'Name';

  @override
  String nomAvecQui(Object nom) {
    return '$nom, with whom?';
  }

  @override
  String nombreAdresses(Object nombre) {
    return '$nombre places';
  }

  @override
  String nombreAdressesConnuesParVos(Object nombre) {
    return '$nombre places known by people close to you';
  }

  @override
  String nombreMaxPhotosSouvenirPhotos(
    Object nombreMaxPhotosSouvenir,
    Object enTrop,
  ) {
    return '$nombreMaxPhotosSouvenir photos at most: remove $enTrop (tap the stack, then ×).';
  }

  @override
  String nombreMaxTaguesAuPlus(Object nombreMaxTagues) {
    return '$nombreMaxTagues at most';
  }

  @override
  String nombreMembresActifsPersonnes(Object nombreMembresActifs) {
    return '$nombreMembresActifs people';
  }

  @override
  String get nomDeLaLangue => 'English';

  @override
  String get nomDuLieu => 'Place name';

  @override
  String get nomDUnRestaurant => 'Restaurant name';

  @override
  String get nomDuRestaurant => 'Restaurant name';

  @override
  String get nomDUtilisateur => 'Username';

  @override
  String get nomOuVille => 'Name or city';

  @override
  String nomRegion(Object sorte, Object region, String voyelle) {
    return '$sorte of $region';
  }

  @override
  String nomRetireDeLaListe(Object nom) {
    return '“$nom” removed from the list';
  }

  @override
  String nomsEtNbAutresOntAime(Object noms, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return '$noms and $_temp0 liked this';
  }

  @override
  String nomTableDeNombreMembres(
    Object nom,
    int nombreMembres,
    Object etatTexte,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      nombreMembres,
      locale: localeName,
      other: '$nombreMembres people',
      one: '$nombreMembres person',
    );
    return '$nom, Table of $_temp0, $etatTexte.';
  }

  @override
  String nonVusNouveauxInstants(Object nonVus) {
    return '$nonVus new Instants';
  }

  @override
  String nonVusNouvelInstant(Object nonVus) {
    return '$nonVus new Instant';
  }

  @override
  String get nosMoments => 'Our moments';

  @override
  String get note => 'Rating';

  @override
  String noteDe(Object pseudo) {
    return '$pseudo’s rating';
  }

  @override
  String noteNote(Object note) {
    return 'rating $note';
  }

  @override
  String get noterUnPlatUnVin => 'Rate a dish, a wine…';

  @override
  String notesDeAuteurPseudo(Object auteurPseudo) {
    return '$auteurPseudo’s ratings';
  }

  @override
  String noteSur5(Object note) {
    return '$note out of 5';
  }

  @override
  String noteYear(Object year) {
    return 'Rating $year';
  }

  @override
  String get notifAbonnes => 'Followers';

  @override
  String get notifAbonnesDetail =>
      'New follower, follow request, request accepted';

  @override
  String get notifAvis => 'Opinions';

  @override
  String get notifAvisDetail =>
      'When someone asks your opinion, and answers to yours';

  @override
  String get notifCommentaires => 'Comments';

  @override
  String get notifCommentairesDetail => 'On your moments, and replies';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsChoixDetail =>
      'What Tabl sends you on this phone and your others';

  @override
  String get notifJaime => 'Likes';

  @override
  String get notifJaimeDetail => 'On your moments and comments';

  @override
  String get notifSorties => 'Outings';

  @override
  String get notifSortiesDetail => '“Shall we go?” invitations';

  @override
  String get notreHistoire => 'Our story';

  @override
  String get nouveauMotDePasse => 'New password';

  @override
  String get nouvelleListe => 'New list';

  @override
  String get nouvelles => 'New';

  @override
  String get nouvelleTable => 'New Table';

  @override
  String nouvelleVilleAuteurPseudo(Object auteurPseudo) {
    return 'New city · $auteurPseudo';
  }

  @override
  String nPhotosSansPositionRattachees(Object n) {
    return '$n photos without location, matched by time';
  }

  @override
  String nProchesYRetournent(Object n) {
    return '$n people close to you go back';
  }

  @override
  String nProchesYSontAlles(Object n) {
    return '$n people close to you have been there';
  }

  @override
  String nRang(Object rang) {
    return 'No. $rang';
  }

  @override
  String nStyle(Object n) {
    return '$n style';
  }

  @override
  String nStyles(Object n) {
    return '$n styles';
  }

  @override
  String get objectifPrincipal => 'Main lens';

  @override
  String get ok => 'OK';

  @override
  String onAEnvoyeUnLien(Object email) {
    return 'We sent a confirmation link to $email. This page updates by itself as soon as you’ve confirmed it.';
  }

  @override
  String get onLaRetrouveDansSupprimees =>
      'You’ll find it in “Deleted lists”, at the bottom of your lists.';

  @override
  String get ontAime => 'liked this';

  @override
  String get ontAimeVotreCommentaire => ' liked your comment';

  @override
  String ontAimeVotreMomentOu(Object ou) {
    return ' liked your moment$ou.';
  }

  @override
  String get onTEcoute => 'We’re listening…';

  @override
  String get onYRevient => 'PEOPLE COME BACK';

  @override
  String get onYRevientMajuscule => 'People come back';

  @override
  String get onYVa => 'Shall we go?';

  @override
  String get onYVaVariante => ': shall we go?';

  @override
  String get options => 'Options';

  @override
  String get optionsDeLInstant => 'Instant options';

  @override
  String get ordreDeLaListe => 'List order';

  @override
  String get organisation => 'Planning';

  @override
  String organisationNbMessages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n messages',
      one: '$n message',
    );
    return 'Planning · $_temp0';
  }

  @override
  String get ou => 'Or';

  @override
  String get ouCherchezVous => 'Where are you looking?';

  @override
  String get ouEtiezVous => 'Where were you?';

  @override
  String get ouEtaitCe => 'Where was it?';

  @override
  String get ouiVasY => 'Yes, go';

  @override
  String get ouSontAllesCeuxQue =>
      'Where the people you follow went this month';

  @override
  String get ouVariante => 'Where';

  @override
  String get ouvrirLaFiche => 'Open the page';

  @override
  String get ouvrirLesReglages => 'Open Settings';

  @override
  String get parCuisine => 'By cuisine';

  @override
  String get parEcrit => 'In writing';

  @override
  String get parking => 'Parking';

  @override
  String parmiLesPalierLesMieux(Object palier, Object parmi) {
    return 'In the top $palier% $parmi.';
  }

  @override
  String get partagezLaVideoDUn =>
      'Share a restaurant’s video to Tabl: it joins your saved places.';

  @override
  String get partagezLesBonnesAdressesAvec => 'Share great places with ';

  @override
  String get parVille => 'By city';

  @override
  String get pasAuRestaurant => 'Not at a restaurant';

  @override
  String get pasClair => 'Unclear';

  @override
  String get pasDAccord => 'I disagree';

  @override
  String get pasDansTabl => 'Not on Tabl?';

  @override
  String get pasDansTablSeul => 'Not on Tabl';

  @override
  String get pasDeNote => 'no rating';

  @override
  String get pasDeReseauVotreMoment =>
      'No network. Your moment is kept on this phone; nothing was sent.';

  @override
  String get pasEncoreDeCompte => 'No account yet?';

  @override
  String get pasEncoreDeVilleIci => 'No city here yet.';

  @override
  String get passe => 'Past';

  @override
  String get passer => 'Skip';

  @override
  String get pays => 'COUNTRIES';

  @override
  String get paysAfghanistan => 'Afghanistan';

  @override
  String get paysAfriqueDuSud => 'South Africa';

  @override
  String get paysAkrotiriSovereignBaseArea => 'Akrotiri Sovereign Base Area';

  @override
  String get paysAland => 'Åland';

  @override
  String get paysAlbanie => 'Albania';

  @override
  String get paysAlgerie => 'Algeria';

  @override
  String get paysAllemagne => 'Germany';

  @override
  String get paysAndorre => 'Andorra';

  @override
  String get paysAngola => 'Angola';

  @override
  String get paysAnguilla => 'Anguilla';

  @override
  String get paysAntarctique => 'Antarctica';

  @override
  String get paysAntiguaEtBarbuda => 'Antigua and Barbuda';

  @override
  String get paysArabieSaoudite => 'Saudi Arabia';

  @override
  String get paysArgentine => 'Argentina';

  @override
  String get paysArmenie => 'Armenia';

  @override
  String get paysAruba => 'Aruba';

  @override
  String get paysAustralie => 'Australia';

  @override
  String get paysAutriche => 'Austria';

  @override
  String get paysAzerbaidjan => 'Azerbaijan';

  @override
  String get paysBahamas => 'Bahamas';

  @override
  String get paysBahrein => 'Bahrain';

  @override
  String get paysBangladesh => 'Bangladesh';

  @override
  String get paysBarbade => 'Barbados';

  @override
  String get paysBaykonurCosmodrome => 'Baikonur Cosmodrome';

  @override
  String get paysBelgique => 'Belgium';

  @override
  String get paysBelize => 'Belize';

  @override
  String get paysBenin => 'Benin';

  @override
  String get paysBermudes => 'Bermuda';

  @override
  String get paysBhoutan => 'Bhutan';

  @override
  String get paysBielorussie => 'Belarus';

  @override
  String paysBilan(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'countries',
      one: 'country',
    );
    return '$_temp0';
  }

  @override
  String get paysBirmanie => 'Myanmar';

  @override
  String get paysBolivie => 'Bolivia';

  @override
  String get paysBosnieHerzegovine => 'Bosnia and Herzegovina';

  @override
  String get paysBotswana => 'Botswana';

  @override
  String get paysBresil => 'Brazil';

  @override
  String get paysBrunei => 'Brunei';

  @override
  String get paysBulgarie => 'Bulgaria';

  @override
  String get paysBurkinaFaso => 'Burkina Faso';

  @override
  String get paysBurundi => 'Burundi';

  @override
  String get paysCambodge => 'Cambodia';

  @override
  String get paysCameroun => 'Cameroon';

  @override
  String get paysCanada => 'Canada';

  @override
  String get paysCapVert => 'Cape Verde';

  @override
  String get paysChili => 'Chile';

  @override
  String get paysChine => 'China';

  @override
  String get paysChypre => 'Cyprus';

  @override
  String get paysChypreDuNord => 'Northern Cyprus';

  @override
  String get paysCiteDuVatican => 'Vatican City';

  @override
  String get paysClippertonIsland => 'Clipperton Island';

  @override
  String get paysColombie => 'Colombia';

  @override
  String get paysComores => 'Comoros';

  @override
  String get paysCoralSeaIslands => 'Coral Sea Islands';

  @override
  String get paysCoreeDuNord => 'North Korea';

  @override
  String get paysCoreeDuSud => 'South Korea';

  @override
  String get paysCostaRica => 'Costa Rica';

  @override
  String get paysCoteDIvoire => 'Côte d’Ivoire';

  @override
  String get paysCroatie => 'Croatia';

  @override
  String get paysCuba => 'Cuba';

  @override
  String get paysCuracao => 'Curaçao';

  @override
  String get paysDanemark => 'Denmark';

  @override
  String get paysDhekeliaSovereignBaseArea => 'Dhekelia Sovereign Base Area';

  @override
  String get paysDjibouti => 'Djibouti';

  @override
  String get paysDominique => 'Dominica';

  @override
  String get paysEgypte => 'Egypt';

  @override
  String get paysEmiratsArabesUnis => 'United Arab Emirates';

  @override
  String get paysEquateur => 'Ecuador';

  @override
  String get paysErythree => 'Eritrea';

  @override
  String get paysEspagne => 'Spain';

  @override
  String get paysEstonie => 'Estonia';

  @override
  String get paysEswatini => 'Eswatini';

  @override
  String get paysEtatsFederesDeMicronesie => 'Federated States of Micronesia';

  @override
  String get paysEtatsUnis => 'United States';

  @override
  String get paysEthiopie => 'Ethiopia';

  @override
  String get paysFidji => 'Fiji';

  @override
  String get paysFinlande => 'Finland';

  @override
  String get paysFrance => 'France';

  @override
  String get paysGabon => 'Gabon';

  @override
  String get paysGambie => 'Gambia';

  @override
  String get paysGeorgie => 'Georgia';

  @override
  String get paysGeorgieDuSudEtLesIlesSandwichDuSud =>
      'South Georgia and the South Sandwich Islands';

  @override
  String get paysGhana => 'Ghana';

  @override
  String get paysGibraltar => 'Gibraltar';

  @override
  String get paysGlacierDeSiachen => 'Siachen Glacier';

  @override
  String get paysGrece => 'Greece';

  @override
  String get paysGrenade => 'Grenada';

  @override
  String get paysGroenland => 'Greenland';

  @override
  String get paysGuam => 'Guam';

  @override
  String get paysGuatemala => 'Guatemala';

  @override
  String get paysGuernesey => 'Guernsey';

  @override
  String get paysGuinee => 'Guinea';

  @override
  String get paysGuineeBissau => 'Guinea-Bissau';

  @override
  String get paysGuineeEquatoriale => 'Equatorial Guinea';

  @override
  String get paysGuyana => 'Guyana';

  @override
  String get paysHaiti => 'Haiti';

  @override
  String get paysHonduras => 'Honduras';

  @override
  String get paysHongKong => 'Hong Kong';

  @override
  String get paysHongrie => 'Hungary';

  @override
  String get paysIleDeMan => 'Isle of Man';

  @override
  String get paysIleNorfolk => 'Norfolk Island';

  @override
  String get paysIlesAshmoreEtCartier => 'Ashmore and Cartier Islands';

  @override
  String get paysIlesCaimans => 'Cayman Islands';

  @override
  String get paysIlesCook => 'Cook Islands';

  @override
  String get paysIlesFeroe => 'Faroe Islands';

  @override
  String get paysIlesHeardEtMacdonald => 'Heard Island and McDonald Islands';

  @override
  String get paysIlesMalouines => 'Falkland Islands';

  @override
  String get paysIlesMariannesDuNord => 'Northern Mariana Islands';

  @override
  String get paysIlesMarshall => 'Marshall Islands';

  @override
  String get paysIlesPitcairn => 'Pitcairn Islands';

  @override
  String get paysIlesSalomon => 'Solomon Islands';

  @override
  String get paysIlesTurquesEtCaiques => 'Turks and Caicos Islands';

  @override
  String get paysIlesViergesBritanniques => 'British Virgin Islands';

  @override
  String get paysIlesViergesDesEtatsUnis => 'US Virgin Islands';

  @override
  String get paysInde => 'India';

  @override
  String get paysIndonesie => 'Indonesia';

  @override
  String get paysIrak => 'Iraq';

  @override
  String get paysIran => 'Iran';

  @override
  String get paysIrlande => 'Ireland';

  @override
  String get paysIslande => 'Iceland';

  @override
  String get paysIsrael => 'Israel';

  @override
  String get paysItalie => 'Italy';

  @override
  String get paysJamaique => 'Jamaica';

  @override
  String get paysJapon => 'Japan';

  @override
  String get paysJersey => 'Jersey';

  @override
  String get paysJordanie => 'Jordan';

  @override
  String get paysKazakhstan => 'Kazakhstan';

  @override
  String get paysKenya => 'Kenya';

  @override
  String get paysKirghizistan => 'Kyrgyzstan';

  @override
  String get paysKiribati => 'Kiribati';

  @override
  String get paysKosovo => 'Kosovo';

  @override
  String get paysKoweit => 'Kuwait';

  @override
  String get paysLaos => 'Laos';

  @override
  String get paysLesotho => 'Lesotho';

  @override
  String get paysLettonie => 'Latvia';

  @override
  String get paysLiban => 'Lebanon';

  @override
  String get paysLiberia => 'Liberia';

  @override
  String get paysLibye => 'Libya';

  @override
  String get paysLiechtenstein => 'Liechtenstein';

  @override
  String get paysLituanie => 'Lithuania';

  @override
  String get paysLuxembourg => 'Luxembourg';

  @override
  String get paysMacao => 'Macao';

  @override
  String get paysMacedoineDuNord => 'North Macedonia';

  @override
  String get paysMadagascar => 'Madagascar';

  @override
  String get paysMalaisie => 'Malaysia';

  @override
  String get paysMalawi => 'Malawi';

  @override
  String get paysMaldives => 'Maldives';

  @override
  String get paysMali => 'Mali';

  @override
  String get paysMalte => 'Malta';

  @override
  String get paysMaroc => 'Morocco';

  @override
  String get paysMaurice => 'Mauritius';

  @override
  String get paysMauritanie => 'Mauritania';

  @override
  String get paysMexique => 'Mexico';

  @override
  String get paysMoldavie => 'Moldova';

  @override
  String get paysMonaco => 'Monaco';

  @override
  String get paysMongolie => 'Mongolia';

  @override
  String get paysMontenegro => 'Montenegro';

  @override
  String get paysMontserrat => 'Montserrat';

  @override
  String get paysMozambique => 'Mozambique';

  @override
  String get paysNamibie => 'Namibia';

  @override
  String get paysNauru => 'Nauru';

  @override
  String get paysNepal => 'Nepal';

  @override
  String get paysNicaragua => 'Nicaragua';

  @override
  String get paysNiger => 'Niger';

  @override
  String get paysNigeria => 'Nigeria';

  @override
  String get paysNiue => 'Niue';

  @override
  String get paysNorvege => 'Norway';

  @override
  String get paysNouvelleCaledonie => 'New Caledonia';

  @override
  String get paysNouvelleZelande => 'New Zealand';

  @override
  String get paysOman => 'Oman';

  @override
  String get paysOuganda => 'Uganda';

  @override
  String get paysOuzbekistan => 'Uzbekistan';

  @override
  String get paysPakistan => 'Pakistan';

  @override
  String get paysPalaos => 'Palau';

  @override
  String get paysPalestine => 'Palestine';

  @override
  String get paysPanama => 'Panama';

  @override
  String get paysPapouasieNouvelleGuinee => 'Papua New Guinea';

  @override
  String get paysParaguay => 'Paraguay';

  @override
  String get paysPaysBas => 'Netherlands';

  @override
  String get paysPerou => 'Peru';

  @override
  String get paysPhilippines => 'Philippines';

  @override
  String get paysPologne => 'Poland';

  @override
  String get paysPolynesieFrancaise => 'French Polynesia';

  @override
  String get paysPortoRico => 'Puerto Rico';

  @override
  String get paysPortugal => 'Portugal';

  @override
  String get paysQatar => 'Qatar';

  @override
  String get paysRepubliqueCentrafricaine => 'Central African Republic';

  @override
  String get paysRepubliqueDemocratiqueDuCongo =>
      'Democratic Republic of the Congo';

  @override
  String get paysRepubliqueDominicaine => 'Dominican Republic';

  @override
  String get paysRepubliqueDuCongo => 'Republic of the Congo';

  @override
  String get paysRoumanie => 'Romania';

  @override
  String get paysRoyaumeUni => 'United Kingdom';

  @override
  String get paysRussie => 'Russia';

  @override
  String get paysRwanda => 'Rwanda';

  @override
  String get paysSaharaOccidental => 'Western Sahara';

  @override
  String get paysSaintBarthelemy => 'Saint Barthélemy';

  @override
  String get paysSaintChristopheEtNieves => 'Saint Kitts and Nevis';

  @override
  String get paysSainteHelene => 'Saint Helena';

  @override
  String get paysSainteLucie => 'Saint Lucia';

  @override
  String get paysSaintMarin => 'San Marino';

  @override
  String get paysSaintMartin => 'Saint Martin';

  @override
  String get paysSaintPierreEtMiquelon => 'Saint Pierre and Miquelon';

  @override
  String get paysSaintVincentEtLesGrenadines =>
      'Saint Vincent and the Grenadines';

  @override
  String get paysSalvador => 'El Salvador';

  @override
  String get paysSamoa => 'Samoa';

  @override
  String get paysSamoaAmericaines => 'American Samoa';

  @override
  String get paysSaoTomeEtPrincipe => 'São Tomé and Príncipe';

  @override
  String get paysSenegal => 'Senegal';

  @override
  String get paysSerbie => 'Serbia';

  @override
  String get paysSeychelles => 'Seychelles';

  @override
  String get paysSierraLeone => 'Sierra Leone';

  @override
  String get paysSingapour => 'Singapore';

  @override
  String get paysSlovaquie => 'Slovakia';

  @override
  String get paysSlovenie => 'Slovenia';

  @override
  String get paysSomalie => 'Somalia';

  @override
  String get paysSomaliland => 'Somaliland';

  @override
  String get paysSoudan => 'Sudan';

  @override
  String get paysSoudanDuSud => 'South Sudan';

  @override
  String get paysSpratlyIs => 'Spratly Islands';

  @override
  String get paysSriLanka => 'Sri Lanka';

  @override
  String get paysSuede => 'Sweden';

  @override
  String get paysSuisse => 'Switzerland';

  @override
  String get paysSuriname => 'Suriname';

  @override
  String get paysSyrie => 'Syria';

  @override
  String get paysTadjikistan => 'Tajikistan';

  @override
  String get paysTaiwan => 'Taiwan';

  @override
  String get paysTanzanie => 'Tanzania';

  @override
  String get paysTchad => 'Chad';

  @override
  String get paysTchequie => 'Czechia';

  @override
  String get paysTerresAustralesEtAntarctiquesFrancaises =>
      'French Southern and Antarctic Lands';

  @override
  String get paysTerritoireBritanniqueDeLOceanIndien =>
      'British Indian Ocean Territory';

  @override
  String get paysTerritoiresExterieursAustraliensDeLOceanIndien =>
      'Australian Indian Ocean Territories';

  @override
  String get paysThailande => 'Thailand';

  @override
  String get paysTimorOriental => 'East Timor';

  @override
  String get paysTogo => 'Togo';

  @override
  String get paysTonga => 'Tonga';

  @override
  String get paysTriniteEtTobago => 'Trinidad and Tobago';

  @override
  String get paysTunisie => 'Tunisia';

  @override
  String get paysTurkmenistan => 'Turkmenistan';

  @override
  String get paysTurquie => 'Turkey';

  @override
  String get paysTuvalu => 'Tuvalu';

  @override
  String get paysUkraine => 'Ukraine';

  @override
  String get paysUnitedStatesMinorOutlyingIslands =>
      'United States Minor Outlying Islands';

  @override
  String get paysUruguay => 'Uruguay';

  @override
  String get paysUsNavalBaseGuantanamoBay => 'US Naval Base Guantanamo Bay';

  @override
  String get paysVanuatu => 'Vanuatu';

  @override
  String get paysVenezuela => 'Venezuela';

  @override
  String get paysVietNam => 'Vietnam';

  @override
  String get paysVisites => 'Countries visited';

  @override
  String get paysWallisEtFutuna => 'Wallis and Futuna';

  @override
  String get paysYemen => 'Yemen';

  @override
  String get paysZambie => 'Zambia';

  @override
  String get paysZimbabwe => 'Zimbabwe';

  @override
  String get periode => 'Period';

  @override
  String get periodeCouverte => 'Period covered';

  @override
  String get personnaliserMaCouverture => 'Customize my cover';

  @override
  String get personneATaguerPourL =>
      'Nobody to tag yet: follow people to find them here.';

  @override
  String get personneDeCeNom => 'Nobody by that name';

  @override
  String get personneDeVotreReseauEtendu =>
      'person from your extended network has been there';

  @override
  String get personneDeVotreReseauN => 'Nobody in your network has been there';

  @override
  String get personneNAEncoreAime => 'Nobody has liked it yet';

  @override
  String personneNAEncoreTague(Object prenom) {
    return 'Nobody has tagged $prenom yet.';
  }

  @override
  String get personneNeVousSuitEncore => 'Nobody follows you yet';

  @override
  String get personneNYAEncore => 'Nobody has posted a moment here on Tabl yet';

  @override
  String get personneNYEstEncore => 'Nobody has been there yet.';

  @override
  String get personnePourLInstantSuivez =>
      'Nobody yet: follow people to choose them here.';

  @override
  String get personnesDeVotreReseauEtendu =>
      'people from your extended network have been there';

  @override
  String get petitDejeuner => 'breakfast';

  @override
  String get petitDejeunerMajuscule => 'Breakfast';

  @override
  String get peuDAdressesIciLe =>
      'Few places here: the extended network is added';

  @override
  String get peuventVoir => 'Can see';

  @override
  String get photoDeProfilMiseA => 'Profile photo updated.';

  @override
  String get photoGardee => 'photo kept';

  @override
  String photoNumeroN(int n) {
    return 'Photo $n';
  }

  @override
  String get photoPrincipale => 'Main photo';

  @override
  String get photosDeLaListe => 'List photos';

  @override
  String get photosGardees => 'photos kept';

  @override
  String get photosLeMaximumPubliable => 'photos · the maximum you can post';

  @override
  String photosRetirezEnValeurPour(Object valeur) {
    return 'photos · remove $valeur to post';
  }

  @override
  String get photoSupprimee => 'Photo deleted';

  @override
  String get phototheque => 'Photo library';

  @override
  String photoValeur(Object valeur) {
    return 'Photo $valeur';
  }

  @override
  String photoValeurDeLaRecette(Object valeur) {
    return 'Photo $valeur of the recipe, full size';
  }

  @override
  String photoValeurSurEnregistreesNombre(
    Object valeur,
    Object enregistreesNombre,
  ) {
    return 'Photo $valeur of $enregistreesNombre';
  }

  @override
  String get pincezPourZoomerTouchezUne =>
      'Pinch to zoom · tap a city to open it';

  @override
  String get piqueNique => 'Picnic';

  @override
  String get placerIci => 'Place here';

  @override
  String get placerSurLaCarte => 'Place on the map';

  @override
  String get plat => 'Dish';

  @override
  String get plats => 'Dishes';

  @override
  String get plus => 'More';

  @override
  String get plusDeMondeATable => 'More people at the table';

  @override
  String get plusMinuscule => 'more';

  @override
  String plusNAutresAdresses(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '+ $n more places',
      one: '+ $n more place',
    );
    return '$_temp0';
  }

  @override
  String get plusProches => 'Nearest';

  @override
  String get plusTard => 'Later';

  @override
  String get plusTot => 'Earlier';

  @override
  String get politiqueDeConfidentialite => 'Privacy Policy';

  @override
  String get pourRendreTablMeilleur => 'To make Tabl better';

  @override
  String get pourVotreVisite => 'For your visit';

  @override
  String get pratique => 'Practical';

  @override
  String premiereFoisEnValeurYear(Object valeur, Object year) {
    return 'First time in $valeur $year';
  }

  @override
  String get premiersPas => 'First steps';

  @override
  String get prendreUnePhoto => 'Take a photo';

  @override
  String get prenezAuMoinsUnePhoto => 'Take at least one photo.';

  @override
  String get prenezLAssietteEnPhoto =>
      'Take a photo of the plate, or choose it from your photos, just below on the left.';

  @override
  String get preparationDeVosPhotos => 'Preparing your photos…';

  @override
  String get presDeVosPhotos => 'NEAR YOUR PHOTOS';

  @override
  String get presDeVosPhotosMajuscule => 'Near your photos';

  @override
  String get presDeVous => 'NEAR YOU';

  @override
  String get presDeVousMajuscule => 'Near you';

  @override
  String get presDUneAutrePhoto => 'NEAR ANOTHER PHOTO';

  @override
  String get presentation => 'Presentation';

  @override
  String prevuValeur(Object valeur) {
    return 'Planned $valeur';
  }

  @override
  String prevuValeurAHeure(Object valeur, Object heure) {
    return 'Planned $valeur at $heure';
  }

  @override
  String get principale => 'Main';

  @override
  String prixDUnPlatValeur(Object valeur) {
    return 'Price of a dish: $valeur';
  }

  @override
  String prixSurQuatre(Object prix) {
    return '$prix out of 4';
  }

  @override
  String prochesProches(Object proches) {
    return '$proches people close to you';
  }

  @override
  String get prochesYSontAlles => 'people close to you have been there';

  @override
  String get procheYEstAlle => 'person close to you has been there';

  @override
  String get profil => 'Profile';

  @override
  String get profilIntrouvableContacteLeSupport =>
      'Profile not found. Contact support.';

  @override
  String get profilPrive => 'Private profile';

  @override
  String get profilPublic => 'Public profile';

  @override
  String progressionSoumisProgressionEligiblesOnt(
    Object progressionSoumis,
    Object progressionEligibles,
  ) {
    return '$progressionSoumis/$progressionEligibles have answered';
  }

  @override
  String get propose => 'Proposed';

  @override
  String proposeADeuxEtNbAutres(Object premier, Object second, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return 'Suggested to $premier, $second and $_temp0.';
  }

  @override
  String proposeAFirst(Object first) {
    return 'Suggested to $first.';
  }

  @override
  String proposeAValeurEtValeur2(Object valeur, Object valeur2) {
    return 'Suggested to $valeur and $valeur2.';
  }

  @override
  String get proposeDApresVotrePosition =>
      'Suggested based on your location. Tap it to change it.';

  @override
  String proposeParPeutProposerDe(Object proposePar) {
    return '$proposePar can propose new dates.';
  }

  @override
  String get proposerDAutresDates => 'Propose other dates';

  @override
  String get proposerDeNouvellesDates => 'Propose new dates';

  @override
  String get proposerDesDates => 'Propose dates';

  @override
  String get proposerPropose => 'Propose';

  @override
  String get proposerSuggest => 'Suggest';

  @override
  String get proposerUnRestaurant => 'Propose a restaurant';

  @override
  String proposerValeur(Object valeur) {
    return 'Suggest · $valeur';
  }

  @override
  String get proposezLaALaTable => 'Propose it to the Table.';

  @override
  String propositionsTableNombrePropositions(Object propositionsTableNombre) {
    return '$propositionsTableNombre proposals';
  }

  @override
  String pseudoALanceUneNouvelle(Object pseudo) {
    return '$pseudo started a new date search.';
  }

  @override
  String pseudoEtNbAutres(Object pseudo, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return '$pseudo and $_temp0';
  }

  @override
  String pseudoNAuraPlusAcces(Object pseudo) {
    return '$pseudo will no longer have access to this Table.';
  }

  @override
  String pseudoNeVerraPlusVos(Object pseudo) {
    return '$pseudo will no longer see your followers-only moments. They won’t be notified.';
  }

  @override
  String pseudoVousSuitDesormais(Object pseudo) {
    return '$pseudo now follows you.';
  }

  @override
  String pseudoYEstAlle(Object qui, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'have been there',
      one: 'has been there',
    );
    return '$qui $_temp0';
  }

  @override
  String get publicationAnnuleeVotreMomentEst =>
      'Posting canceled. Your moment is kept on this phone.';

  @override
  String publicationDePseudo(Object pseudo) {
    return 'Post by $pseudo';
  }

  @override
  String get publicationDUnSouvenir => 'Post a memory';

  @override
  String get publicationEnCours => 'Posting in progress';

  @override
  String get publicationInterrompueBrouillonGarde =>
      'Posting was interrupted: your draft is saved.';

  @override
  String get publications => 'Posts';

  @override
  String publieMaisImpossibleDeLe(Object valeur) {
    return 'Posted, but it could not be shared with $valeur.';
  }

  @override
  String get publieMaisLAjoutA =>
      'Posted, but adding it to one of your Tables failed.';

  @override
  String publieMaisLAjoutAN(Object n) {
    return 'Posted, but adding it to $n of your Tables failed.';
  }

  @override
  String get publier => 'Post';

  @override
  String get publierQuandMeme => 'Post anyway';

  @override
  String get publierLeCommentaire => 'Post the comment';

  @override
  String get publierUnMoment => 'Post a moment';

  @override
  String get publierUnMomentUnBrouillon => 'Post a moment, a draft to finish';

  @override
  String get publiezLePremierMomentSur =>
      'Post the first moment on Tabl: the discovery will be in your name.';

  @override
  String get qualitePrix => 'Value for money';

  @override
  String get quandEtaitCe => 'When was it?';

  @override
  String get quandQuelquUnVousTague =>
      'When someone tags you in a moment, it shows up here.';

  @override
  String get quatreCartes => 'Four maps';

  @override
  String get quAvezVousRemarque => 'What did you notice?';

  @override
  String get quelLieuDansQuelleVille =>
      'Which place, in which city, and what’s wrong?';

  @override
  String get quelMomentOuQuelCompte => 'Which moment or account, and why?';

  @override
  String get quelqueChoseNeMarchePas => 'Something doesn’t work';

  @override
  String get quelquesMotsSiVousLe => 'A few words, if you like';

  @override
  String get quelRestaurant => 'Which restaurant?';

  @override
  String get queSEstIlPasse => 'What happened? What did you expect instead?';

  @override
  String get quEssayaisTuDeFaire =>
      'What were you trying to do, and what confused you?';

  @override
  String get quiEtaitLa => 'Who was there';

  @override
  String quiEtVousYEtes(Object qui) {
    return '$qui and you have been there';
  }

  @override
  String get quiPeutVoir => 'Who can see?';

  @override
  String quiPeutVoirLibelle(Object libelle) {
    return 'Who can see? $libelle';
  }

  @override
  String get quiPeutVoirSeul => 'Who can see';

  @override
  String get quitter => 'Leave';

  @override
  String get quitterLaTable => 'Leave the Table';

  @override
  String get quitterLImportation => 'Leave the import?';

  @override
  String quitterNom(Object nom) {
    return 'Leave $nom?';
  }

  @override
  String get quiYEstAlle => 'Who has been there';

  @override
  String get raconteNousTonIdeeQu =>
      'Tell us your idea: what would it change for you?';

  @override
  String get rapprochezVousPourVoirLes => 'Zoom in to see restaurants';

  @override
  String get reagir => 'React';

  @override
  String reagirAvecEmoji(Object emoji) {
    return 'React with $emoji';
  }

  @override
  String get recemmentATableAvecVous => 'Recently at the table with you';

  @override
  String get recents => 'Recent';

  @override
  String get recette => 'Recipe';

  @override
  String get recevezUnCodePourChoisir =>
      'We’ll email you a code to choose a new one.';

  @override
  String get recevoirUnCode => 'Get a code';

  @override
  String get rechercheDuRestaurant => 'Looking for the restaurant…';

  @override
  String get rechercher => 'Search';

  @override
  String get reduire => 'Collapse';

  @override
  String get reessayer => 'Try again';

  @override
  String get refuser => 'Decline';

  @override
  String get reglages => 'Settings';

  @override
  String get remettre => 'Put back';

  @override
  String get rendrePrivee => 'Make private';

  @override
  String get rendrePublic => 'Make public';

  @override
  String get rendrePublique => 'Make public';

  @override
  String get rendreVotreProfilPublic => 'Make your profile public?';

  @override
  String get renommer => 'Rename';

  @override
  String get renvoyerLeCode => 'Resend the code';

  @override
  String get repasEnCours => 'Meal in progress';

  @override
  String repasNombreRepas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n meals',
      one: '$n meal',
    );
    return '$_temp0';
  }

  @override
  String get repasRetrouves => 'Meals found';

  @override
  String get replanifier => 'Reschedule?';

  @override
  String get replanifierSeul => 'Reschedule';

  @override
  String get repondezEnUnToucherVotre =>
      'Answer in one tap. Your answer stays private.';

  @override
  String get repondre => 'Reply';

  @override
  String get reponse => 'Answer';

  @override
  String reponseEnvoyeeADemandeur(Object demandeur) {
    return 'Answer sent to $demandeur.';
  }

  @override
  String get reprendre => 'Retake';

  @override
  String get reseauEtendu => 'Extended network';

  @override
  String get reseauPriveEntreAmis => 'Private network among friends';

  @override
  String get reservationConseillee => 'Booking recommended';

  @override
  String get reserver => 'Book';

  @override
  String ressentiEmoji(Object emoji) {
    return 'Feeling $emoji';
  }

  @override
  String ressentiEmojiVisite(Object emoji, Object visite) {
    return 'Feeling $emoji, $visite';
  }

  @override
  String get restaurant => 'Restaurant';

  @override
  String get restaurantMinuscule => 'restaurant';

  @override
  String restaurantNomEstDejaPropose(Object restaurantNom) {
    return '$restaurantNom has already been proposed in this Table.';
  }

  @override
  String restaurantNomMaintenant(Object restaurantNom) {
    return '$restaurantNom · now';
  }

  @override
  String restaurantNomNombreFoisFois(Object restaurantNom, int nombreFois) {
    String _temp0 = intl.Intl.pluralLogic(
      nombreFois,
      locale: localeName,
      other: '$nombreFois times',
      one: '$nombreFois time',
    );
    return '$restaurantNom · $_temp0 together';
  }

  @override
  String restaurantNomVilleProposePar(
    Object restaurantNom,
    Object ville,
    Object proposePar,
  ) {
    return '$restaurantNom $ville, proposed by $proposePar.';
  }

  @override
  String get restaurantOuVille => 'Restaurant or city';

  @override
  String get restaurants => 'Restaurants';

  @override
  String get restaurantsDeVotreCercle => 'Restaurants from your circle';

  @override
  String get restaurantsMinuscule => 'restaurants';

  @override
  String get resto => 'meal out';

  @override
  String get resultats => 'Results';

  @override
  String resumeDuoJour(
    Object moments,
    Object adresses,
    Object restaurant,
    Object jour,
    Object mois,
  ) {
    return '$moments together, at $adresses. The last one: $restaurant, on $mois $jour.';
  }

  @override
  String resumeDuoMois(
    Object moments,
    Object adresses,
    Object restaurant,
    Object mois,
  ) {
    return '$moments together, at $adresses. The last one: $restaurant, in $mois.';
  }

  @override
  String resumeDuoSansLieu(Object moments) {
    return '$moments together.';
  }

  @override
  String get retablir => 'Restore';

  @override
  String get retire => 'Removed';

  @override
  String get retireDeVosEnvies => 'Removed from your saved places.';

  @override
  String get retirees => 'Removed';

  @override
  String get retirer => 'Remove';

  @override
  String get retirerCettePhoto => 'Remove this photo';

  @override
  String get retirerDeMesAbonnes => 'Remove from my followers';

  @override
  String get retirerDeMesEnvies => 'Remove from my saved places';

  @override
  String retirerEmoji(Object emoji) {
    return 'Remove $emoji';
  }

  @override
  String get retirerLaCapture => 'Remove the screenshot';

  @override
  String retirerLaPhotoRang(Object rang) {
    return 'Remove photo $rang';
  }

  @override
  String retirerLeFiltreLibelle(Object libelle) {
    return 'Remove the filter $libelle';
  }

  @override
  String get retirerLEpingle => 'Remove the pin';

  @override
  String retirerLibelle(Object libelle) {
    return 'Remove: $libelle';
  }

  @override
  String get retirerMonNomDeCe => 'Remove my name from this place';

  @override
  String get retirerMonTag => 'Remove my tag';

  @override
  String retirerPseudo(Object pseudo) {
    return 'Remove $pseudo?';
  }

  @override
  String get retirerVotreNom => 'Remove your name?';

  @override
  String get retour => 'Back';

  @override
  String get retourAVotreProfil => 'Back to your profile';

  @override
  String get retournerLaCamera => 'Flip camera';

  @override
  String get revenir => 'Back';

  @override
  String revenusParmiVenus(int revenus, int venus) {
    return '$revenus of the $venus people you follow who came here went back.';
  }

  @override
  String get revoirLesExplications => 'See the walkthrough again';

  @override
  String get revoirTousLesMoments => 'See all moments';

  @override
  String get revoirVosMoments => 'See your moments again';

  @override
  String get rienDeNeufPourL => 'Nothing new for now';

  @override
  String get rienDeNouveau => 'Nothing new';

  @override
  String get rienDeNouveauPourLe => 'Nothing new for now.';

  @override
  String get rienNEntreDansVotre =>
      'Nothing goes into your profile without your consent, meal by meal.';

  @override
  String get romantique => 'Romantic';

  @override
  String get rondBlancLaOuVous => 'White dot: where you are';

  @override
  String get rondBlancLEndroitDe => 'White dot: where your photos were taken';

  @override
  String get rondsBlancsLesEndroitsDe =>
      'White dots: where your photos were taken';

  @override
  String get saCarte => 'Their map';

  @override
  String get sansAbonnementsVotreProfilPeut =>
      'Even without following anyone, your profile can already fill up.';

  @override
  String get sansGluten => 'Gluten-free';

  @override
  String get sansMarche => 'Step-free';

  @override
  String get saPhotoSeraEffaceeDe =>
      'Its photo will be erased from this phone.';

  @override
  String saPremiereAdresseANom(Object nom) {
    return 'Their first place in $nom';
  }

  @override
  String get seConnecter => 'Log in  →';

  @override
  String get seConnecterVariante => 'Log in';

  @override
  String get seDeconnecter => 'Log out';

  @override
  String get selectionnezTousLesJoursOu =>
      'Select all the days you’re available.';

  @override
  String get service => 'Service';

  @override
  String get sesMomentsEtSesCommentaires =>
      'Their moments and comments are hidden from you.';

  @override
  String get sesMomentsEtSesCommentairesDisparaitront =>
      'Their moments and comments will disappear for you, and yours for this account. Your mutual follows will be removed. Nobody is notified.';

  @override
  String get sesMomentsPourrontDeNouveau =>
      'Their moments may appear again. Your follows, however, don’t come back.';

  @override
  String sesNPhotosSerontEffacees(Object n) {
    return 'Its $n photos will be erased from this phone.';
  }

  @override
  String get sesReponsesPartirontAvecLui => 'Its replies will go with it.';

  @override
  String get seulE => 'Alone';

  @override
  String get seulement => 'Only…';

  @override
  String seulementPseudo(Object pseudo) {
    return 'Only $pseudo';
  }

  @override
  String seulementValeurValeur2(Object valeur, Object valeur2) {
    return 'Only $valeur +$valeur2';
  }

  @override
  String get seulesLesPersonnesQueVous =>
      'Only people you approve see your moments.';

  @override
  String get signaler => 'Report';

  @override
  String signalerDesignation(Object designation) {
    return 'Report $designation';
  }

  @override
  String get signalerUnContenu => 'Report content';

  @override
  String get sInscrire => 'Sign up';

  @override
  String get siVousVoulez => 'If you like';

  @override
  String get sombre => 'Dark';

  @override
  String get sonProfilEstPriveVous =>
      'Their profile is private: you will no longer see their moments, unless you send a new request.';

  @override
  String get sorteCanton => 'Canton';

  @override
  String get sorteComte => 'County';

  @override
  String get sorteDepartement => 'Department';

  @override
  String get sorteDistrict => 'District';

  @override
  String get sorteEtat => 'State';

  @override
  String get sortePrefecture => 'Prefecture';

  @override
  String get sorteProvince => 'Province';

  @override
  String get sorteRegion => 'Region';

  @override
  String get souhaiteVousSuivre => ' wants to follow you.';

  @override
  String get souvenir => 'Memory';

  @override
  String get souvenirAjoute => 'memory added';

  @override
  String get souvenirAjouteVariante => 'Memory added.';

  @override
  String get souvenirDApresVosPhotos => 'Memory · from your photos';

  @override
  String get souvenirs => 'Memories';

  @override
  String get souvenirsAjoutes => 'memories added';

  @override
  String get souvenirsDApresVosPhotos => 'Memories · from your photos';

  @override
  String get souvenirSupprime => 'Memory deleted.';

  @override
  String get spamOuArnaque => 'Spam or scam';

  @override
  String get suisCeQueTesAmis =>
      'Follow what your friends eat and where they go out.';

  @override
  String get suivant => 'Next';

  @override
  String get suivezCellesQueVousConnaissez =>
      'Follow the ones you know: their meals will fill your Feed.';

  @override
  String get suivezDesPersonnesPourPouvoir =>
      'Follow people to be able to invite them.';

  @override
  String suivezPseudoPourVoirSes(Object pseudo) {
    return 'Follow $pseudo to see their moments.';
  }

  @override
  String get suivezQuelquUnPourLui =>
      'Follow someone to suggest a place to them.';

  @override
  String suiviDe(Object texte) {
    return ': “$texte”';
  }

  @override
  String suiviParFirst(Object first) {
    return 'Followed by $first';
  }

  @override
  String suiviParFirstEtAutres(Object first, Object autres) {
    return 'Followed by $first and $autres others';
  }

  @override
  String suiviParValeurEtValeur2(Object valeur, Object valeur2) {
    return 'Followed by $valeur and $valeur2';
  }

  @override
  String get suivre => 'Follow';

  @override
  String get suivreEnRetour => 'Follow back';

  @override
  String get supprimer => 'Delete';

  @override
  String get supprimerCeBrouillon => 'Delete this draft?';

  @override
  String get supprimerCeBrouillonSeul => 'Delete this draft';

  @override
  String get supprimerCeCommentaire => 'Delete this comment?';

  @override
  String get supprimerCetInstant => 'Delete this Instant';

  @override
  String get supprimerCettePhoto => 'Delete this photo';

  @override
  String get supprimerCettePhotoQuestion => 'Delete this photo?';

  @override
  String get supprimerLaListe => 'Delete the list';

  @override
  String get supprimerLaPhoto => 'Delete the photo';

  @override
  String get supprimerLaTable => 'Delete the Table';

  @override
  String get supprimerMonCompte => 'Delete my account';

  @override
  String supprimerNom(Object nom) {
    return 'Delete “$nom”?';
  }

  @override
  String supprimerQuoi(Object quoi) {
    return 'Delete $quoi?';
  }

  @override
  String get supprimerSuite => 'Delete…';

  @override
  String get supprimerVotreCompte => 'Delete your account?';

  @override
  String get surLaCarte => 'On the map';

  @override
  String get surPlace => 'On site';

  @override
  String surValeurPersonnes(Object valeur) {
    return 'out of $valeur people';
  }

  @override
  String get surVotreProfilLOnglet =>
      'On your profile, the Lists tab sorts your restaurants the way you like.';

  @override
  String get tablCEstLeCarnet =>
      'Tabl is the notebook of your restaurant outings, with friends.';

  @override
  String get tables => 'Tables';

  @override
  String get tablEstPriveParDefaut =>
      'Tabl is private by default: you choose who sees what you post.';

  @override
  String get tablLesRangeEnRepas => 'Tabl sorts them into meals';

  @override
  String get tablNeLitQueLa =>
      'Tabl only reads the date and place of the photos you choose.';

  @override
  String get tablRangeVosPhotosEn =>
      'Tabl sorts your photos into meals, you check.';

  @override
  String tablReserveAuxPlusDe(int age) {
    return 'Tabl is only for people aged $age or older.';
  }

  @override
  String get tags => 'Tags';

  @override
  String get telQueLaListeEstRangee => 'The way the list is arranged';

  @override
  String get termine => 'Done';

  @override
  String get terminer => 'Finish';

  @override
  String terminerValeur(Object valeur) {
    return 'Finish · $valeur';
  }

  @override
  String get terrasse => 'Terrace';

  @override
  String get toi => 'You';

  @override
  String get toilettes => 'Restrooms';

  @override
  String get toilettesAdaptees => 'Accessible restrooms';

  @override
  String get toiMinuscule => 'you';

  @override
  String toiSonPseudo(Object sonPseudo) {
    return 'You & $sonPseudo';
  }

  @override
  String get tonMessage => 'Your message';

  @override
  String get tonMessageEstBienArrive =>
      'Your message has arrived: the whole team will read it.';

  @override
  String get tonProfilGardeUneTrace =>
      'Your profile keeps track of your food discoveries.';

  @override
  String get top => 'TOP';

  @override
  String get top3 => 'TOP 3';

  @override
  String get top3DuFil => 'Feed Top 3';

  @override
  String get top3Restaurants => 'Top 3 restaurants';

  @override
  String get top3Villes => 'Top 3 cities';

  @override
  String topPalier(Object palier) {
    return 'Top $palier%';
  }

  @override
  String totalInstants(Object total) {
    return '$total Instants';
  }

  @override
  String get touchez => 'Tap';

  @override
  String get touchezAbonnements => 'Tap following';

  @override
  String get touchezCeQueVousAvez => 'Tap what you saw.';

  @override
  String get touchezCeQuiVousConcerne => 'Tap what applies to you.';

  @override
  String get touchezEnUneSurLa =>
      'Tap one on the map, or see them all here, as a list.';

  @override
  String get touchezLaBoussole => 'Tap the compass';

  @override
  String get touchezLe => 'Tap it';

  @override
  String get touchezLeMarquePageD =>
      'Tap the bookmark on a post: the restaurant joins your saved places, in Explore.';

  @override
  String get touchezLEmoji => 'Tap the emoji';

  @override
  String get touchezMaCarte => 'Tap My map';

  @override
  String get touchezOuGlissezSurLes =>
      'Tap or slide across the stars. Everything is optional; their average makes the moment’s rating, never shown on the restaurant’s page.';

  @override
  String get toujoursEnBrouillonPubliezLe =>
      'Still a draft. Post it while the memory is fresh.';

  @override
  String get tous => 'All';

  @override
  String get tousLesRestaurants => 'All restaurants';

  @override
  String get tousLesUtilisateursDeTabl =>
      'All Tabl users will be able to see your moments shared with “Everyone” and follow you without a request. Pending requests will be accepted.';

  @override
  String get tousLesUtilisateursDeTablPeuvent =>
      'All Tabl users can see your moments and follow you.';

  @override
  String get tout => 'All';

  @override
  String get toutEffacer => 'Clear all';

  @override
  String get toutes => 'All';

  @override
  String toutesAnneesValeurValeur2(Object valeur, Object valeur2) {
    return 'All years $valeur · $valeur2';
  }

  @override
  String get toutesVosRelationsSontDeja =>
      'All your connections are already in this Table.';

  @override
  String get toutLeMonde => 'Everyone';

  @override
  String get toutLeMondeSauf => 'Everyone except…';

  @override
  String toutLeMondeSaufNbPersonnes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '$n person',
    );
    return 'Everyone except $_temp0';
  }

  @override
  String get toutLeMondeSeulementQuelques =>
      'Everyone, only a few people, or everyone except some.';

  @override
  String get toutPartDeCetteBarre =>
      'It all starts from this bar: the Feed, the map, + to post, your Tables and your profile.';

  @override
  String get toutPartDIci => 'It all starts here';

  @override
  String get tresBienNotes => 'Highly rated';

  @override
  String get triePar => 'Sorted by ';

  @override
  String get troisTempsEtRienSans =>
      'Three steps, and nothing without your consent.';

  @override
  String get tropDeTentativesRecentesReessayez =>
      'Too many recent attempts. Try again in a few minutes.';

  @override
  String get trouverDesPersonnes => 'Find people';

  @override
  String tuMeConseillesDAller(Object restaurant) {
    return 'Would you recommend going to $restaurant?';
  }

  @override
  String get typeBrunch => 'Brunch';

  @override
  String get typeBurger => 'Burgers';

  @override
  String get typeGrillades => 'Grill';

  @override
  String get typePoisson => 'Fish';

  @override
  String get typeSandwich => 'Sandwiches';

  @override
  String get typeVegetarien => 'Vegetarian';

  @override
  String get unBug => 'A bug';

  @override
  String get unBugUneIdeeUne => 'A bug, an idea, a question';

  @override
  String get unCompteBloqueNeVoit =>
      'A blocked account no longer sees your moments, and you no longer see theirs.';

  @override
  String get unCompteExisteDejaAvec =>
      'An account already exists with this address.';

  @override
  String get uneAdresseAGarder => 'A place to keep?';

  @override
  String get uneAdresseEnTete => 'A place in mind?';

  @override
  String get uneAstuce => 'A tip';

  @override
  String get uneAutrePhoto => 'Another photo?';

  @override
  String get uneCuisineLesAdressesOu =>
      'A cuisine, the places people come back to, the extended network…';

  @override
  String get uneDateConvientATout => 'One date works for everyone.';

  @override
  String get uneDemande => 'One request';

  @override
  String get uneErreurEstSurvenueReessayez =>
      'Something went wrong. Try again.';

  @override
  String get uneEtoileParRestaurantRangees =>
      'One star per restaurant, sorted by country: your sky grows with every meal.';

  @override
  String get uneFete => 'A party';

  @override
  String get uneFois => 'Once';

  @override
  String get uneIdee => 'An idea';

  @override
  String get unToucherPourAimer =>
      'Tap to like. Press and hold to pick another emoji.';

  @override
  String get unePersonne => 'Someone';

  @override
  String get unePhotoDuTelephone => 'A photo from your phone';

  @override
  String get unePhraseSuffitAExpliquer =>
      'One sentence is enough to explain the “it depends”';

  @override
  String get uneQuestionUnMotPour => 'A question, a word for the team';

  @override
  String get uneTable => 'A Table';

  @override
  String get uneVilleUnQuartierUne =>
      'A city, a neighborhood, a street, or a restaurant’s name.';

  @override
  String get unInstantDeVotreExperience =>
      'An instant of your experience — a few seconds, then it’s kept.';

  @override
  String get unLieuACorriger => 'A place to fix';

  @override
  String get unLieuAVousComme =>
      'A place of your own, like “My parents’ place”. Only its name appears on your memories: never an address or a location, and nobody else can find it.';

  @override
  String get unMomentOuUnCompte => 'A moment or an account that’s a problem';

  @override
  String get unMotDesNotesQui =>
      'A word, ratings, who was there: everything is optional.';

  @override
  String get unNouveauDrapeauSurVotre => 'A new flag on your cover';

  @override
  String get unPetitDejeunerEnCours => 'Breakfast underway? Share it with +';

  @override
  String get unRepasParCarteVerifiez =>
      'One meal per card. Check the restaurant, then add it; tap a photo to move it.';

  @override
  String get unSouciUneIdee => 'A problem, an idea?';

  @override
  String valeurConnaitCetteAdresse(Object valeur) {
    return '$valeur knows this place';
  }

  @override
  String valeurEtLast(Object valeur, Object last) {
    return '$valeur and $last';
  }

  @override
  String valeurEtValeur2ConnaissentCette(Object valeur, Object valeur2) {
    return '$valeur and $valeur2 know this place';
  }

  @override
  String valeurH(Object valeur) {
    return '$valeur h';
  }

  @override
  String valeurHValeur2H(Object valeur, Object valeur2) {
    return '$valeur h $valeur2';
  }

  @override
  String valeurMieuxNoteParmi(Object valeur, Object parmi) {
    return '$valeur highest rated $parmi.';
  }

  @override
  String valeurRepasRepasValeur2(Object tables, int repas, Object villes) {
    String _temp0 = intl.Intl.pluralLogic(
      repas,
      locale: localeName,
      other: '$repas meals',
      one: '$repas meal',
    );
    return '$tables · $_temp0 · $villes';
  }

  @override
  String valeurValeur2EtValeur3(Object valeur, Object valeur2, Object valeur3) {
    return '$valeur, $valeur2 and $valeur3';
  }

  @override
  String valeurValeur2EtValeur3Autres(Object valeur, Object valeur2, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return '$valeur, $valeur2 and $_temp0 know this place';
  }

  @override
  String get valider => 'Confirm';

  @override
  String get vegan => 'Vegan';

  @override
  String get vegetarien => 'Vegetarian';

  @override
  String get verifieTaBoiteMail => 'Check your inbox';

  @override
  String get verifiezLOrthographeDuPseudo =>
      'Check the spelling of the username.';

  @override
  String get verifiezVotreConnexion => 'Check your connection.';

  @override
  String get verteMate => 'Matte green';

  @override
  String get veutVousSuivre => 'Wants to follow you';

  @override
  String get ville => 'City';

  @override
  String get villeAixLaChapelle => 'Aachen';

  @override
  String get villeAlost => 'Aalst';

  @override
  String get villeAmsterdam => 'Amsterdam';

  @override
  String get villeAnvers => 'Antwerp';

  @override
  String get villeArlon => 'Arlon';

  @override
  String get villeAthenes => 'Athens';

  @override
  String get villeAudenarde => 'Oudenaarde';

  @override
  String get villeAuderghem => 'Auderghem';

  @override
  String get villeBale => 'Basel';

  @override
  String get villeBarcelone => 'Barcelona';

  @override
  String get villeBerchemSainteAgathe => 'Berchem-Sainte-Agathe';

  @override
  String get villeBerlin => 'Berlin';

  @override
  String get villeBologne => 'Bologna';

  @override
  String get villeBordeaux => 'Bordeaux';

  @override
  String get villeBruges => 'Bruges';

  @override
  String get villeBruxelles => 'Brussels';

  @override
  String get villeCologne => 'Cologne';

  @override
  String get villeCopenhague => 'Copenhagen';

  @override
  String get villeCourtrai => 'Kortrijk';

  @override
  String get villeCracovie => 'Krakow';

  @override
  String get villeDixmude => 'Diksmuide';

  @override
  String get villeDublin => 'Dublin';

  @override
  String get villeDunkerque => 'Dunkirk';

  @override
  String get villeEdimbourg => 'Edinburgh';

  @override
  String get villeFlorence => 'Florence';

  @override
  String get villeForest => 'Forest';

  @override
  String get villeFrancfort => 'Frankfurt';

  @override
  String get villeFurnes => 'Veurne';

  @override
  String get villeGand => 'Ghent';

  @override
  String get villeGenes => 'Genoa';

  @override
  String get villeGeneve => 'Geneva';

  @override
  String get villeGrammont => 'Geraardsbergen';

  @override
  String get villeHal => 'Halle';

  @override
  String get villeHambourg => 'Hamburg';

  @override
  String get villeIstanbul => 'Istanbul';

  @override
  String get villeIxelles => 'Ixelles';

  @override
  String get villeLaHaye => 'The Hague';

  @override
  String get villeLiege => 'Liège';

  @override
  String get villeLierre => 'Lier';

  @override
  String get villeLille => 'Lille';

  @override
  String get villeLisbonne => 'Lisbon';

  @override
  String get villeLondres => 'London';

  @override
  String get villeLouvain => 'Leuven';

  @override
  String get villeLuxembourg => 'Luxembourg';

  @override
  String get villeMalines => 'Mechelen';

  @override
  String get villeMarrakech => 'Marrakesh';

  @override
  String get villeMarseille => 'Marseille';

  @override
  String get villeMenin => 'Menen';

  @override
  String get villeMexico => 'Mexico City';

  @override
  String get villeMilan => 'Milan';

  @override
  String get villeMolenbeekSaintJean => 'Molenbeek-Saint-Jean';

  @override
  String get villeMons => 'Mons';

  @override
  String get villeMoscou => 'Moscow';

  @override
  String get villeMunich => 'Munich';

  @override
  String get villeNamur => 'Namur';

  @override
  String get villeNaples => 'Naples';

  @override
  String get villeNewYork => 'New York';

  @override
  String get villeNice => 'Nice';

  @override
  String get villeNivelles => 'Nivelles';

  @override
  String get villeOstende => 'Ostend';

  @override
  String get villePalerme => 'Palermo';

  @override
  String get villeParis => 'Paris';

  @override
  String get villePrague => 'Prague';

  @override
  String villeProposeParProposePar(Object ville, Object proposePar) {
    return '$ville · Proposed by $proposePar';
  }

  @override
  String get villeQuartierAdresse => 'City, neighborhood, address';

  @override
  String get villeRenaix => 'Ronse';

  @override
  String villeRepasRepas(Object ville, int repas) {
    String _temp0 = intl.Intl.pluralLogic(
      repas,
      locale: localeName,
      other: '$repas meals',
      one: '$repas meal',
    );
    return '$ville · $_temp0';
  }

  @override
  String get villeRome => 'Rome';

  @override
  String get villeSaintGilles => 'Saint-Gilles';

  @override
  String get villeSaintJosseTenNoode => 'Saint-Josse-ten-Noode';

  @override
  String get villeSaintTrond => 'Sint-Truiden';

  @override
  String get villeSchaerbeek => 'Schaerbeek';

  @override
  String get villeSeville => 'Seville';

  @override
  String get villeStockholm => 'Stockholm';

  @override
  String get villeStrasbourg => 'Strasbourg';

  @override
  String get villeTermonde => 'Dendermonde';

  @override
  String get villeTirlemont => 'Tienen';

  @override
  String get villeTokyo => 'Tokyo';

  @override
  String get villeTongres => 'Tongeren';

  @override
  String get villeTournai => 'Tournai';

  @override
  String get villeTreves => 'Trier';

  @override
  String get villeTurin => 'Turin';

  @override
  String get villeUccle => 'Uccle';

  @override
  String get villeVarsovie => 'Warsaw';

  @override
  String get villeVenise => 'Venice';

  @override
  String get villeVerone => 'Verona';

  @override
  String get villeVienne => 'Vienna';

  @override
  String get villeVilvorde => 'Vilvoorde';

  @override
  String get villeWatermaelBoitsfort => 'Watermael-Boitsfort';

  @override
  String get villeWoluweSaintLambert => 'Woluwe-Saint-Lambert';

  @override
  String get villeWoluweSaintPierre => 'Woluwe-Saint-Pierre';

  @override
  String get villeYpres => 'Ypres';

  @override
  String get villeZurich => 'Zurich';

  @override
  String get vinBio => 'Organic wine';

  @override
  String get vinNature => 'Natural wine';

  @override
  String get vins => 'Wines';

  @override
  String get visibleSurVotreProfilJamais =>
      'Visible on your profile, never in the Feed.';

  @override
  String get visite => 'visit';

  @override
  String get visites => 'Visits';

  @override
  String get visitesMajuscule => 'VISITS';

  @override
  String get visitesMinuscule => 'visits';

  @override
  String get voir => 'See';

  @override
  String get voirDAutresInfos => 'See more info';

  @override
  String get voirLaFiche => 'See the page';

  @override
  String get voirLaPhotoDeProfil => 'See the profile photo';

  @override
  String get voirLaPublication => 'See the post';

  @override
  String get voirLaRecette => 'See the recipe';

  @override
  String get voirLaReponse => 'See the reply';

  @override
  String get voirLeCommentaire => 'See the comment';

  @override
  String voirLeProfilDePseudo(Object pseudo) {
    return 'See $pseudo’s profile';
  }

  @override
  String get voirLeRestaurant => 'See the restaurant';

  @override
  String get voirLesAdresses => 'See places';

  @override
  String voirLesNCuisines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'See all $n cuisines',
      one: 'See the cuisine',
    );
    return '$_temp0';
  }

  @override
  String voirLesNombre(Object nombre) {
    return 'See all $nombre';
  }

  @override
  String voirLesNombreCommentaires(Object nombre) {
    return 'See the $nombre comments';
  }

  @override
  String voirLesNombreReponses(Object nombre) {
    return 'See the $nombre replies';
  }

  @override
  String get voirLesNotes => 'See ratings';

  @override
  String voirLesNVilles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'See all $n cities',
      one: 'See the city',
    );
    return '$_temp0';
  }

  @override
  String voirLesVignettesNombrePhotos(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'See the $n photos of this moment',
      one: 'See the photo of this moment',
    );
    return '$_temp0';
  }

  @override
  String get voirLExperience => 'See the experience';

  @override
  String get voirMaConstellation => 'See my Constellation';

  @override
  String get voirMesSouvenirs => 'See my memories';

  @override
  String get voirMesVilles => 'See my cities';

  @override
  String get voirMoins => 'See less';

  @override
  String get voirSesAdresses => 'See their places';

  @override
  String get voirLaPhotoEnGrand => 'View photo full size';

  @override
  String get voirSesAvis => 'See reviews';

  @override
  String get voirSurLaCarte => 'See on the map';

  @override
  String voirSurLibelle(Object libelle) {
    return 'See on $libelle';
  }

  @override
  String voirValeur(Object valeur) {
    return 'See $valeur';
  }

  @override
  String get vosAbonnements => 'PEOPLE YOU FOLLOW';

  @override
  String get vosAbonnementsMajuscule => 'The people you follow';

  @override
  String get vosAbonnesEtAbonnements =>
      'Your followers and the people you follow';

  @override
  String get vosAdressesDansLeCiel => 'Your places, in the sky';

  @override
  String get vosAdressesEnListes => 'Your places, in lists';

  @override
  String get vosAdressesYSontDeja =>
      'Your places are already there, on the map.';

  @override
  String get vosChiffres => 'Your numbers';

  @override
  String get vosDisponibilites => 'Your availability';

  @override
  String get vosMeilleuresAdressesVosVilles =>
      'Your best places, your cities, your countries. Change its style in ⋯.';

  @override
  String get vosMomentsADeux => 'Your moments together';

  @override
  String get vosMomentsSeRangerontIci =>
      'Your moments will be kept here, like in an album.';

  @override
  String get vosNotes => 'Your ratings';

  @override
  String get vosPhotos => 'Your photos';

  @override
  String get vosPremiersPasSontFaits => 'You’ve completed your first steps';

  @override
  String get vosProchesNOntEncore =>
      'People close to you haven’t shared any places yet.';

  @override
  String get vosRepasDAvant => 'Your past meals';

  @override
  String get vosRepasDAvantTabl => 'Your meals from before Tabl';

  @override
  String get vosRepasPassesSeRangent =>
      'Your past meals are filed by date on your profile, never in the Feed.';

  @override
  String get vosRestaurantsEntreVous => 'Your restaurants, among yourselves.';

  @override
  String get vosSouvenirsAjoutesSontConserves =>
      'Your added memories are kept; the other meals will be dropped.';

  @override
  String get vosSouvenirsApparaitrontIciA =>
      'Your memories will appear here, in their place on the map.';

  @override
  String get vosSouvenirsApparaitrontIciUne =>
      'Your memories will appear here, one star per restaurant.';

  @override
  String get vosSouvenirsOntTrouveLeur =>
      'Your memories have found their place.';

  @override
  String get vosSouvenirsVosMomentsEt =>
      'Your memories, your moments and their photos, your followers, the people you follow, your comments and your reactions will disappear with it. This cannot be undone.';

  @override
  String get vosTables => 'Your Tables';

  @override
  String get votreBilanPrive => 'Your summary · private';

  @override
  String get votreChoix => 'Your choice';

  @override
  String get votreCiel => 'Your sky';

  @override
  String get votreCommentaire => 'Your comment…';

  @override
  String get votreCompteAEteSupprime => 'Your account has been deleted.';

  @override
  String get votreConstellation => 'Your Constellation';

  @override
  String get votreCouverture => 'Your cover';

  @override
  String get votreCouvertureAPrisVie => 'Your cover has come to life';

  @override
  String get votreHistoireCommenceIci => 'Your story starts here.';

  @override
  String get votreMessage => 'Your message';

  @override
  String votreMomentChez(Object chez) {
    return 'Your moment $chez';
  }

  @override
  String get votreMomentEstGardeSur => 'Your moment is kept on this phone.';

  @override
  String get votreMomentSeraEnvoyeDes =>
      'Your moment will be sent as soon as possible.';

  @override
  String get votreMomentVousAttend => 'Your moment is waiting for you';

  @override
  String get votreNomEstRetireDe =>
      'Your name has been removed from this place.';

  @override
  String get votreNote => 'Your rating';

  @override
  String get votrePosition => 'Your location';

  @override
  String get votrePremier => 'Your first';

  @override
  String get votrePremierMomentSePublie => 'Your first moment is posted with +';

  @override
  String get votreProchainRepas => 'Your next meal';

  @override
  String get votreProfilEstPriveTout =>
      'Your profile is private: “Everyone” means your followers.';

  @override
  String votreQuestionPartAChoisis(Object choisisNombre) {
    return 'Your question is on its way to $choisisNombre people. Their answers will stay private.';
  }

  @override
  String votreQuestionPartAPseudo(Object pseudo) {
    return 'Your question is on its way to $pseudo. Their answer will stay private.';
  }

  @override
  String get votreReaction => 'Your reaction';

  @override
  String votreReactionMien(Object mien) {
    return 'Your reaction: $mien';
  }

  @override
  String get votreReponse => 'Your reply…';

  @override
  String get votreRestaurant => 'Your restaurant';

  @override
  String get votreSessionAPrisFin => 'Your session has ended. Log in again.';

  @override
  String get votreTagEstRetire => 'Your tag has been removed.';

  @override
  String get votreTop3EstComplet => 'Your Top 3 is complete';

  @override
  String get votreTop3VousAttend => 'Your Top 3 is waiting for you';

  @override
  String get vous => 'You';

  @override
  String get vousAvezAime => 'You liked this';

  @override
  String get vousAvezAtteintLeMaximum =>
      'You’ve reached the maximum number of Instants for this experience.';

  @override
  String get vousAvezDitNon => 'You said no';

  @override
  String get vousChoisissezDesPhotos => 'You choose photos';

  @override
  String get vousConfirmez => 'You confirm';

  @override
  String vousDemandeVotreAvisOu(Object ou) {
    return ' is asking your opinion$ou';
  }

  @override
  String get vousEtesAJour => 'You’re all caught up.';

  @override
  String get vousEtesPartant => 'You’re in';

  @override
  String get vousEtiezAvecQui => 'Who were you with?';

  @override
  String vousEtNbAutresAvezAime(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n others',
      one: '$n other',
    );
    return 'You and $_temp0 liked this';
  }

  @override
  String get vousLesConnaissezPeutEtre => 'You might know them';

  @override
  String get vousMinuscule => 'you';

  @override
  String get vousNAurezPlusAcces =>
      'You will no longer have access to this Table. Your memories already shared there stay.';

  @override
  String get vousNeSuivezPersonne => 'You don’t follow anyone';

  @override
  String get vousNEtesEncoreAlle => 'You haven’t been anywhere here yet';

  @override
  String get vousNEtesPasD => 'You disagree';

  @override
  String vousProposeDAllerOu(Object ou, Object valeur) {
    return ' suggests meeting$ou$valeur';
  }

  @override
  String get vousSuit => 'Follows you';

  @override
  String get vousSuitDesormais => ' now follows you.';

  @override
  String get vousVerifiez => 'You check';

  @override
  String get vousVousSuivez => 'You follow each other';

  @override
  String get vousYEtesAlle => 'You’ve been there';

  @override
  String vousYEtesAlleFois(Object fois) {
    return 'You’ve been there $fois times';
  }

  @override
  String get vousYEtesAlleUne => 'You’ve been there once';

  @override
  String get vousYEtiezComment => 'What kind of visit was it?';

  @override
  String get vousYRetournez => 'You go back there';

  @override
  String get vu => 'seen';

  @override
  String get vuSurPlace => 'Seen on site';

  @override
  String get vuSurTikTok => 'Seen on TikTok?';
}
