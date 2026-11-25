import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/shared_prefs_service.dart';
import '../../../core/widgets/splash_artwork.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      context.go(SharedPrefsService.isLoggedIn ? '/unlock' : '/login');
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SplashArtwork();
  }
}
