import 'package:flutter/material.dart';

import '../screens/auth/sign_in_screen.dart';
import '../screens/auth/sign_up_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/home/home_screen.dart';
import '../services/auth/auth_store.dart';
import '../services/profile_store.dart';
import '../theme/app_theme.dart';
import 'routes.dart';

class MathMashApp extends StatefulWidget {
  const MathMashApp({super.key});

  @override
  State<MathMashApp> createState() => _MathMashAppState();
}

class _MathMashAppState extends State<MathMashApp> {
  @override
  void initState() {
    super.initState();
    // Initialize AuthStore first so StorageScope matches any restored session.
    AuthStore.instance;
    if (!ProfileStore.instance.isLoaded) {
      ProfileStore.instance.load();
    }
  }

  String get _initialRoute {
    if (AuthStore.instance.isAuthenticated) {
      return AppRoutes.home;
    }
    return AppRoutes.welcome;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfileStore.instance,
      builder: (context, _) {
        final largeText =
            ProfileStore.instance.profile.preferences.largeTextEnabled;

        return MaterialApp(
          title: 'MathMash',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            if (!largeText || child == null) {
              return child ?? const SizedBox.shrink();
            }
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: const TextScaler.linear(1.15),
              ),
              child: child,
            );
          },
          initialRoute: _initialRoute,
          routes: {
            AppRoutes.welcome: (context) => const WelcomeScreen(),
            AppRoutes.signIn: (context) => const SignInScreen(),
            AppRoutes.signUp: (context) => const SignUpScreen(),
            AppRoutes.home: (context) => const HomeScreen(),
          },
        );
      },
    );
  }
}
