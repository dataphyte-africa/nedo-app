import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/election_report/models/offline_submission.dart';

class SubmissionStatusBadge extends StatelessWidget {
  const SubmissionStatusBadge(this.status, {super.key});
  final SubmissionStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      SubmissionStatus.submitted => AppColors.success,
      SubmissionStatus.offline => AppColors.warning,
      SubmissionStatus.syncing => AppColors.primary,
      SubmissionStatus.failed => AppColors.danger,
    };
    final label = status.name[0].toUpperCase() + status.name.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
