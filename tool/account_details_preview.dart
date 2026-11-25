import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/features/profile/models/bank_option.dart';
import 'package:election_contributor/features/profile/providers/account_details_provider.dart';
import 'package:election_contributor/features/profile/screens/account_details_screen.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [banksProvider.overrideWith((ref) async => supportedBanks)],
      child: ScreenUtilInit(
        designSize: const Size(428, 926),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const AccountDetailsScreen(),
        ),
      ),
    ),
  );
}
