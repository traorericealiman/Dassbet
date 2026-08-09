import 'package:dassbet/screens/games_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/amis_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/parametres_screen.dart';
import 'screens/mon_compte_screen.dart';
import 'screens/aide_support_screen.dart';
import 'screens/conditions_screen.dart';
import 'screens/invitation_recue_screen.dart';
import 'services/settings_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  await SettingsService.charger();
  runApp(const DassbetApp());
}

class DassbetApp extends StatelessWidget {
  const DassbetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dassbet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF9A00)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const WelcomeScreen(),
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeScreen(),
        '/games': (_) => const GamesScreen(),
        '/amis': (_) => const AmisScreen(),
        '/notifications': (_) => const NotificationsScreen(),
        '/parametres': (_) => const ParametresScreen(),
        '/parametres/compte': (_) => const MonCompteScreen(),
        '/parametres/aide': (_) => const AideSupportScreen(),
        '/parametres/conditions': (_) => const ConditionsScreen(),
      },
      // Lien d'invitation partageable : https://<domaine>/#/invite/<code>
      // (vérifié seulement si le nom de route ne correspond à rien dans `routes` ci-dessus)
      onGenerateRoute: (settings) {
        final uri = Uri.parse(settings.name ?? '');
        if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'invite') {
          final code = uri.pathSegments[1];
          return MaterialPageRoute(
            builder: (_) => InvitationRecueScreen(code: code),
            settings: settings,
          );
        }
        return null;
      },
    );
  }
}
