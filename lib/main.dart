import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:app_links/app_links.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:smartkids_clean/screens/admin/admin_inscriptions_page.dart';
import 'package:smartkids_clean/screens/admin/financial_overview_screen.dart';
// Services
import 'services/auth_service.dart';

// Store enfant sélectionné (persistant)
import 'state/selected_child_store.dart';

// Paiement
import 'screens/payment/payment_welcome_screen.dart';

// Admin / gestion
import 'screens/admin/globalstat.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/student_management_page.dart';
import 'screens/parent_management_page.dart';
import 'screens/teacher_management_page.dart';
import 'screens/activites_page.dart';
import 'screens/activites_admin_page.dart';
import 'screens/event_create_page.dart';
import 'screens/weekly_menu_admin_page.dart';

// Auth & splash
import 'screens/login_screen.dart';
import 'pages/splash_page.dart';
import 'screens/auth/change_pwd_screens.dart';

// Emplois (admin)
import 'screens/generate_emplois_page.dart';
import 'screens/emploi_classe_annee_page.dart';

// Éducateur
import 'screens/educateur/educateur_dashboard.dart';
import 'screens/educateur/presence_mark_page.dart';
import 'screens/educateur/educateur_emploi_annee_page.dart';
import 'screens/educateur/educateur_daily_schedule_page.dart';
import 'screens/educateur/educateur_grades_page.dart';

// Parent
import 'screens/parent/parent_dashboard.dart';
import 'screens/parent/parent_attendance_page.dart';
import 'screens/parent/parent_menu_week_page.dart';
import 'screens/parent/parent_profile_page.dart';
import 'screens/parent/parent_report_card_page.dart';
import 'screens/parent/parent_child_picker_page.dart';
import 'screens/parent/parent_schedule_page.dart' ;
import 'screens/parent/parent_emploi_annee_page.dart';

// Chat
import 'screens/chat/chat_rooms_page.dart';

// Inscriptions
import 'screens/FormulaireInscriptionPage.dart';

/// GlobalKey pour accéder au Navigator depuis n'importe où
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
const String baseUrl = 'http://10.0.2.2:8000';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Charger l’enfant sélectionné (persisté)
  final childStore = SelectedChildStore();
  await childStore.loadFromDisk();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider.value(value: childStore), // ✅ instance déjà créée
      ],
      child: const SmartKidsApp(),
    ),
  );
}

class SmartKidsApp extends StatefulWidget {
  const SmartKidsApp({super.key});

  @override
  State<SmartKidsApp> createState() => _SmartKidsAppState();
}

class _SmartKidsAppState extends State<SmartKidsApp> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _initDeepLinks();

  }

  Future<void> _initDeepLinks() async {
    try {
      // 1) Lien d’ouverture à froid (cold start)
      final initial = await _appLinks.getInitialAppLink();
      if (initial != null) _handleUri(initial);

      // 2) Liens reçus pendant que l’app est ouverte
      _linkSub = _appLinks.uriLinkStream.listen(
        _handleUri,
        onError: (err) => print('❌ Erreur flux de lien : $err'),
      );

      print('✅ Deep links initialisés');
    } catch (e) {
      print('❌ Erreur init deep links : $e');
    }
  }

  void _handleUri(Uri uri) {
    print('═══════════════════════════════════════');
    print('🔗 URI TRAITÉ: $uri');
    print('   Scheme: ${uri.scheme}');
    print('   Host: ${uri.host}');
    print('═══════════════════════════════════════');

    if (uri.scheme == 'smartkids' && uri.host == 'pay') {
      final quote = Uri.decodeComponent(uri.queryParameters['quote'] ?? '');
      final confirm = Uri.decodeComponent(uri.queryParameters['confirm'] ?? '');

      if (quote.isEmpty || confirm.isEmpty) {
        print('⚠️ URLs manquantes');
        return;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = navigatorKey.currentState;
        if (nav == null) {
          print('❌ Navigator non disponible');
          return;
        }
        nav.push(
          MaterialPageRoute(
            builder: (_) => PaymentWelcomeScreen(
              quoteUrl: quote,
              confirmUrl: confirm,
            ),
          ),
        );
      });
    } else {
      print('⚠️ URI non reconnu: ${uri.scheme}://${uri.host}');
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartKids',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, // ✅ navigation globale (deep-links, etc.)
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFA19AD3)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFFFFF), // ← Ajouter
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFFFFF), // ← Ajouter
          surfaceTintColor: Colors.transparent, // ← CRUCIAL
          foregroundColor: Colors.black,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr'), Locale('en')],
      home: const AuthWrapper(),
      routes: {
        // Auth
        '/login': (_) => const LoginScreen(),
        '/formulaire-inscription': (_) => const FormulaireInscriptionPage(),

        // Chat
        ChatRoomsPage.route: (_) => const ChatRoomsPage(),

        // Dashboards
        AdminDashboard.route: (_) => const AdminDashboard(),
        EducateurDashboard.route: (_) => const EducateurDashboard(),
        ParentDashboard.route: (_) => const ParentDashboard(),

        // Éducateur
        PresenceMarkPage.route: (_) => const PresenceMarkPage(),
        EducateurEmploiAnneePage.route: (_) => const EducateurEmploiAnneePage(),
        EducateurDailySchedulePage.route: (_) => const EducateurDailySchedulePage(),
        EducateurGradesPage.route: (_) => const EducateurGradesPage(),

        // Admin
        ParentManagementPage.route: (_) => const ParentManagementPage(),
        StudentManagementPage.route: (_) => const StudentManagementPage(),
        TeacherManagementPage.route: (_) => const TeacherManagementPage(),
        ActivitesPage.route: (_) => const ActivitesPage(),
        ActivitesAdminPage.route: (_) => const ActivitesAdminPage(),
        EventCreatePage.route: (_) => const EventCreatePage(),
        WeeklyMenuAdminPage.route: (_) => const WeeklyMenuAdminPage(),
        GlobalStatPage.route: (_) => const GlobalStatPage(),
        FinancialOverviewScreen.route: (_) => const FinancialOverviewScreen(),
        AdminInscriptionsPage.route: (_) => const AdminInscriptionsPage(),

// Emplois (admin)
        EmploiClasseAnneePage.route: (_) => const EmploiClasseAnneePage(),
        GenerateEmploisPage.route: (_) => const GenerateEmploisPage(),

        // Parent (routes directes)
        ParentChildPickerPage.route: (_) => const ParentChildPickerPage(),
        '/parent/attendance': (_) => const ParentAttendancePage(),
        '/parent/menu-week': (_) => const ParentMenuWeekPage(),
        '/parent/report-card': (_) => const ParentReportCardPage(),
        '/parent/profile': (_) => const ParentProfilePage(),
        ParentEmploiAnneePage.route: (_) => const ParentEmploiAnneePage(),

        // Changement mot de passe
        ChangePwdMethodScreen.route: (_) => const ChangePwdMethodScreen(),
        ChangePwdContactScreen.route: (_) => const ChangePwdContactScreen(),
        ChangePwdOtpScreen.route: (_) => const ChangePwdOtpScreen(),
        ChangePwdNewPassScreen.route: (_) => const ChangePwdNewPassScreen(),

        // Page avec arguments
        ParentSchedulePage.route: (_) => const ParentSchedulePage(),


      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (_, auth, __) {
        if (auth.isLoading) return const SplashPage();
        if (!auth.isAuthenticated) return const LoginScreen();

        final user = auth.currentUser!;
        if (user.mustChangePassword == true) {
          return const ChangePwdMethodScreen();
        }

        switch (user.role) {
          case 'admin':
            return const AdminDashboard();
          case 'educateur':
            return const EducateurDashboard();
          case 'parent':
            return const ParentDashboard();
          default:
            return const LoginScreen();
        }
      },
    );
  }
}
