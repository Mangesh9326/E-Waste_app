import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/notification_service.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'screens/main_navigation_page.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/track_screen.dart';
import 'screens/recycle_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/schedule_pickup_screen.dart';
import 'screens/drop_off_centers_screen.dart';
import 'screens/personal_information_screen.dart';
import 'screens/saved_addresses_screen.dart';
import 'screens/help_center_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/pickup_history_screen.dart';
import 'screens/redeem_bank_page.dart';
import 'screens/redeem_voucher_page.dart';
import 'screens/splash_screen.dart';


void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await Firebase.initializeApp();
  await NotificationService.initialize();
  await dotenv.load(fileName: ".env");
  runApp(EWasteApp());
}

class EWasteApp extends StatelessWidget {
  const EWasteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "EcoRecycle",
      theme: AppTheme.lightTheme,

      home: const AnimatedSplashScreen(),

      routes: {
        '/auth_check': (context) => AuthWrapper(),
        '/welcome': (context) => WelcomeScreen(),
        '/login': (context) => LoginScreen(),
        '/signup': (context) => SignupScreen(),
        '/home': (context) => const MainNavigationPage(),
        '/track': (context) => TrackRequestPage(),
        '/recycle': (context) => RecycleScreen(),
        '/wallet': (context) => WalletScreen(),
        '/profile': (context) => ProfileScreen(),
        '/schedule': (context) => SchedulePickupScreen(),
        '/drop-off': (context) => DropOffCentersScreen(),
        '/personal-info': (context) => PersonalInformationScreen(),
        '/addresses': (context) => SavedAddressesScreen(),
        '/help': (context) => HelpCenterScreen(),
        '/privacy': (context) => PrivacyPolicyScreen(),
        '/history': (context) => PickupHistoryPage(),
        '/bank': (context) => RedeemBankPage(),
        '/redeem': (context) => RedeemVoucherPage(),


      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // Listens to real-time changes in user sign-in state
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show a loading indicator while Firebase initializes the session
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If snapshot has data, the user is authenticated (includes Guest/Anonymous users)
        if (snapshot.hasData) {
          return const MainNavigationPage();
        } else {
          // No user is signed in, redirect to the Welcome/Onboarding screen
          return WelcomeScreen();
        }
      },
    );
  }
}
