import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_state.dart';
import 'db/db_service.dart';
import 'screens/auth.dart';
import 'screens/shell.dart';
import 'services/notification_service.dart';
import 'firebase_options.dart';

// ==========================================================
// SYNCPACE COLOR PALETTE
// ==========================================================

const Color syncMint = Color(0xFFA8DCC5);
const Color syncMintDark = Color(0xFF65B99A);
const Color syncCream = Color(0xFFFFF9F0);
const Color syncCoral = Color(0xFFED806B);
const Color syncSoftPink = Color(0xFFFFE3DC);
const Color syncLavender = Color(0xFF8B9ACB);

const Color syncDarkBackground = Color(0xFF202B27);
const Color syncDarkSurface = Color(0xFF2B3832);

// ==========================================================
// FIREBASE BACKGROUND MESSAGE HANDLER
// ==========================================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

// ==========================================================
// MAIN
// ==========================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register Firebase background message handler.
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  // Initialize Couchbase Lite Enterprise.
  await DbService.init();

  // Initialize local notifications and messaging.
  await NotificationService.instance.init();

  // Restore the saved user session and preferences.
  await appState.restore();

  // Launch SyncPace.
  runApp(const SyncPaceApp());
}

// ==========================================================
// SYNCPACE APPLICATION
// ==========================================================

class SyncPaceApp extends StatelessWidget {
  const SyncPaceApp({super.key});

  // --------------------------------------------------------
  // LIGHT THEME
  // --------------------------------------------------------

  ThemeData _lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: syncMintDark,
      brightness: Brightness.light,
    ).copyWith(
      primary: syncMintDark,
      onPrimary: Colors.white,
      secondary: syncCoral,
      onSecondary: Colors.white,
      tertiary: syncLavender,
      surface: syncCream,
      onSurface: const Color(0xFF303336),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: syncMint,

      // APP BAR
      appBarTheme: const AppBarTheme(
        backgroundColor: syncMint,
        foregroundColor: Color(0xFF303336),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Color(0xFF303336),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      // CARDS
      cardColor: syncCream,
      cardTheme: CardThemeData(
        color: syncCream,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.07),
        margin: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // BUTTONS
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: syncCoral,
          foregroundColor: Colors.white,
          disabledBackgroundColor: syncCoral.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: syncMintDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: syncMintDark,
          side: const BorderSide(color: syncMintDark),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: syncMintDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // TEXT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: syncCream,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: syncMintDark.withValues(alpha: 0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: syncMintDark,
            width: 1.8,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: syncCoral),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: syncCoral,
            width: 1.8,
          ),
        ),
      ),

      // CHIPS
      chipTheme: ChipThemeData(
        backgroundColor: syncCream,
        selectedColor: syncMint,
        disabledColor: syncMint.withValues(alpha: 0.3),
        side: BorderSide(
          color: syncMintDark.withValues(alpha: 0.3),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ),

      // NAVIGATION
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: syncCream,
        indicatorColor: syncMint,
        elevation: 0,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) {
            return TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.bold
                  : FontWeight.normal,
            );
          },
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: syncCream,
        selectedItemColor: syncMintDark,
        unselectedItemColor: Colors.black54,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // DIALOGS
      dialogTheme: DialogThemeData(
        backgroundColor: syncCream,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),

      // SLIDERS
      sliderTheme: const SliderThemeData(
        activeTrackColor: syncCoral,
        thumbColor: syncCoral,
        inactiveTrackColor: syncMint,
        overlayColor: Color(0x33ED806B),
      ),

      // PROGRESS INDICATORS
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: syncMintDark,
        linearTrackColor: syncMint,
      ),

      // SNACKBARS
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF303336),
        contentTextStyle: const TextStyle(
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      // DIVIDERS
      dividerTheme: DividerThemeData(
        color: syncMintDark.withValues(alpha: 0.2),
        thickness: 1,
        space: 1,
      ),
    );
  }

  // --------------------------------------------------------
  // DARK THEME
  // --------------------------------------------------------

  ThemeData _darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: syncMintDark,
      brightness: Brightness.dark,
    ).copyWith(
      primary: syncMint,
      onPrimary: const Color(0xFF20342B),
      secondary: syncCoral,
      onSecondary: Colors.white,
      tertiary: syncLavender,
      surface: syncDarkSurface,
      onSurface: const Color(0xFFF4F4F0),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: syncDarkBackground,

      // APP BAR
      appBarTheme: const AppBarTheme(
        backgroundColor: syncDarkBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      // CARDS
      cardColor: syncDarkSurface,
      cardTheme: CardThemeData(
        color: syncDarkSurface,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        margin: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // BUTTONS
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: syncCoral,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: syncMintDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: syncMint,
          side: const BorderSide(color: syncMint),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: syncMint,
        ),
      ),

      // TEXT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: syncDarkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: syncMint.withValues(alpha: 0.25),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: syncMint,
            width: 1.8,
          ),
        ),
      ),

      // CHIPS
      chipTheme: ChipThemeData(
        backgroundColor: syncDarkSurface,
        selectedColor: const Color(0xFF405C4D),
        disabledColor: syncDarkSurface,
        side: BorderSide(
          color: syncMint.withValues(alpha: 0.25),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      // NAVIGATION
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: syncDarkSurface,
        indicatorColor: const Color(0xFF405C4D),
        elevation: 0,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) {
            return TextStyle(
              fontSize: 12,
              color: states.contains(WidgetState.selected)
                  ? syncMint
                  : Colors.white70,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.bold
                  : FontWeight.normal,
            );
          },
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: syncDarkSurface,
        selectedItemColor: syncMint,
        unselectedItemColor: Colors.white60,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // DIALOGS
      dialogTheme: DialogThemeData(
        backgroundColor: syncDarkSurface,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),

      // SLIDERS
      sliderTheme: const SliderThemeData(
        activeTrackColor: syncCoral,
        thumbColor: syncCoral,
        inactiveTrackColor: syncDarkSurface,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: syncMint,
        linearTrackColor: syncDarkSurface,
      ),

      // SNACKBARS
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF394840),
        contentTextStyle: const TextStyle(
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: syncMint.withValues(alpha: 0.2),
        thickness: 1,
        space: 1,
      ),
    );
  }

  // --------------------------------------------------------
  // BUILD APPLICATION
  // --------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'SyncPace',
          debugShowCheckedModeBanner: false,

          theme: _lightTheme(),
          darkTheme: _darkTheme(),

          // Follow the user's saved appearance preference.
          themeMode: appState.darkMode ? ThemeMode.dark : ThemeMode.light,

          // Show welcome screen when signed out.
          // Show the main application after login.
          home:
              appState.user == null ? const WelcomeScreen() : const HomeShell(),
        );
      },
    );
  }
}
