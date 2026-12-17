import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/class_model.dart';
import '../../models/session_model.dart';
import '../../repositories/quiz_ai_repository.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/quiz_builder_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/show_message.dart';
import 'live_session_screen.dart';
import 'quiz_builder_screen.dart';

class StartSessionScreen extends StatefulWidget {
  final ClassModel classModel;

  const StartSessionScreen({super.key, required this.classModel});

  @override
  State<StartSessionScreen> createState() => _StartSessionScreenState();
}

class _StartSessionScreenState extends State<StartSessionScreen> {
  String mode = 'punch_in';
  double radius = 50;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SessionViewModel>().captureLocation();
    });
  }

  Future<void> onNextToQuizPressed() async {
    final location = context.read<SessionViewModel>().location!;
    final session = await Navigator.push<SessionModel>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (context) => QuizBuilderViewModel(context.read<QuizAiRepository>()),
          child: QuizBuilderScreen(
            classModel: widget.classModel,
            latitude: location.latitude,
            longitude: location.longitude,
            radius: radius.round(),
          ),
        ),
      ),
    );
    if (session == null || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LiveSessionScreen(session: session)),
    );
  }

  Future<void> onStartPressed() async {
    final viewModel = context.read<SessionViewModel>();
    final location = viewModel.location!;
    final session = await viewModel.startSession(
      classModel: widget.classModel,
      mode: mode,
      latitude: location.latitude,
      longitude: location.longitude,
      radius: radius.round(),
    );
    if (!mounted) return;
    if (session == null) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LiveSessionScreen(session: session)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SessionViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScreenHeader(
                        title: 'Start attendance',
                        subtitle: '${widget.classModel.name} - ${widget.classModel.semester}',
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Attendance mode',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      _ModeCard(
                        icon: Icons.task_alt,
                        title: 'Punch-in',
                        description: 'Students tap once to confirm they are in the room.',
                        selected: mode == 'punch_in',
                        onTap: () => setState(() => mode = 'punch_in'),
                      ),
                      const SizedBox(height: 10),
                      _ModeCard(
                        icon: Icons.help_outline,
                        title: 'Quiz',
                        description: 'Students answer 5 questions to be marked present.',
                        selected: mode == 'quiz',
                        onTap: () => setState(() => mode = 'quiz'),
                      ),
                      const SizedBox(height: 20),
                      _buildRadiusCard(),
                      const SizedBox(height: 20),
                      _buildLocationCard(viewModel),
                      const SizedBox(height: 20),
                      _buildTimeNote(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LoadingButton(
                label: mode == 'quiz' ? 'Next: write 5 questions' : 'Start 2-minute session',
                height: 56,
                loading: viewModel.isLoading,
                onPressed: viewModel.location == null
                    ? null
                    : (mode == 'quiz' ? onNextToQuizPressed : onStartPressed),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadiusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Allowed radius',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                '${radius.round()} m',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blueText,
                ),
              ),
            ],
          ),
          Slider(
            value: radius,
            min: 10,
            max: 200,
            divisions: 190,
            onChanged: (value) => setState(() => radius = value),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('10 m', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text('200 m', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(SessionViewModel viewModel) {
    final location = viewModel.location;
    String details = 'Getting your location...';
    if (location != null) {
      details = '${location.latitude.toStringAsFixed(4)}, '
          '${location.longitude.toStringAsFixed(4)} - '
          'accuracy ${location.accuracy.round()} m';
    } else if (viewModel.locationError != null) {
      details = viewModel.locationError!;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your location',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(details, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          if (viewModel.isCapturing)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else if (location != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.presentBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Captured',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.presentText,
                ),
              ),
            )
          else
            TextButton(
              onPressed: context.read<SessionViewModel>().captureLocation,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.timerBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.schedule, size: 20, color: AppColors.timerText),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'The session stays open for exactly 2 minutes.',
              style: TextStyle(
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

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.paleBlue : AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.softBorder,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.neutralChip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? Colors.white : AppColors.textSoft,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
              if (selected)
                const CircleAvatar(
                  radius: 11,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.check, size: 14, color: Colors.white),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
