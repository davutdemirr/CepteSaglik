import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart'; 
import 'sayfalar/splash_screen.dart';
import 'servisler/tema_servisi.dart';

// Global navigation key to preserve navigation state across theme changes
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // --- HATA DÜZELTME KISMI ---
  // Firebase daha önce başlatılmamışsa başlat, yoksa geç.
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // ---------------------------
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => TemaServisi(),
      child: const VitalTakipUygulamasi(),
    ),
  );
}

class VitalTakipUygulamasi extends StatelessWidget {
  const VitalTakipUygulamasi({super.key});

  static const Color anaRenk = Color(0xFF67021D); // Logodaki ana bordo renk tonu
  static const Color zeminRengi = Colors.white;
  static const Color karanlikZeminRengi = Color(0xFF121212);
  static const Color karanlikKartRengi = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) {
    return Consumer<TemaServisi>(
      builder: (context, temaServisi, child) {
        return MaterialApp(
          navigatorKey: navigatorKey, // Use global key to preserve navigation state
          title: 'VitalTakip',
          debugShowCheckedModeBanner: false,
          themeMode: temaServisi.themeMode,
          
          // Light Theme
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: zeminRengi,
            
            colorScheme: ColorScheme.fromSeed(
              seedColor: anaRenk,
              primary: anaRenk,
              surface: zeminRengi,
              brightness: Brightness.light,
            ),

            textTheme: GoogleFonts.latoTextTheme(
              ThemeData.light().textTheme.apply(
                bodyColor: const Color(0xFF333333),
                displayColor: anaRenk,
              ),
            ),

            appBarTheme: const AppBarTheme(
              backgroundColor: zeminRengi,
              elevation: 0,
              centerTitle: true,
              iconTheme: IconThemeData(color: anaRenk),
              titleTextStyle: TextStyle(
                color: anaRenk,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: anaRenk, width: 2),
              ),
              prefixIconColor: anaRenk,
            ),

            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: anaRenk,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          // Dark Theme
          darkTheme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: karanlikZeminRengi,
            
            colorScheme: ColorScheme.fromSeed(
              seedColor: anaRenk,
              primary: anaRenk,
              surface: karanlikZeminRengi,
              brightness: Brightness.dark,
            ),

            textTheme: GoogleFonts.latoTextTheme(
              ThemeData.dark().textTheme.apply(
                bodyColor: Colors.white,
                displayColor: anaRenk,
              ),
            ),

            appBarTheme: AppBarTheme(
              backgroundColor: karanlikKartRengi,
              elevation: 0,
              centerTitle: true,
              iconTheme: const IconThemeData(color: anaRenk),
              titleTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: karanlikKartRengi,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: anaRenk, width: 2),
              ),
              prefixIconColor: anaRenk,
            ),

            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: anaRenk,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            cardTheme: CardThemeData(
              color: karanlikKartRengi,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          home: const SplashScreen(),
        );
      },
    );
  }
}
