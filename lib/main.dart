import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

import 'package:om/screens/auth/login.dart';
import 'package:om/screens/tabs.dart';

final theme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    brightness: Brightness.light,
    seedColor: const Color.fromARGB(255, 64, 204, 255),
  ),
  textTheme: GoogleFonts.latoTextTheme(),
);

final appResetNotifier = ValueNotifier<int>(0);

void main() {
  runApp(
    ValueListenableBuilder<int>(
      valueListenable: appResetNotifier,
      builder: (context, resetCount, _) {
        return ProviderScope(
          key: ValueKey(resetCount), // Key badalte hi poori RAM fresh!
          child: const MyApp(),
        );
      },
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            // Render natively full-screen on mobile-sized viewports
            if (constraints.maxWidth <= 480) {
              return child!;
            }

            // Maintain a mobile aspect ratio (~1:2.15) on tablet/desktop browsers
            final double maxHeight = constraints.maxHeight * 0.94;
            final double mobileWidth = (maxHeight / 2.15).clamp(360.0, 430.0);

            return Container(
              color: const Color(
                0xFF07090D,
              ), // Outer backdrop slightly darker than canvas
              alignment: Alignment.center,
              child: Container(
                width: mobileWidth,
                height: maxHeight,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1117),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white12, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.65),
                      blurRadius: 32,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: MediaQuery(
                  // Propagate constrained mobile dimensions to descendant widgets
                  data: MediaQuery.of(
                    context,
                  ).copyWith(size: Size(mobileWidth, maxHeight)),
                  child: child!,
                ),
              ),
            );
          },
        );
      },
      home: const CheckAuthScreen(),
    );
  }
}

class CheckAuthScreen extends StatefulWidget {
  const CheckAuthScreen({super.key});

  @override
  State<CheckAuthScreen> createState() => _CheckAuthScreenState();
}

class _CheckAuthScreenState extends State<CheckAuthScreen> {
  final storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  Future<void> checkLogin() async {
    String? token = await storage.read(key: "jwt_token");

    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    bool isExpired = true;
    if (token != null && token.isNotEmpty) {
      try {
        isExpired = JwtDecoder.isExpired(token);
      } catch (_) {
        isExpired = true;
      }
    }

    if (isExpired) {
      if (token != null) {
        await storage.delete(key: "jwt_token");
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TabsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF020B25),
      body: Center(child: CircularProgressIndicator(color: Color(0xFFE7C08D))),
    );
  }
}
