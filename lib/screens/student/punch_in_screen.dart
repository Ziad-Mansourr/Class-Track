import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_model.dart';
import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_format.dart';
import '../../viewmodels/punch_in_view_model.dart';
import '../../widgets/countdown_card.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/show_message.dart';
import 'attempt_result_screen.dart';

class PunchInScreen extends StatefulWidget {
  final SessionModel session;

  const PunchInScreen({super.key, required this.session});

  @override
  State<PunchInScreen> createState() => _PunchInScreenState();
}

class _PunchInScreenState extends State<PunchInScreen> {
  SessionModel get session => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PunchInViewModel>().loadDistance(session);
    });
  }

  Future<void> onPunchInPressed() async {
    final student = context.read<UserProvider>().model;
    final viewModel = context.read<PunchInViewModel>();
    await viewModel.punchIn(session, student);
    if (!mounted) return;
    final record = viewModel.result;
    if (record == null) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AttemptResultScreen(session: session, record: record),
      ),
    );
    if (mounted) viewModel.reset();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PunchInViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              ScreenHeader(title: 'Attendance session', subtitle: session.className),
              const SizedBox(height: 16),
              CountdownCard(
                title: 'Valid for',
                expiryTime: session.expiryTime.toDate(),
                footer: 'Closes at ${formatTime(session.expiryTime.toDate())}',
              ),
              const SizedBox(height: 16),
              _buildLocationCard(viewModel),
              Expanded(child: _buildPunchButton(viewModel)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationCard(PunchInViewModel viewModel) {
    final granted = viewModel.locationReady;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Location access',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: granted ? AppColors.presentBg : AppColors.neutralChip,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      granted ? Icons.check : Icons.remove,
                      size: 14,
                      color: granted ? AppColors.presentText : AppColors.textSoft,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      granted ? 'Granted' : 'Not yet',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: granted ? AppColors.presentText : AppColors.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _buildDistanceText(viewModel)),
              SizedBox(
                width: 44,
                height: 44,
                child: viewModel.isLoadingDistance
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : IconButton(
                        tooltip: 'Refresh distance',
                        onPressed: () => viewModel.loadDistance(session),
                        icon: const Icon(Icons.refresh, color: AppColors.primary),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDistanceText(PunchInViewModel viewModel) {
    String text = 'Getting your distance...';
    if (viewModel.distanceError != null) {
      text = viewModel.distanceError!;
    } else if (viewModel.distance != null) {
      text = 'Distance to teacher: ${viewModel.distance!.round()} m';
    }
    return Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textSoft));
  }

  Widget _buildPunchButton(PunchInViewModel viewModel) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 208,
          height: 208,
          decoration: const BoxDecoration(
            color: AppColors.lightBlue,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: _PunchButton(
            state: _buttonState(viewModel),
            onPressed: onPunchInPressed,
          ),
        ),
        const SizedBox(height: 20),
        const SizedBox(
          width: 270,
          child: Text(
            'Your distance from the teacher is checked on the server when you punch in.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  _PunchState _buttonState(PunchInViewModel viewModel) {
    if (viewModel.isLoading) return _PunchState.loading;
    final record = viewModel.result;
    if (record == null) return _PunchState.idle;
    return record.isPresent ? _PunchState.accepted : _PunchState.rejected;
  }
}

enum _PunchState { idle, loading, accepted, rejected }

class _PunchButton extends StatelessWidget {
  final _PunchState state;
  final VoidCallback onPressed;

  const _PunchButton({required this.state, required this.onPressed});

  Color get color {
    switch (state) {
      case _PunchState.accepted:
        return AppColors.presentText;
      case _PunchState.rejected:
        return AppColors.rejectedText;
      default:
        return AppColors.primary;
    }
  }

  Widget buildContent() {
    switch (state) {
      case _PunchState.loading:
        return const SizedBox(
          key: ValueKey('loading'),
          width: 40,
          height: 40,
          child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
        );
      case _PunchState.accepted:
        return const _ButtonLabel(
          key: ValueKey('accepted'),
          icon: Icons.check_circle_outline,
          text: 'Marked present',
        );
      case _PunchState.rejected:
        return const _ButtonLabel(
          key: ValueKey('rejected'),
          icon: Icons.highlight_off,
          text: 'Outside allowed area',
        );
      case _PunchState.idle:
        return const _ButtonLabel(
          key: ValueKey('idle'),
          icon: Icons.where_to_vote,
          text: 'PUNCH IN',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 164,
      height: 164,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: state == _PunchState.idle ? onPressed : null,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: buildContent(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ButtonLabel({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: Colors.white),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
