import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/user_provider.dart';
import 'repositories/attendance_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/class_repository.dart';
import 'repositories/location_repository.dart';
import 'repositories/quiz_ai_repository.dart';
import 'repositories/session_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/student/student_home_screen.dart';
import 'screens/teacher/teacher_home_screen.dart';
import 'utils/app_colors.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/class_view_model.dart';
import 'viewmodels/session_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        Provider<AuthRepository>(create: (_) => FirebaseAuthRepository()),
        Provider<ClassRepository>(create: (_) => FirebaseClassRepository()),
        Provider<SessionRepository>(create: (_) => FirebaseSessionRepository()),
        Provider<AttendanceRepository>(create: (_) => FirebaseAttendanceRepository()),
        Provider<LocationRepository>(create: (_) => GeolocatorLocationRepository()),
        Provider<QuizAiRepository>(create: (_) => FirebaseAiQuizRepository()),
        ChangeNotifierProvider(
          create: (context) => AuthViewModel(context.read<AuthRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => ClassViewModel(context.read<ClassRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => SessionViewModel(
            context.read<SessionRepository>(),
            context.read<AttendanceRepository>(),
            context.read<LocationRepository>(),
          ),
        ),
      ],
      child: const ClassTrackApp(),
    ),
  );
}

class ClassTrackApp extends StatelessWidget {
  const ClassTrackApp({super.key});

  ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.card,
        onSurface: AppColors.text,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: _inputBorder(AppColors.inputBorder, 1),
        enabledBorder: _inputBorder(AppColors.inputBorder, 1),
        focusedBorder: _inputBorder(AppColors.primary, 2),
        errorBorder: _inputBorder(AppColors.rejectedText, 1),
        focusedErrorBorder: _inputBorder(AppColors.rejectedText, 2),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.neutralChip,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          backgroundColor: AppColors.card,
          side: const BorderSide(color: AppColors.inputBorder),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClassTrack',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => ColoredBox(
        color: AppColors.background,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
      home: const _StartScreen(),
    );
  }
}

class _StartScreen extends StatefulWidget {
  const _StartScreen();

  @override
  State<_StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<_StartScreen> {
  @override
  void initState() {
    super.initState();
    decideFirstScreen();
  }

  Future<void> decideFirstScreen() async {
    Widget next = const LoginScreen();
    final authViewModel = context.read<AuthViewModel>();
    final userProvider = context.read<UserProvider>();
    final uid = await authViewModel.authStateChanges().first;
    if (!mounted) return;
    if (uid != null) {
      final user = await authViewModel.loadUser(uid);
      if (!mounted) return;
      if (user != null) {
        userProvider.setUser(user);
        next = user.role == 'teacher'
            ? const TeacherHomeScreen()
            : const StudentHomeScreen();
      }
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
