import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/features/HomeScreen.dart';
import 'package:astrologer_app/MainNavScreen.dart';
import 'package:astrologer_app/features/PermissionScreen.dart';
import 'package:astrologer_app/features/account/LoginScreen.dart';
import 'package:astrologer_app/service/PermissionService.dart';
import 'package:astrologer_app/service/localStorageService.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/service/appUpdateService.dart'; 

import '../../service/notificationService.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with WidgetsBindingObserver {
   String? _token;
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // <-- add
    _checkLoginStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // <-- add
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { // <-- add
    if (state == AppLifecycleState.resumed) {
      AppUpdateService.resumeUpdateIfInProgress();
    }
  }
 Future<void> _loadToken() async {
    setState(() => _isLoading = true);
    final token = NotificationService().fcmToken ?? 
                  await NotificationService().getStoredToken();
    setState(() {
      _token = token;
      print(_token);
      _isLoading = false;
    });
  }
void _checkLoginStatus() async {
  await Future.delayed(const Duration(seconds: 2));

  final hasPermissions = await PermissionService.areAllPermissionsGranted();

  if (!hasPermissions) {
    // First install (or permissions later revoked) — this must be the
    // very first thing the user sees, before Login/MainNav. PermissionScreen
    // itself decides where to go next once granted.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PermissionScreen()),
      (route) => false,
    );
    return;
  }

  await _routePastPermissions();
}

Future<void> _routePastPermissions() async {
  final loggedIn = await LocalStorageService().isLoggedIn();

  if (loggedIn) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => MainNavScreen()),
      (route) => false,
    );
  } else {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'assets/images/logo1.png',
          width: FigmaSize.w(160), // match figma logo width
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
