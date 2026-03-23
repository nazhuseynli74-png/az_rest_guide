import 'dart:ui';

import 'package:flutter/material.dart';

class AnimatedReveal extends StatefulWidget {
  const AnimatedReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 20),
    this.duration = const Duration(milliseconds: 550),
  });

  final Widget child;
  final Duration delay;
  final Offset offset;
  final Duration duration;

  @override
  State<AnimatedReveal> createState() => _AnimatedRevealState();
}

class _AnimatedRevealState extends State<AnimatedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: widget.offset,
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (!mounted) return;
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(
              lerpDouble(widget.offset.dx, 0, _opacity.value) ?? 0,
              lerpDouble(widget.offset.dy, 0, _opacity.value) ?? 0,
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class StaggeredRevealList extends StatelessWidget {
  const StaggeredRevealList({
    super.key,
    required this.children,
    this.initialDelay = const Duration(milliseconds: 40),
    this.step = const Duration(milliseconds: 90),
  });

  final List<Widget> children;
  final Duration initialDelay;
  final Duration step;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(children.length, (index) {
        return AnimatedReveal(
          delay: initialDelay + (step * index),
          child: children[index],
        );
      }),
    );
  }
}
