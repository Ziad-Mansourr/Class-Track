import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/date_format.dart';

class CountdownCard extends StatefulWidget {
  final String title;
  final String? rightText;
  final DateTime expiryTime;
  final int totalSeconds;
  final VoidCallback? onFinished;
  final String footer;

  const CountdownCard({
    super.key,
    required this.title,
    this.rightText,
    required this.expiryTime,
    this.totalSeconds = 120,
    this.onFinished,
    required this.footer,
  });

  @override
  State<CountdownCard> createState() => _CountdownCardState();
}

class _CountdownCardState extends State<CountdownCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<double> ringValue;
  bool finished = false;

  @override
  void initState() {
    super.initState();
    final remaining = widget.expiryTime.difference(DateTime.now());
    final timeLeft = remaining.isNegative ? Duration.zero : remaining;
    final startValue = (timeLeft.inMilliseconds / (widget.totalSeconds * 1000)).clamp(0.0, 1.0);
    controller = AnimationController(vsync: this, duration: timeLeft);
    ringValue = Tween<double>(begin: startValue, end: 0).animate(controller);
    if (timeLeft == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) => finish());
    } else {
      controller.addStatusListener(onStatusChanged);
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void onStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed) finish();
  }

  void finish() {
    if (finished || !mounted) return;
    finished = true;
    widget.onFinished?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.timerBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.title, style: _smallStyle(14, FontWeight.w600)),
              if (widget.rightText != null)
                Text(widget.rightText!, style: _smallStyle(14, FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, child) => _buildRing(),
            ),
          ),
          const SizedBox(height: 12),
          Text(widget.footer, style: _smallStyle(13, FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildRing() {
    final remaining = widget.expiryTime.difference(DateTime.now());
    return SizedBox(
      width: 128,
      height: 128,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 128,
            height: 128,
            child: CircularProgressIndicator(
              value: ringValue.value,
              strokeWidth: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.track,
            ),
          ),
          Text(
            formatCountdown(remaining),
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: AppColors.timerText,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _smallStyle(double size, FontWeight weight) {
    return TextStyle(fontSize: size, fontWeight: weight, color: AppColors.timerText);
  }
}
