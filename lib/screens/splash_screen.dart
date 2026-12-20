import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../core/theme.dart';

class SplashScreen extends StatefulWidget {
  final Widget Function() onFinished;
  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _fadeTitle;
  late final Animation<double> _fadeTagline;
  late final Animation<double> _fadeCredit;
  final GlobalKey _logoKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.15)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1.0),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 3.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 30,
      ),
    ]).animate(_controller);
    _logoOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 30,
      ),
    ]).animate(_controller);
    _fadeTitle = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.067, 0.333, curve: Curves.easeOut),
    );
    _fadeTagline = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.133, 0.367, curve: Curves.easeOut),
    );
    _fadeCredit = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.233, 0.433, curve: Curves.easeOut),
    );

    _controller.addStatusListener(_onStatus);
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!mounted) return;
    final RenderBox? logoBox =
        _logoKey.currentContext?.findRenderObject() as RenderBox?;
    Offset? logoCenter;
    if (logoBox != null) {
      logoCenter = logoBox.localToGlobal(logoBox.size.center(Offset.zero));
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) => widget.onFinished(),
        transitionsBuilder: (ctx, animation, __, child) {
          final Size size = MediaQuery.sizeOf(ctx);
          final Offset origin = logoCenter ?? size.center(Offset.zero);
          return ClipPath(
            clipper: _CircleRevealClipper(
              origin: origin,
              progress: animation,
              maxRadius: _farthestCornerDistance(origin, size),
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _logoScale,
                child: FadeTransition(
                  opacity: _logoOpacity,
                  child: Image.asset(
                    'assets/images/natuna_logo.png',
                    key: _logoKey,
                    width: 120,
                    height: 120,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _fadeTitle,
                child: const Text(
                  'NatunaPOS',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _fadeTagline,
                child: Text(
                  'Smart POS & Business Analytics',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.75),
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(height: 56),
              FadeTransition(
                opacity: _fadeCredit,
                child: Text(
                  'Made by Ajat Sanjaya',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.55),
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.3,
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

double _farthestCornerDistance(Offset origin, Size size) {
  final List<Offset> corners = <Offset>[
    Offset.zero,
    Offset(size.width, 0),
    Offset(0, size.height),
    Offset(size.width, size.height),
  ];
  double maxDistance = 0;
  for (final Offset corner in corners) {
    maxDistance = math.max(maxDistance, (corner - origin).distance);
  }
  return maxDistance;
}

class _CircleRevealClipper extends CustomClipper<Path> {
  final Offset origin;
  final Animation<double> progress;
  final double maxRadius;

  _CircleRevealClipper({
    required this.origin,
    required this.progress,
    required this.maxRadius,
  }) : super(reclip: progress);

  @override
  Path getClip(Size size) {
    final double eased = Curves.easeInOutCubic.transform(progress.value);
    return Path()
      ..addOval(Rect.fromCircle(center: origin, radius: maxRadius * eased));
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) => false;
}
