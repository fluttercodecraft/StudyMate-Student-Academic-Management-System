import 'dart:async';
import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/models/quiz.dart';

/// Timed multiple-choice quiz runner extracted from [QuizzesScreen].
class QuizPlayScreen extends StatefulWidget {
  final QuizModel quiz;

  const QuizPlayScreen({super.key, required this.quiz});

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late final List<QuizQuestionModel> _questions;
  late final List<int?> _answers;
  late int _secondsLeft;

  Timer? _timer;
  int _index = 0;
  int _score = 0;
  int _resultTotal = 0;
  bool _finished = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _questions = widget.quiz.questions;
    _resultTotal = _questions.length;
    _answers = List<int?>.filled(_questions.length, null);

    final minutes = widget.quiz.durationMinutes;
    _secondsLeft = (minutes > 0 ? minutes : 10) * 60;

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
        _submit();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _submit() async {
    if (_finished || _saving) return;
    _timer?.cancel();
    setState(() => _saving = true);

    try {
      // The client sends selected option indexes only. The database calculates
      // the score using the hidden correctIndex values.
      final response = await SupabaseService.client.rpc(
        'submit_quiz_attempt',
        params: {
          'p_quiz_id': widget.quiz.id,
          'p_answers': _answers,
        },
      );

      final dynamic first = response is List
          ? (response.isNotEmpty ? response.first : null)
          : response;
      if (first is! Map) {
        throw const AuthException('The server did not return a quiz result.');
      }
      final row = Map<String, dynamic>.from(first);
      if (!mounted) return;
      setState(() {
        _score = int.tryParse(row['score']?.toString() ?? '') ?? 0;
        _resultTotal = int.tryParse(row['total']?.toString() ?? '') ??
            _questions.length;
        _saving = false;
        _finished = true;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      UiHelper.showSnackBar(context, e.message, isSuccess: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      UiHelper.showSnackBar(
        context,
        'Could not submit your quiz. Please check your connection and retry.',
        isSuccess: false,
      );
    }
  }

  Future<void> _confirmSubmit() async {
    final unanswered = _answers.where((a) => a == null).length;
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Submit quiz?',
      message: unanswered == 0
          ? 'You answered every question.'
          : 'You have $unanswered unanswered question${unanswered == 1 ? '' : 's'}.',
      confirmLabel: 'Submit',
      cancelLabel: 'Keep going',
    );
    if (ok) _submit();
  }

  Future<bool> _confirmLeave() async {
    return UiHelper.confirmDialog(
      context,
      title: 'Leave quiz?',
      message:
          'Your answers will be lost and the quiz will not be submitted.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
      isDestructive: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            AppGradientHeader(title: 'Quiz'),
            Expanded(
              child: EmptyState(
                icon: Icons.help_outline_rounded,
                title: 'No questions',
                message: 'This quiz has no questions yet.',
              ),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: _finished,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _confirmLeave();
        if (shouldLeave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: _finished ? _resultView() : _questionView(),
      ),
    );
  }

  Widget _questionView() {
    final q = _questions[_index];
    final options = q.options;
    final isLast = _index == _questions.length - 1;
    final lowTime = _secondsLeft <= 60;

    return Column(
      children: [
        AppGradientHeader(
          title: widget.quiz.title.isEmpty ? 'Quiz' : widget.quiz.title,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: lowTime ? AppColors.errorDark : Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.surface,
                  size: 16,
                ),
                const SizedBox(width: 5),
                Text(
                  _clock,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Question ${_index + 1} of ${_questions.length}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_answers.where((a) => a != null).length} answered',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_index + 1) / _questions.length,
                    minHeight: 6,
                    backgroundColor: AppColors.progressTrackAlt,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 22),
                AppCard(
                  padding: const EdgeInsets.all(18),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(
                      q.question,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < options.length; i++) _option(i, options[i]),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
            child: Row(
              children: [
                if (_index > 0)
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () => setState(() => _index--),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Previous'),
                      ),
                    ),
                  ),
                if (_index > 0) const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: isLast ? 'Submit' : 'Next',
                    height: 50,
                    borderRadius: 14,
                    backgroundColor:
                        isLast ? AppColors.success : AppColors.primary,
                    isLoading: _saving,
                    onPressed:
                        isLast ? _confirmSubmit : () => setState(() => _index++),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _option(int i, dynamic text) {
    final selected = _answers[_index] == i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => setState(() => _answers[_index] = i),
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderLight,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surfaceInput,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  'ABCD'[i % 4],
                  style: TextStyle(
                    color: selected
                        ? AppColors.surface
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text.toString(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultView() {
    final total = _resultTotal;
    final percent = total == 0 ? 0 : (_score * 100 / total).round();
    final good = percent >= 50;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: good ? AppColors.successLight : AppColors.errorLight,
                ),
                child: Center(
                  child: Text(
                    '$_score/$total',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: good ? AppColors.successDark : AppColors.errorDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                good ? 'Great job!' : 'Keep practising!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You scored $percent% on ${widget.quiz.title.isEmpty ? 'this quiz' : widget.quiz.title}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 30),
              AppButton(
                label: 'Done',
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

