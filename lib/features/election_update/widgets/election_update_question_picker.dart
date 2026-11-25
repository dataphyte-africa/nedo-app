import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../models/questionnaire.dart';

class ElectionUpdateQuestionPicker extends StatefulWidget {
  const ElectionUpdateQuestionPicker({
    super.key,
    required this.questions,
    required this.answers,
    required this.selectedIndex,
  });

  final List<QuestionnaireQuestion> questions;
  final Map<int, QuestionnaireAnswerDraft> answers;
  final int selectedIndex;

  @override
  State<ElectionUpdateQuestionPicker> createState() =>
      _ElectionUpdateQuestionPickerState();
}

class _ElectionUpdateQuestionPickerState
    extends State<ElectionUpdateQuestionPicker> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final visible = widget.questions.asMap().entries.where((entry) {
      return query.isEmpty || entry.value.wording.toLowerCase().contains(query);
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 16.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Choose a question',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4F4F4),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.close_rounded,
                          color: AppColors.muted,
                          size: 22.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 12.h),
                child: TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search question',
                    prefixIcon: Icon(Icons.search_rounded, size: 21.sp),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final entry = visible[index];
                    final questionIndex = entry.key;
                    final question = entry.value;
                    final answer = widget.answers[question.index];
                    final answered = answer?.hasAnswer == true;
                    final saved = !answered && answer?.hasDraftContent == true;
                    final selected = questionIndex == widget.selectedIndex;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12.r),
                      onTap: () => Navigator.pop(context, questionIndex),
                      child: Container(
                        constraints: BoxConstraints(minHeight: 48.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFF0F4F8)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                question.wording,
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 16.sp,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            _QuestionPickerStatus(
                              answered: answered,
                              saved: saved,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuestionPickerStatus extends StatelessWidget {
  const _QuestionPickerStatus({required this.answered, required this.saved});

  final bool answered;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24.r,
      height: 24.r,
      decoration: BoxDecoration(
        color: answered
            ? AppColors.success
            : saved
            ? const Color(0xFFF97316)
            : Colors.transparent,
        shape: BoxShape.circle,
        border: answered || saved
            ? null
            : Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: answered || saved
          ? Icon(
              saved && !answered ? Icons.bookmark_rounded : Icons.check_rounded,
              color: Colors.white,
              size: 16.sp,
            )
          : null,
    );
  }
}
