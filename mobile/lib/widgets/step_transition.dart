import 'package:flutter/material.dart';

// The movement between the steps of one page: the new step fades in while it
// slides a little, from the right going forward and from the left going back.
// The old step leaves at once, so two copies of one form never meet.
//
// Used by: ForgotPasswordPage and AddChargerPage.
class StepTransition extends StatefulWidget {
  const StepTransition({super.key, required this.step, required this.child});

  /// The number of the step on screen. A change of number plays the movement.
  final int step;
  final Widget child;

  @override
  State<StepTransition> createState() => _StepTransitionState();
}

class _StepTransitionState extends State<StepTransition>
    with SingleTickerProviderStateMixin {
  // Starts finished: the page's own transition already brings the first step in.
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );

  late final _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  bool _forward = true;

  @override
  void didUpdateWidget(StepTransition old) {
    super.didUpdateWidget(old);

    if (widget.step == old.step) return;

    _forward = widget.step > old.step;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(
          offset: Offset((1 - _curve.value) * (_forward ? 48 : -48), 0),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
