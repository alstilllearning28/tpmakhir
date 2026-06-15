import 'package:flutter/material.dart';
import '../main.dart';
import '../view/login_page.dart';
import '../view/register_page.dart';
import '../view/biometric_page.dart';
import '../view/forgot_password_page.dart';
import '../view/home_page.dart';
import '../view/collection_page.dart';
import '../view/search_page.dart';
import '../view/detail_card_page.dart';
import '../view/scan_page.dart';
import '../view/map_page.dart';
import '../view/profile_page.dart';
import '../view/edit_profile_page.dart';
import '../view/change_password_page.dart';
import '../view/saran_kesan_page.dart';
import '../view/currency_page.dart';
import '../view/timezone_page.dart';
import '../view/mini_game_page.dart';
import '../view/event_page.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String biometric = '/biometric';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String collection = '/collection';
  static const String search = '/search';
  static const String detail = '/detail';
  static const String scan = '/scan';
  static const String map = '/map';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String changePassword = '/change-password';
  static const String saranKesan = '/saran-kesan';
  static const String currency = '/currency';
  static const String timezone = '/timezone';
  static const String miniGame = '/mini-game';
  static const String events = '/events';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SessionSplashPage());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterPage());
      case biometric:
        return MaterialPageRoute(builder: (_) => const BiometricPage());
      case forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordPage());
      case home:
        return MaterialPageRoute(builder: (_) => const HomePage());
      case collection:
        return MaterialPageRoute(builder: (_) => const CollectionPage());
      case search:
        return MaterialPageRoute(builder: (_) => const SearchPage());
      case detail:
        final cardId = settings.arguments as String? ?? '';
        return MaterialPageRoute(builder: (_) => DetailCardPage(cardId: cardId));
      case scan:
        return MaterialPageRoute(builder: (_) => const ScanPage());
      case map:
        return MaterialPageRoute(builder: (_) => const MapPage());
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfilePage());
      case editProfile:
        return MaterialPageRoute(builder: (_) => const EditProfilePage());
      case changePassword:
        return MaterialPageRoute(builder: (_) => const ChangePasswordPage());
      case saranKesan:
        return MaterialPageRoute(builder: (_) => const SaranKesanPage());
      case currency:
        return MaterialPageRoute(builder: (_) => const CurrencyPage());
      case timezone:
        return MaterialPageRoute(builder: (_) => const TimezonePage());
      case miniGame:
        return MaterialPageRoute(builder: (_) => const MiniGamePage());
      case events:
        return MaterialPageRoute(builder: (_) => const EventPage());
      default:
        return MaterialPageRoute(builder: (_) => const LoginPage());
    }
  }
}
