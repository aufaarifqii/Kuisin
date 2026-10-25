import 'package:flutter/material.dart';

bool _reduced(BuildContext c) => MediaQuery.maybeOf(c)?.disableAnimations ?? false;

/// Muncul sambil naik pelan (fade + geser ke atas).
///
/// Aturan visual v3.1: animasi masuk hanya untuk momen yang bermakna
/// (hasil kuis, umpan balik ujian). Di layar biasa widget ini langsung
/// menampilkan [child]; set [always] ke true untuk tetap menganimasikan.
class FadeUp extends StatelessWidget {
  const FadeUp({
    super.key,
    required this.child,
    this.always = false,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 450),
    this.offset = 18,
  });

  final Widget child;
  final bool always;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (!always || _reduced(context)) return child;
    return _Delayed(
      delay: delay,
      builder: (go) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: go ? 1 : 0),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * offset), child: c),
        ),
        child: child,
      ),
    );
  }
}

/// Muncul dengan membesar sedikit memantul.
///
/// Sama seperti [FadeUp]: hanya beranimasi bila [always] true.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.child,
    this.always = false,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 500),
  });

  final Widget child;
  final bool always;
  final Duration delay;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (!always || _reduced(context)) return child;
    return _Delayed(
      delay: delay,
      builder: (go) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: go ? 1 : 0),
        duration: duration,
        curve: Curves.easeOutBack,
        builder: (context, t, c) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.6 + 0.4 * t, child: c),
        ),
        child: child,
      ),
    );
  }
}

class _Delayed extends StatefulWidget {
  const _Delayed({required this.delay, required this.builder});
  final Duration delay;
  final Widget Function(bool go) builder;

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  bool _go = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _go = true);
      });
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _go = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(_go);
}

/// Naik-turun halus tanpa henti (untuk maskot).
class Bob extends StatefulWidget {
  const Bob({super.key, required this.child, this.amplitude = 6, this.tilt = 0.04});
  final Widget child;
  final double amplitude;
  final double tilt;

  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(
          offset: Offset(0, -widget.amplitude * t),
          child: Transform.rotate(angle: (t - 0.5) * 2 * widget.tilt, child: child),
        );
      },
    );
  }
}
