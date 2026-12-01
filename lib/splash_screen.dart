import 'package:flutter/material.dart';

import 'api.dart';
import 'pages.dart';

/// Splash متحرك: اللوجو بيكبر بحركة مرنة، وبعدين اسم SGU Attendance بيظهر
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  late final Animation<double> _logoScale = CurvedAnimation(
      parent: _c, curve: const Interval(0.0, 0.55, curve: Curves.elasticOut));
  late final Animation<double> _logoFade = CurvedAnimation(
      parent: _c, curve: const Interval(0.0, 0.25, curve: Curves.easeIn));
  late final Animation<double> _textFade = CurvedAnimation(
      parent: _c, curve: const Interval(0.5, 0.85, curve: Curves.easeOut));
  late final Animation<Offset> _textSlide =
      Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(
          CurvedAnimation(
              parent: _c,
              curve: const Interval(0.5, 0.85, curve: Curves.easeOutCubic)));

  @override
  void initState() {
    super.initState();
    _c.forward();
    _go();
  }

  Future<void> _go() async {
    await Future.wait([
      Api.load(),
      Future.delayed(const Duration(milliseconds: 2900)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) =>
          Api.token == null ? const LoginPage() : const HomePage(),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _logoFade,
              child: ScaleTransition(
                scale: _logoScale,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black26,
                          blurRadius: 24,
                          offset: Offset(0, 10)),
                    ],
                  ),
                  child: const Icon(Icons.fingerprint,
                      size: 82, color: Color(0xFF1A237E)),
                ),
              ),
            ),
            const SizedBox(height: 28),
            FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: _textSlide,
                child: Column(
                  children: const [
                    Text(
                      'SGU',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 46,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 6,
                      ),
                    ),
                    Text(
                      'Attendance',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 8,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'تسجيل حضور أعضاء هيئة التدريس',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
