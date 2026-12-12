import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

const bosque = Color(0xff163e35);
const pino = Color(0xff24584a);
const ladera = Color(0xff467968);
const cumbre = Color(0xff739383);
const arcilla = Color(0xff9e452d);
const crema = Color(0xfffaf6ed);
const oro = Color(0xffe9c483);
const tinta = Color(0xff232e29);
const noche = Color(0xff15221e);

ThemeData crearTema(Brightness brillo) {
  final oscuro = brillo == Brightness.dark;
  final colores = ColorScheme.fromSeed(seedColor: bosque, brightness: brillo)
      .copyWith(
        primary: oscuro ? const Color(0xfff7ad90) : arcilla,
        onPrimary: oscuro ? const Color(0xff462015) : Colors.white,
        secondary: oscuro ? const Color(0xffa4d8b9) : pino,
        secondaryContainer: oscuro
            ? const Color(0xff304e40)
            : const Color(0xffdce9dc),
        onSecondaryContainer: oscuro ? const Color(0xffd1eedc) : bosque,
        tertiary: oscuro ? oro : const Color(0xff78571c),
        surface: oscuro ? noche : crema,
        surfaceContainerLow: oscuro
            ? const Color(0xff20312a)
            : const Color(0xfffffcf6),
        onSurface: oscuro ? crema : tinta,
        onSurfaceVariant: oscuro
            ? const Color(0xffb8c7bb)
            : const Color(0xff536159),
        outlineVariant: oscuro
            ? const Color(0xff41534b)
            : const Color(0xffd6d9cc),
      );
  final cuerpo = GoogleFonts.dmSans(color: colores.onSurface);
  final etiqueta = GoogleFonts.dmSans(
    color: colores.onSurface,
    fontWeight: FontWeight.w500,
  );
  final titulo = GoogleFonts.outfit(
    color: colores.onSurface,
    fontWeight: FontWeight.w700,
  );
  final base = ThemeData(
    colorScheme: colores,
    useMaterial3: true,
    fontFamily: cuerpo.fontFamily,
  );
  final textos = base.textTheme.copyWith(
    headlineSmall: titulo.copyWith(fontSize: 26, height: 1.14),
    headlineMedium: titulo.copyWith(fontSize: 34, height: 1.08),
    displayMedium: titulo.copyWith(fontSize: 48, height: 1.08),
    titleLarge: titulo.copyWith(fontSize: 23),
    titleMedium: etiqueta.copyWith(fontSize: 17),
    labelLarge: etiqueta.copyWith(fontSize: 15),
    labelMedium: etiqueta.copyWith(fontSize: 14),
    labelSmall: etiqueta.copyWith(fontSize: 14),
    bodySmall: cuerpo.copyWith(fontSize: 14),
  );
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: BorderSide(color: colores.outlineVariant),
  );
  return base.copyWith(
    textTheme: textos,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: colores.surface,
    appBarTheme: AppBarThemeData(
      backgroundColor: colores.surface,
      foregroundColor: colores.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textos.titleLarge!.copyWith(color: colores.onSurface),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colores.surfaceContainerLow,
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(
        borderSide: BorderSide(color: colores.primary, width: 2),
      ),
    ),
    cardTheme: CardThemeData(
      color: colores.surfaceContainerLow,
      margin: EdgeInsets.zero,
      elevation: 1.5,
      surfaceTintColor: Colors.transparent,
      shadowColor: colores.shadow.withValues(alpha: oscuro ? .24 : .10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colores.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        textStyle: textos.labelLarge,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colores.surfaceContainerLow,
      indicatorColor: colores.secondaryContainer,
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(
        etiqueta.copyWith(fontSize: 14, color: colores.onSurface),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}
