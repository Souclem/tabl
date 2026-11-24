import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/apparence/apparence.dart';
import 'tokens.dart';

/// Assemble les tokens en un thème Flutter.
///
/// Les composants Material (boutons, champs, dialogues, feuilles, messages,
/// interrupteurs…) prennent ici l'allure de la charte : un écran n'a pas à
/// les habiller, et changer la charte ([TablCharte]) les change tous.
abstract final class TablTheme {
  static final ThemeData _charte = _construire(TablCouleurs.charte);
  static final ThemeData _nuit = _construire(TablCouleurs.nuit);

  /// Le thème de l'app. Le même objet à chaque appel.
  static ThemeData charte() => _charte;

  /// La décoration d'un champ sans cadre ni fond, posé dans une capsule
  /// qui l'habille déjà (recherche, commentaire, légende) : neutralise le
  /// cadre et le fond que le thème donne à tous les champs. `border` seul
  /// ne suffit pas, le thème remplirait les autres états.
  static InputDecoration champNu({
    String? indication,
    TextStyle? styleIndication,
    EdgeInsetsGeometry marge = EdgeInsets.zero,
  }) => InputDecoration(
    isCollapsed: true,
    filled: false,
    hintText: indication,
    hintStyle: styleIndication,
    contentPadding: marge,
    counterText: '',
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
  );

  /// Le thème de ce qui est posé sur une photo (voir `TablNuit`).
  static ThemeData nuit() => _nuit;

  /// Le mode du `MaterialApp`, d'après le réglage Apparence : le jour
  /// ([charte]), la nuit ([nuit]), ou comme le téléphone.
  static ThemeMode mode(Apparence apparence) => switch (apparence) {
    Apparence.automatique => ThemeMode.system,
    Apparence.clair => ThemeMode.light,
    Apparence.sombre => ThemeMode.dark,
  };

  static ThemeData _construire(TablCouleurs c) {
    final luminosite = c.estSombre ? Brightness.dark : Brightness.light;
    final schema = ColorScheme(
      brightness: luminosite,
      primary: c.accent,
      onPrimary: c.surAccent,
      primaryContainer: c.accent,
      onPrimaryContainer: c.surAccent,
      secondary: c.accentTexte,
      onSecondary: c.surAccent,
      tertiary: c.accentTexte,
      onTertiary: c.surAccent,
      error: c.erreur,
      onError: c.surTexte,
      surface: c.plein,
      onSurface: c.texte,
      onSurfaceVariant: c.texteDetail,
      surfaceDim: c.fond,
      surfaceBright: c.plein,
      surfaceContainerLowest: c.plein,
      surfaceContainerLow: c.plein,
      surfaceContainer: c.plein,
      surfaceContainerHigh: c.plein,
      surfaceContainerHighest: c.pleinBas,
      outline: c.trait,
      outlineVariant: c.bordFin,
      inverseSurface: c.texte,
      onInverseSurface: c.surTexte,
      inversePrimary: c.accentTexte,
      shadow: c.matiere.ombre,
      scrim: const Color(0x66000000),
      surfaceTint: Colors.transparent,
    );
    final stade = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
    );
    final arrondiM = BorderRadius.circular(TablTokens.arrondiM);
    final base = ThemeData(
      useMaterial3: true,
      brightness: luminosite,
      colorScheme: schema,
      fontFamily: TablTokens.police,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.bordFin,
    );

    OutlineInputBorder bordChamp(Color couleur, double epaisseur) =>
        OutlineInputBorder(
          borderRadius: arrondiM,
          borderSide: BorderSide(color: couleur, width: epaisseur),
        );

    return base.copyWith(
      scaffoldBackgroundColor: c.fond,
      canvasColor: c.fond,
      dividerColor: c.bordFin,
      extensions: [c],
      textTheme: base.textTheme.copyWith(
        headlineLarge: c.titreAccueil,
        headlineMedium: c.titreEcran,
        headlineSmall: c.titreEcran,
        titleLarge: c.titreFeuille,
        titleMedium: c.nom,
        titleSmall: c.pastille,
        bodyLarge: c.corps.copyWith(fontSize: 16),
        bodyMedium: c.corps,
        bodySmall: c.detail,
        labelLarge: c.bouton,
        labelMedium: c.pastille,
        labelSmall: c.rubrique,
      ),
      iconTheme: IconThemeData(color: c.texte, size: 22),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: luminosite,
        primaryColor: c.accentTexte,
        scaffoldBackgroundColor: c.fond,
        barBackgroundColor: c.plein,
        textTheme: CupertinoTextThemeData(
          textStyle: c.corps,
          pickerTextStyle: c.corps.copyWith(fontSize: 20),
          dateTimePickerTextStyle: c.corps.copyWith(fontSize: 20),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.fond,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.texte,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: c.titreFeuille,
        iconTheme: IconThemeData(color: c.texte, size: 22),
      ),
      dividerTheme: DividerThemeData(color: c.bordFin, thickness: 1, space: 1),

      // --- Boutons : le bouton principal en accent, les autres sobres ---
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(128, TablTokens.hauteurBouton),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 22),
          ),
          shape: WidgetStatePropertyAll(stade),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: const WidgetStatePropertyAll(TablTokens.bouton),
          backgroundColor: WidgetStateProperty.resolveWith(
            (e) => e.contains(WidgetState.disabled)
                ? c.accent.withValues(alpha: 0.4)
                : e.contains(WidgetState.pressed)
                ? c.accentPresse
                : c.accent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (e) => e.contains(WidgetState.disabled)
                ? c.surAccent.withValues(alpha: 0.7)
                : c.surAccent,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(128, TablTokens.hauteurBouton),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 22),
          ),
          shape: WidgetStatePropertyAll(stade),
          textStyle: const WidgetStatePropertyAll(TablTokens.bouton),
          backgroundColor: WidgetStatePropertyAll(c.plein),
          foregroundColor: WidgetStateProperty.resolveWith(
            (e) => e.contains(WidgetState.disabled) ? c.texteEteint : c.texte,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.bord)),
          overlayColor: WidgetStatePropertyAll(c.bordFin),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(44, TablTokens.tailleRond),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12),
          ),
          shape: WidgetStatePropertyAll(stade),
          textStyle: WidgetStatePropertyAll(
            TablTokens.bouton.copyWith(fontSize: 15),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (e) => e.contains(WidgetState.disabled)
                ? c.texteEteint
                : c.accentTexte,
          ),
          overlayColor: WidgetStatePropertyAll(c.bordFin),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size.square(TablTokens.tailleRond),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (e) => e.contains(WidgetState.disabled) ? c.texteEteint : c.texte,
          ),
          overlayColor: WidgetStatePropertyAll(c.bordFin),
        ),
      ),

      // --- Champs : une surface pleine, bordée de `trait` ---------------
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.plein,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TablTokens.espaceM,
          vertical: 15,
        ),
        hintStyle: c.corps.copyWith(fontSize: 16, color: c.texteIndication),
        labelStyle: c.corps.copyWith(color: c.texteDetail),
        floatingLabelStyle: c.detail.copyWith(color: c.texteDoux),
        helperStyle: c.petit,
        errorStyle: c.petit.copyWith(color: c.erreur),
        prefixIconColor: c.texteDetail,
        suffixIconColor: c.texteDetail,
        counterStyle: c.petit,
        border: bordChamp(c.trait, 1),
        enabledBorder: bordChamp(c.trait, 1),
        focusedBorder: bordChamp(c.accentTexte, 1.5),
        errorBorder: bordChamp(c.erreur, 1.5),
        focusedErrorBorder: bordChamp(c.erreur, 1.5),
        disabledBorder: bordChamp(c.bordFin, 1),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accentTexte,
        selectionColor: c.accentTexte.withValues(alpha: 0.25),
        selectionHandleColor: c.accentTexte,
      ),

      // --- Ce qui se pose par-dessus : feuilles, dialogues, menus -------
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.plein,
        modalBackgroundColor: c.plein,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        dragHandleColor: c.texteEteint,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TablTokens.arrondiPhoto),
          ),
        ),
        modalBarrierColor: const Color(0x66000000),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.plein,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        ),
        titleTextStyle: c.titreFeuille,
        contentTextStyle: c.corps.copyWith(color: c.texteDoux),
        barrierColor: const Color(0x66000000),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.plein,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: c.matiere.ombre.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: arrondiM,
          side: BorderSide(color: c.bord),
        ),
        textStyle: c.corps,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.texte,
        contentTextStyle: c.corps.copyWith(color: c.surTexte),
        actionTextColor: c.estSombre ? c.accent : c.teinte.nuitTexte,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(
          TablTokens.espaceM,
          0,
          TablTokens.espaceM,
          TablTokens.espaceM,
        ),
        shape: RoundedRectangleBorder(borderRadius: arrondiM),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.texte,
          borderRadius: BorderRadius.circular(TablTokens.arrondiS),
        ),
        textStyle: c.detail.copyWith(color: c.surTexte),
      ),

      // --- Choix ----------------------------------------------------------
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(TablSurPhoto.ivoire),
        trackColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.accent : c.bordFort,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(null),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: BorderSide(color: c.texteIndication, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.texte : null,
        ),
        checkColor: WidgetStatePropertyAll(c.surTexte),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.texte : c.texteIndication,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.bordFin,
        selectedColor: c.texte,
        side: BorderSide(color: c.bordFort, width: 0.5),
        shape: stade,
        labelStyle: c.pastille,
        secondaryLabelStyle: c.pastille.copyWith(color: c.surTexte),
        checkmarkColor: c.surTexte,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.bordFort,
        thumbColor: TablSurPhoto.ivoire,
        overlayColor: Colors.transparent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.texteDetail,
        linearTrackColor: c.bordFin,
        circularTrackColor: Colors.transparent,
        refreshBackgroundColor: c.plein,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.texteDoux,
        textColor: c.texte,
        titleTextStyle: c.corps,
        subtitleTextStyle: c.detail,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TablTokens.espaceM,
        ),
        minVerticalPadding: 10,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.texte,
        unselectedLabelColor: c.texteDetail,
        labelStyle: c.pastille.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: c.pastille,
        indicatorColor: c.accentTexte,
        dividerColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.plein,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.plein,
        headerForegroundColor: c.texte,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        ),
        todayForegroundColor: WidgetStatePropertyAll(c.accentTexte),
        todayBorder: BorderSide(color: c.accentTexte),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.surTexte : c.texte,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.texte : null,
        ),
      ),
    );
  }
}
