import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'controllers/auth_controller.dart';
import 'controllers/biometric_controller.dart';
import 'controllers/pokemon_controller.dart';
import 'controllers/collection_controller.dart';
import 'controllers/sensor_controller.dart';
import 'controllers/currency_controller.dart';
import 'controllers/event_controller.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'view/widgets/app_theme.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database (required before app starts)
  await DatabaseService.init();
  
  // Initialize notifications in try-catch so it won't block app startup
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('NotificationService init failed: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => BiometricController()),
        ChangeNotifierProvider(create: (_) => PokemonController()..loadPokemon()),
        ChangeNotifierProxyProvider<AuthController, CollectionController>(
          create: (_) => CollectionController(),
          update: (_, auth, collection) {
            final col = collection ?? CollectionController();
            if (auth.isLoggedIn) {
              col.setUsername(auth.currentUser!.username);
            } else {
              col.setUsername('');
            }
            return col;
          },
        ),
        ChangeNotifierProvider(create: (_) => SensorController()),
        ChangeNotifierProvider(create: (_) => CurrencyController()),
        ChangeNotifierProvider(create: (_) => EventController()),
      ],
      child: MaterialApp(
        title: 'Poké-Card Portfolio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        initialRoute: '/',
        onGenerateRoute: AppRoutes.generateRoute,
      ),
    );
  }
}

class SessionSplashPage extends StatefulWidget {
  const SessionSplashPage({super.key});

  @override
  State<SessionSplashPage> createState() => _SessionSplashPageState();
}

class _SessionSplashPageState extends State<SessionSplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
    _checkAppSession();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _checkAppSession() async {
    final auth = context.read<AuthController>();
    
    // Simulate a brief premium loading animation/splash delay
    await Future.delayed(const Duration(milliseconds: 2000));
    
    if (!mounted) return;

    final hasSession = await auth.checkSession();
    
    if (!mounted) return;
    
    if (hasSession) {
      if (auth.currentUser?.biometricEnabled == true) {
        // If biometric enabled, route to Biometric login screen
        Navigator.pushReplacementNamed(context, AppRoutes.biometric);
      } else {
        // Route straight to Home
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } else {
      // Route to LoginPage
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0E13),
              Color(0xFF16151B),
              Color(0xFF0F0E13),
            ],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo Icon
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 30,
                        spreadRadius: 2,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.style,
                    size: 54,
                    color: AppTheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 32),
                
                // Title
                Text(
                  'POKÉDEX',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6,
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'PREMIUM PORTFOLIO',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: AppTheme.primary.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 48),
                
                // Small indicator
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
