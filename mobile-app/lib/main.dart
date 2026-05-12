import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/my_cards_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'screens/courses_screen.dart';
import 'screens/membership_card_screen.dart';
import 'screens/dynamics_screen.dart';
import 'screens/practice_screen.dart';
import 'screens/booking_screen.dart';
import 'screens/posture_assessment_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/course_provider.dart';
import 'providers/dynamics_provider.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ScheduleProvider()),
        ChangeNotifierProvider(create: (_) => CourseProvider()),
        ChangeNotifierProvider(create: (_) => DynamicsProvider()),
      ],
      child: const TaiTaiLightApp(),
    ),
  );
}

class TaiTaiLightApp extends StatefulWidget {
  const TaiTaiLightApp({super.key});

  @override
  State<TaiTaiLightApp> createState() => _TaiTaiLightAppState();
}

class _TaiTaiLightAppState extends State<TaiTaiLightApp> {
  @override
  void initState() {
    super.initState();
    _initAuth();
  }

  Future<void> _initAuth() async {
    // 💡 延迟一帧，确保 Provider 已就绪
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '太太之光',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          // 💡 只有在初始化完成且已登录时才进入主页
          return auth.isLoggedIn ? const MainScreen() : const LoginScreen();
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const MainScreen(),
        '/schedule': (context) => const ScheduleScreen(),
        '/my-cards': (context) => const MyCardsScreen(),
        '/my-bookings': (context) => const MyBookingsScreen(),
        '/courses': (context) => const CoursesScreen(),
        '/membership-center': (context) => const MembershipCardScreen(),
        '/dynamics': (context) => const DynamicsScreen(),
        '/practice': (context) => const PracticeScreen(),
        '/booking': (context) => const BookingScreen(),
        '/posture-assessment': (context) => const PostureAssessmentScreen(),
      },
    );
  }
}
