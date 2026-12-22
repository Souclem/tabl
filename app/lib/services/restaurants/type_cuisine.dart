import '../../l10n/textes.dart';

/// Les types de restaurants des listes toutes faites (« Italien »,
/// « Brasserie », « Café »…), plus fins que les familles du filtre de
/// l'Explorer.
enum TypeCuisine {
  italien({'Italian', 'Sicilian'}),
  pizza({'Pizzeria', 'Pizza Place'}),
  brasserie({'Brasserie', 'Bistro', 'Gastropub', 'Diner', 'Comfort Food'}),
  belge({'Belgian'}),
  friterie({'Friterie', 'Fish and Chips Shop', 'Poutine Place'}),
  francais({
    'French',
    'Basque',
    'Modern European',
    'Fine Dining',
    'Molecular Gastronomy',
    'Farm to Table',
  }),
  japonais({
    'Japanese',
    'Sushi',
    'Ramen',
    'Soba',
    'Udon',
    'Izakaya',
    'Teppanyaki',
    'Yakitori',
  }),
  asiatique({
    'Asian',
    'Chinese',
    'Cantonese',
    'Shanghainese',
    'Szechuan',
    'Taiwanese',
    'Tibetan',
    'Mongolian',
    'Dim Sum',
    'Dumpling',
    'Hot Pot',
    'Noodle',
    'Thai',
    'Vietnamese',
    'Korean',
    'Cambodian',
    'Burmese',
    'Lao',
    'Malaysian',
    'Singaporean',
    'Indonesian',
    'Filipino',
    'Indian',
    'Pakistani',
    'Bangladeshi',
    'Nepalese',
    'Sri Lankan',
    'Poke',
    'Hawaiian',
  }),
  oriental({
    'Middle Eastern',
    'Lebanese',
    'Syrian',
    'Turkish',
    'Moroccan',
    'Tunisian',
    'Algerian',
    'Egyptian',
    'Israeli',
    'Iranian',
    'Persian',
    'Afghan',
    'Yemeni',
    'Kebab',
    'Doner',
    'Falafel',
    'Halal',
  }),
  mediterraneen({'Mediterranean', 'Greek'}),
  tapas({'Tapas', 'Spanish', 'Portuguese'}),
  poisson({'Seafood', 'Oyster Bar', 'Raw Bar'}),
  mexicain({
    'Mexican',
    'Tex-Mex',
    'Taco',
    'Burrito',
    'Latin American',
    'Empanada',
    'Arepa',
  }),
  burger({
    'Burger Joint',
    'American',
    'New American',
    'Fast Food',
    'Hot Dog Joint',
    'Fried Chicken Joint',
    'Chicken Joint',
    'Wings Joint',
  }),
  grillades({
    'BBQ Joint',
    'Steakhouse',
    'Churrascaria',
    'Bar & Grill',
    'Argentinian',
  }),
  vegetarien({'Vegan and Vegetarian', 'Salad', 'Health Food'}),
  sandwich({
    'Sandwich Spot',
    'Sandwich Place',
    'Cheesesteak Spot',
    'Snack Place',
    'Bagel Shop',
    'Deli',
    'Delicatessen',
  }),
  cafe({
    'Café',
    'Coffee Shop',
    'Coffee Roaster',
    'Cafeteria',
    'Tea Room',
    'Chocolate Café',
  }),
  brunch({'Breakfast Spot', 'Brunch Spot', 'Pancake House'}),
  boulangerie({'Bakery', 'Pretzel Shop'}),
  patisserie({
    'Pastry Shop',
    'Cake Shop',
    'Cupcake Shop',
    'Pie Shop',
    'Donut Shop',
    'Dessert Shop',
    'Waffle Shop',
    'Creperie',
    'Ice Cream Parlor',
    'Ice Cream Shop',
    'Gelato Shop',
    'Frozen Yogurt Shop',
    'Shaved Ice Shop',
    'Chocolate Store',
    'Candy Store',
  }),
  barAVin({'Wine Bar', 'Winery'}),
  bar({
    'Bar',
    'Cocktail Bar',
    'Lounge',
    'Rooftop Bar',
    'Beach Bar',
    'Tiki Bar',
    'Whisky Bar',
    'Dive Bar',
    'Piano Bar',
    'Gay Bar',
    'Karaoke Bar',
    'Hookah Bar',
    'Speakeasy',
    'Supper Club',
    'Night Club',
    'Distillery',
    'Jazz and Blues Venue',
  }),
  pub({'Pub', 'Irish Pub', 'Beer Bar', 'Beer Garden', 'Brewery', 'Sports Bar'});

  const TypeCuisine(this._categories);

  /// Les catégories de l'annuaire (en anglais), sans « Restaurant » au
  /// bout.
  final Set<String> _categories;

  String get libelle => switch (this) {
    italien => tr.categorieItalianRestaurant,
    pizza => tr.categoriePizzeria,
    brasserie => tr.categorieBrasserie,
    belge => tr.categorieBelgianRestaurant,
    friterie => tr.categorieFriterie,
    francais => tr.categorieFrenchRestaurant,
    japonais => tr.categorieJapaneseRestaurant,
    asiatique => tr.categorieAsianRestaurant,
    oriental => tr.categorieMiddleEasternRestaurant,
    mediterraneen => tr.categorieMediterraneanRestaurant,
    tapas => tr.categorieTapasRestaurant,
    poisson => tr.typePoisson,
    mexicain => tr.categorieMexicanRestaurant,
    burger => tr.typeBurger,
    grillades => tr.typeGrillades,
    vegetarien => tr.typeVegetarien,
    sandwich => tr.typeSandwich,
    cafe => tr.categorieCafe,
    brunch => tr.typeBrunch,
    boulangerie => tr.categorieBakery,
    patisserie => tr.categoriePastryShop,
    barAVin => tr.categorieWineBar,
    bar => tr.categorieBar,
    pub => tr.categoriePub,
  };
}

/// Le type d'un restaurant : celui de sa première catégorie qui en a un
/// (l'annuaire met la principale en tête). `null` : aucun ne lui va (un
/// simple « Restaurant »), il n'est alors que dans la liste de sa ville.
TypeCuisine? typeDeCuisine(Iterable<String> categories) {
  for (final categorie in categories) {
    final nom = categorie.endsWith(' Restaurant')
        ? categorie.substring(0, categorie.length - ' Restaurant'.length)
        : categorie;
    final type = _parCategorie[nom];
    if (type != null) return type;
  }
  return null;
}

final Map<String, TypeCuisine> _parCategorie = {
  for (final t in TypeCuisine.values)
    for (final c in t._categories) c: t,
};
