import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final int? loggedInUserId = prefs.getInt('user_id');

  runApp(DesignersLockerApp(isLoggedIn: loggedInUserId != null));
}

class DesignersLockerApp extends StatelessWidget {
  final bool isLoggedIn;

  const DesignersLockerApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Designers Locker',
      theme: AppTheme.themeData,
      home: isLoggedIn ? const HomeScreen() : const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
