import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';// Initialise Firebase
import 'package:firebase_dynamic_links/firebase_dynamic_links.dart';

import 'auth/splash-screen.dart';
import 'auth/login_page.dart';
import 'auth/onboarding-screen.dart';
import 'auth/ResetPasswordScreen.dart';
import 'auth/NewPasswordScreen.dart';

import 'dashboard/admin/admin_dashboard.dart';
import 'dashboard/client/client_dashboard.dart';
import 'dashboard/technicien/technicien_dashboard.dart';
import 'dashboard/client/ajoutticket.dart';
import 'dashboard/client/mestickets.dart';

// Fonction principale, point d'entrée de l'application
void main() async {
  WidgetsFlutterBinding.ensureInitialized();// Fonction principale, point d'entrée de l'application..............
  await Firebase.initializeApp();// Initialise Firebase
  runApp(const MyApp());// Lancer l'application
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    initDynamicLinks();
  }

  Future<void> initDynamicLinks() async {
    // Vérifier le lien initial si l'app était fermée
    final PendingDynamicLinkData? initialLink =
    await FirebaseDynamicLinks.instance.getInitialLink();
    if (initialLink != null) {
      handleDynamicLink(initialLink);
    }

    // Écouter les liens quand l'app est ouverte
    FirebaseDynamicLinks.instance.onLink.listen(handleDynamicLink).onError((error) {
      debugPrint('Erreur de lien dynamique: $error');
    });
  }

  void handleDynamicLink(PendingDynamicLinkData data) {
    final Uri deepLink = data.link;

    // Vérifier si le lien contient un oobCode (réinitialisation mot de passe)
    if (deepLink.queryParameters.containsKey('oobCode')) {
      final oobCode = deepLink.queryParameters['oobCode'];
      final email = deepLink.queryParameters['email'] ?? '';

      if (oobCode != null) {
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => NewPasswordScreen(
              oobCode: oobCode,
              email: email,
            ),
          ),
              (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Pictor App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF4285F4),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF4285F4),
          secondary: Color(0xFF3367D6),
        ),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF4285F4),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4285F4),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFE8F0FE),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/reset-password': (context) => const ResetPasswordScreen(),
        '/dashboard/admin': (context) => const AdminDashboard(),
        '/dashboard/client': (context) => const DashboardScreen(),
        '/dashboard/technicien': (context) => const DashboardTechnicien(),
        '/ajoutticket': (context) => const AjouterTicketPage(),
        '/mes_tickets': (context) => const MesTicketsPage(),
      },
    );
  }
}