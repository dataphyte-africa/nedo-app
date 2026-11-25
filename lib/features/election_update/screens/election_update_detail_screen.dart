import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/empty_state.dart';
import '../../incident/models/incident_submission.dart';
import '../models/questionnaire.dart';

class ElectionUpdateDetailScreen extends StatelessWidget {
  const ElectionUpdateDetailScreen({super.key, required this.submission});

  final IncidentSubmission? submission;

  @override
  Widget build(BuildContext context) {
    final item = submission;
    if (item == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(
          child: EmptyState(
            icon: Icons.event_note_outlined,
            title: 'Update details unavailable',
          ),
        ),
      );
    }

    final answeredQuestions = item.questionnaireQuestions
        .where(
          (question) =>
              item.questionnaireAnswers[question.index]?.hasAnswer == true,
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 0),
              child: _UpdateDetailHeader(
                title: _phaseTitle(item.phase),
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 28.h),
                children: [
                  if (answeredQuestions.isEmpty)
                    _FallbackUpdateDetails(item: item)
                  else
                    for (
                      var index = 0;
                      index < answeredQuestions.length;
                      index++
                    ) ...[
                      _QuestionDetailSection(
                        question: answeredQuestions[index],
                        answer:
                            item.questionnaireAnswers[answeredQuestions[index]
                                .index],
                        submittedAt: item.incidenceTime,
                        fallbackDescription: item.description,
                        fallbackEvidence: item.mediaUrls,
                      ),
                      if (index < answeredQuestions.length - 1)
                        SizedBox(height: 26.h),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpdateDetailHeader extends StatelessWidget {
  const _UpdateDetailHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(12.r),
            child: Container(
              width: 42.r,
              height: 42.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .04),
                    blurRadius: 10.r,
                    offset: Offset(0, 4.h),
                  ),
                ],
              ),
              child: Icon(Icons.chevron_left_rounded, size: 25.sp),
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(width: 42.r),
      ],
    );
  }
}

class _QuestionDetailSection extends StatelessWidget {
  const _QuestionDetailSection({
    required this.question,
    required this.answer,
    required this.submittedAt,
    required this.fallbackDescription,
    required this.fallbackEvidence,
  });

  final QuestionnaireQuestion question;
  final QuestionnaireAnswerDraft? answer;
  final String submittedAt;
  final String fallbackDescription;
  final List<String> fallbackEvidence;

  @override
  Widget build(BuildContext context) {
    final description = answer?.description.trim().isNotEmpty == true
        ? answer!.description.trim()
        : fallbackDescription.trim();
    final evidence = answer?.evidencePaths.isNotEmpty == true
        ? answer!.evidencePaths
        : fallbackEvidence;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUESTION ${question.index + 1}',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 13.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          question.wording,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
        SizedBox(height: 24.h),
        if (question.type == 'time') ...[
          _TimeStampCard(
            submittedAt: submittedAt,
            time: _answerText(question, answer),
          ),
          SizedBox(height: 16.h),
        ] else ...[
          _AnswerCard(value: _answerText(question, answer)),
          SizedBox(height: 16.h),
        ],
        if (description.isNotEmpty) ...[
          _DescriptionCard(description: description),
          SizedBox(height: 18.h),
        ],
        if (evidence.isNotEmpty) ...[
          Text(
            'Evidence attachment ',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            '(optional)',
            style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 10.w,
            runSpacing: 10.h,
            children: [
              for (final path in evidence) _UpdateEvidencePreview(path: path),
            ],
          ),
        ],
      ],
    );
  }
}

class _TimeStampCard extends StatelessWidget {
  const _TimeStampCard({required this.submittedAt, required this.time});

  final String submittedAt;
  final String time;

  @override
  Widget build(BuildContext context) {
    final date = parseApiDateTime(submittedAt);
    return _DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Time stamp',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 18.h),
          _DetailRow(
            label: 'Date',
            value: date == null ? '-' : _dateOnly(date),
          ),
          SizedBox(height: 16.h),
          _DetailRow(
            label: 'Time',
            value: time.isEmpty ? '-' : _formatTime(time),
          ),
        ],
      ),
    );
  }
}

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            description,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 14.sp,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      child: _DetailRow(label: 'Answer', value: value),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: child,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
          ),
        ),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _UpdateEvidencePreview extends StatelessWidget {
  const _UpdateEvidencePreview({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11.r),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: Image.network(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(6.w, 6.h, 6.w, 4.h),
            child: Text(
              _fileName(path),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.text, fontSize: 12.sp),
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackUpdateDetails extends StatelessWidget {
  const _FallbackUpdateDetails({required this.item});

  final IncidentSubmission item;

  @override
  Widget build(BuildContext context) {
    final description = item.description.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (description.isNotEmpty)
          _DescriptionCard(description: description)
        else
          const Text('No response details available.'),
        if (item.mediaUrls.isNotEmpty) ...[
          SizedBox(height: 18.h),
          Text(
            'Evidence attachment (optional)',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8.h),
          for (final path in item.mediaUrls) _UpdateEvidencePreview(path: path),
        ],
      ],
    );
  }
}

String _phaseTitle(String phase) {
  switch (phase.trim().toLowerCase()) {
    case 'during':
      return 'Election Process Updates';
    case 'post':
      return 'Post-Election Updates';
    case 'pre':
    default:
      return 'Pre-Election Updates';
  }
}

String _answerText(
  QuestionnaireQuestion question,
  QuestionnaireAnswerDraft? answer,
) {
  final value = answer?.value;
  if (value == null) return '-';
  if (question.type == 'single_choice') {
    final index = int.tryParse(value.toString());
    if (index != null && index >= 0 && index < question.options.length) {
      return question.options[index];
    }
  }
  if (question.type == 'multiple_choice' && value is List) {
    return value
        .map((item) {
          final index = int.tryParse(item.toString());
          return index != null && index >= 0 && index < question.options.length
              ? question.options[index]
              : item.toString();
        })
        .join(', ');
  }
  return value.toString();
}

String _dateOnly(DateTime value) {
  final adjusted = toGmtPlusOne(value);
  return '${adjusted.day.toString().padLeft(2, '0')}/${adjusted.month.toString().padLeft(2, '0')}/${adjusted.year}';
}

String _formatTime(String value) {
  return formatTimeString(value);
}

String _fileName(String path) {
  final uri = Uri.tryParse(path);
  final name = uri?.pathSegments.lastOrNull ?? path.split('/').last;
  return name.isEmpty ? 'media' : name;
}
