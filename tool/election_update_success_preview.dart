import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/features/election_update/widgets/election_update_success_sheet.dart';

void main() {
  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const _SuccessPreview(),
      ),
    ),
  );
}

class _SuccessPreview extends StatefulWidget {
  const _SuccessPreview();

  @override
  State<_SuccessPreview> createState() => _SuccessPreviewState();
}

class _SuccessPreviewState extends State<_SuccessPreview> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showElectionUpdateSuccessSheet(
        context,
        reportTitle: 'Pre-Election Updates',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: Color(0xFFF8FAFC));
  }
}
