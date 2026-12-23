import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';

/// Branded launch splash screen for FieldTrack.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
    _navigationTimer = Timer(const Duration(milliseconds: 1900), () {
      if (mounted) {
        Get.offNamed<void>(AppRoutes.todaysVisits);
      }
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF061645), Color(0xFF09215E), Color(0xFF071A4B)],
            ),
          ),
          child: Stack(
            children: [
              // Top-right halftone dot pattern
              const Positioned(
                top: -20,
                right: -20,
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: CustomPaint(painter: _HalftoneDotsPainter()),
                ),
              ),

              // Bottom layered waves
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 220,
                child: CustomPaint(painter: _BottomWavesPainter()),
              ),

              // Center brand content
              SafeArea(
                child: Center(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _BrandIconBox(),
                            const SizedBox(height: 28),
                            const Text(
                              'FieldTrack',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Field Visit &\nRetail Tracking',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 19,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w400,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 36),
                            const _RoutePinGraphic(),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandIconBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2.5),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E56D9), Color(0xFF0A2463)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Center(
        child: Icon(Icons.storefront_rounded, color: Colors.white, size: 58),
      ),
    );
  }
}

class _RoutePinGraphic extends StatelessWidget {
  const _RoutePinGraphic();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _DashedRoutePainter()),
          ),
          Positioned(
            top: 4,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFACC15).withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.location_on_rounded,
                color: Color(0xFFFACC15),
                size: 46,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HalftoneDotsPainter extends CustomPainter {
  const _HalftoneDotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.18);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int ring = 1; ring <= 7; ring++) {
      final radius = ring * 22.0;
      final dotCount = ring * 5;
      final dotRadius = math.max(1.2, 4.4 - ring * 0.45);
      final alpha = math.max(0.08, 0.55 - ring * 0.065);
      paint.color = const Color(0xFF2563EB).withValues(alpha: alpha);

      for (int i = 0; i < dotCount; i++) {
        final angle = (2 * math.pi * i) / dotCount;
        final dx = center.dx + radius * math.cos(angle);
        final dy = center.dy + radius * math.sin(angle);
        if (dx >= 0 && dx <= size.width && dy >= 0 && dy <= size.height) {
          canvas.drawCircle(Offset(dx, dy), dotRadius, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedRoutePainter extends CustomPainter {
  const _DashedRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(18, size.height * 0.82);
    final end = Offset(size.width - 18, size.height * 0.54);

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.62,
        size.width * 0.65,
        size.height * 0.86,
        end.dx,
        end.dy,
      );

    final dashPaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dashLength = 7.0;
      const gapLength = 7.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += dashLength + gapLength;
      }
    }

    // Left purple endpoint
    canvas.drawCircle(start, 7.5, Paint()..color = const Color(0xFF7C3AED));
    canvas.drawCircle(
      start,
      7.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Right blue endpoint
    canvas.drawCircle(end, 7.5, Paint()..color = const Color(0xFF2563EB));
    canvas.drawCircle(
      end,
      7.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomWavesPainter extends CustomPainter {
  const _BottomWavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Back cyan-blue wave
    final backWave = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.32,
        size.height * 0.14,
        size.width * 0.72,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.62,
        size.width,
        size.height * 0.52,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final backPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(backWave, backPaint);

    // Front blue-purple wave
    final frontWave = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.55,
        size.width * 0.55,
        size.height * 0.24,
      )
      ..quadraticBezierTo(size.width * 0.82, 0, size.width, size.height * 0.12)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(frontWave, frontPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
