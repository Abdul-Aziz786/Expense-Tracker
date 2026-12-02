import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Branded launch overlay that plays the bundled Lottie animation once before
/// revealing the real app. It wraps the provider tree in `main()` so the app
/// tree is already built when the native splash hands off to Flutter.
class LottieSplash extends StatefulWidget {
  const LottieSplash({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2400),
  });

  final Widget child;

  /// Total on-screen time for the animation. The Lottie composition is driven
  /// by this duration so the whole timeline plays in a splash-friendly span.
  final Duration duration;

  @override
  State<LottieSplash> createState() => _LottieSplashState();
}

class _LottieSplashState extends State<LottieSplash>
    with SingleTickerProviderStateMixin {
  static const _asset = 'assets/smartspend.json';

  late final AnimationController _controller;
  Timer? _fallback;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _controller.addStatusListener(_onAnimationStatus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _finished) return;
      _controller.forward(from: 0);
      // Guarantee handoff even if the asset fails to load or a ticker is
      // throttled; the animation controller normally finishes first.
      _fallback = Timer(widget.duration + const Duration(seconds: 1), _finish);
    });
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _fallback?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // This widget wraps MaterialApp, so it must supply its own Directionality
    // for the Stack and any text it renders.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          if (!_finished)
            Positioned.fill(
              child: AbsorbPointer(
                absorbing: true,
                child: Container(
                  color: const Color(
                    0xFFF4F9FF,
                  ), // matches native splash_background
                  alignment: Alignment.center,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Center(
                        child: SizedBox.square(
                          key: const Key('splash-animation'),
                          dimension: _animationExtent(constraints),
                          child: Lottie.asset(
                            _asset,
                            controller: _controller,
                            fit: BoxFit.contain,
                            animate: false,
                            repeat: false,
                            errorBuilder: (context, error, stack) => const Icon(
                              Icons.account_balance_wallet,
                              size: 96,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

double _animationExtent(BoxConstraints constraints) {
  final limit = constraints.maxWidth < constraints.maxHeight
      ? constraints.maxWidth
      : constraints.maxHeight;
  return (limit * 0.72).clamp(160.0, 320.0);
}
