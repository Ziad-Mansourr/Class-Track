import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/record_model.dart';
import '../../models/session_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_format.dart';
import '../../widgets/status_chip.dart';

class AttemptResultScreen extends StatefulWidget {
  final SessionModel session;
  final RecordModel record;

  const AttemptResultScreen({super.key, required this.session, required this.record});

  @override
  State<AttemptResultScreen> createState() => _AttemptResultScreenState();
}

class _AttemptResultScreenState extends State<AttemptResultScreen> {
  Timer? timer;
  late Duration remaining;

  SessionModel get session => widget.session;
  RecordModel get record => widget.record;
  bool get accepted => record.isPresent;
  bool get sessionStillOpen => remaining.inSeconds > 0;

  @override
  void initState() {
    super.initState();
    remaining = session.expiryTime.toDate().difference(DateTime.now());
    if (!accepted) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) => onTick());
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void onTick() {
    setState(() {
      remaining = session.expiryTime.toDate().difference(DateTime.now());
    });
  }

  String get subtitle {
    if (accepted) {
      return session.isQuiz
          ? 'Your quiz was submitted inside the allowed area.'
          : 'Your location was verified inside the allowed area.';
    }
    return session.isQuiz
        ? 'You are too far from the classroom to be marked present.'
        : 'You are too far from the classroom to punch in.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildTitle(),
                      const SizedBox(height: 24),
                      if (accepted && session.isQuiz) ...[
                        _buildScoreCard(),
                        const SizedBox(height: 24),
                      ],
                      _buildDetailsCard(),
                      if (!accepted) ...[
                        const SizedBox(height: 24),
                        _buildTimeNote(),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!accepted && sessionStillOpen) ...[
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Try again'),
                ),
                const SizedBox(height: 12),
              ],
              _buildBackButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    if (accepted) {
      return ElevatedButton(onPressed: goHome, child: const Text('Back to my classes'));
    }
    return OutlinedButton(onPressed: goHome, child: const Text('Back to my classes'));
  }

  void goHome() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Widget _buildTitle() {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: accepted ? AppColors.presentBg : AppColors.rejectedBg,
            shape: BoxShape.circle,
          ),
          child: Icon(
            accepted ? Icons.check : Icons.close,
            size: 44,
            color: accepted ? AppColors.presentText : AppColors.rejectedText,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          accepted ? 'You are marked present' : 'Attendance rejected',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        if (!accepted) ...[
          const SizedBox(height: 6),
          const Text(
            'Outside allowed area',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.rejectedText,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _buildScoreCard() {
    final score = record.quizScore ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your score', style: TextStyle(fontSize: 14, color: AppColors.muted)),
              Text(
                '$score/5',
                style: const TextStyle(
                  fontSize: 52,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blueText,
                ),
              ),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < 5; i++)
                Container(
                  width: 14,
                  height: 40,
                  margin: const EdgeInsets.only(left: 6),
                  decoration: BoxDecoration(
                    color: i < score ? AppColors.primary : AppColors.track,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    final time = record.timestamp == null ? '--' : formatTime(record.timestamp!.toDate());
    final timeLabel = session.isQuiz ? 'Submitted at' : 'Punched in at';
    final rows = <Widget>[
      _DetailRow(label: 'Class', value: session.className),
      _DetailRow(
        label: 'Your distance',
        value: '${record.distance.round()} m',
        bold: !accepted,
        color: accepted ? AppColors.text : AppColors.rejectedText,
      ),
      if (accepted)
        _DetailRow(label: timeLabel, value: time)
      else
        _DetailRow(label: 'Allowed radius', value: '${session.radius} m'),
      _DetailRow(label: 'Status', valueWidget: StatusChip(status: record.status), isLast: true),
    ];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: rows),
    );
  }

  Widget _buildTimeNote() {
    final text = sessionStillOpen
        ? 'The session is still open for ${formatCountdown(remaining)}. Move closer and try again.'
        : 'This session has ended.';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.timerBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, size: 20, color: AppColors.timerText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.timerText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? valueWidget;
  final bool bold;
  final Color color;
  final bool isLast;

  const _DetailRow({
    required this.label,
    this.value,
    this.valueWidget,
    this.bold = false,
    this.color = AppColors.text,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
          const SizedBox(width: 12),
          valueWidget ??
              Flexible(
                child: Text(
                  value ?? '',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
