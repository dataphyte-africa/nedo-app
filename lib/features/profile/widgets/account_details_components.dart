import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../models/bank_account_details.dart';
import '../models/bank_option.dart';

enum AccountNameStatus { empty, verifying, found, notFound }

class ExistingBankAccountCard extends StatelessWidget {
  const ExistingBankAccountCard({super.key, required this.account});

  final BankAccountDetails account;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 18.h),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F4FA),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AccountValue(
                  label: 'Account Name',
                  value: account.accountName,
                ),
                SizedBox(height: 20.h),
                _AccountValue(label: 'Bank Name', value: account.bankName),
                SizedBox(height: 20.h),
                _AccountValue(
                  label: 'Account number',
                  value: account.maskedAccountNumber,
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Text(
                'Updated on:',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const Spacer(),
              Text(
                _formatAccountDate(account.verifiedAt),
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountValue extends StatelessWidget {
  const _AccountValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 15.sp,
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          value.isEmpty ? '-' : value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

String _formatAccountDate(DateTime? value) {
  if (value == null) return '-';
  final adjusted = toGmtPlusOne(value);
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${adjusted.day} ${months[adjusted.month - 1]} ${adjusted.year}';
}

class AccountBankField extends StatelessWidget {
  const AccountBankField({
    super.key,
    required this.value,
    required this.banks,
    required this.onChanged,
  });

  final BankOption? value;
  final List<BankOption> banks;
  final ValueChanged<BankOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bank name',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 6.h),
        InkWell(
          onTap: () async {
            final selected = await showModalBottomSheet<BankOption>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Colors.transparent,
              barrierColor: Colors.black.withValues(alpha: .18),
              builder: (context) =>
                  BankPickerSheet(banks: banks, selected: value),
            );
            if (selected != null) onChanged(selected);
          },
          borderRadius: BorderRadius.circular(12.r),
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 15.w,
                vertical: 14.h,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              suffixIcon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: const Color(0xFF747E8D),
                size: 24.sp,
              ),
            ),
            child: Text(
              value?.name ?? 'Select bank name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: value == null ? const Color(0xFF98A2B3) : AppColors.text,
                fontSize: 14.sp,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class BankPickerSheet extends StatefulWidget {
  const BankPickerSheet({
    super.key,
    required this.banks,
    required this.selected,
  });

  final List<BankOption> banks;
  final BankOption? selected;

  @override
  State<BankPickerSheet> createState() => _BankPickerSheetState();
}

class _BankPickerSheetState extends State<BankPickerSheet> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final banks = widget.banks
        .where((bank) => bank.name.toLowerCase().contains(query))
        .toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, scrollController) {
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
                        'Select bank',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _SheetCloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 14.h),
                child: TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search bank',
                    hintStyle: TextStyle(
                      color: const Color(0xFF727B8A),
                      fontSize: 14.sp,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: const Color(0xFF727B8A),
                      size: 21.sp,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F5F7),
                    contentPadding: EdgeInsets.symmetric(horizontal: 15.w),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22.r),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 24.h),
                  itemCount: banks.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Color(0xFFE1E5EA)),
                  itemBuilder: (context, index) {
                    final bank = banks[index];
                    return InkWell(
                      onTap: () => Navigator.pop(context, bank),
                      child: Container(
                        constraints: BoxConstraints(minHeight: 60.h),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          bank.name,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 16.sp,
                            height: 1.2,
                          ),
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

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40.r,
      height: 40.r,
      decoration: const BoxDecoration(
        color: Color(0xFFF4F4F4),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: 'Close',
        onPressed: onPressed,
        icon: Icon(
          Icons.close_rounded,
          color: const Color(0xFF555555),
          size: 22.sp,
        ),
      ),
    );
  }
}

class AccountNameStatusCard extends StatelessWidget {
  const AccountNameStatusCard({
    super.key,
    required this.status,
    this.accountName,
  });

  final AccountNameStatus status;
  final String? accountName;

  @override
  Widget build(BuildContext context) {
    final config = switch (status) {
      AccountNameStatus.verifying => (
        icon: const _VerificationSpinner(),
        color: AppColors.primary,
        label: 'Verifying account details',
      ),
      AccountNameStatus.found => (
        icon: _InitialsAvatar(name: accountName ?? ''),
        color: AppColors.primary,
        label: accountName ?? 'Account name shows here',
      ),
      AccountNameStatus.notFound => (
        icon: Icon(
          Icons.warning_amber_rounded,
          color: AppColors.danger,
          size: 18.sp,
        ),
        color: AppColors.danger,
        label: "Can't find account, check details again",
      ),
      AccountNameStatus.empty => (
        icon: Icon(Icons.person_rounded, color: AppColors.primary, size: 18.sp),
        color: AppColors.primary,
        label: 'Account name shows here',
      ),
    };

    return Container(
      height: 48.h,
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13.r),
        border: Border.all(color: const Color(0xFFBFE8FF), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x102BA7DB), blurRadius: 3, spreadRadius: 1),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 28.r,
            height: 28.r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: config.color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: config.icon,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              config.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: config.color,
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationSpinner extends StatelessWidget {
  const _VerificationSpinner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20.r,
      height: 20.r,
      child: CircularProgressIndicator(
        color: AppColors.primary,
        strokeWidth: 2,
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.isEmpty
        ? 'A'
        : parts.take(2).map((part) => part[0]).join().toUpperCase();
    return Text(
      initials,
      style: TextStyle(
        color: AppColors.primary,
        fontSize: 12.sp,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

Future<void> showAccountDetailsSuccessSheet(
  BuildContext context, {
  bool isUpdate = false,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => AccountDetailsSuccessSheet(isUpdate: isUpdate),
  );
}

class AccountDetailsSuccessSheet extends StatelessWidget {
  const AccountDetailsSuccessSheet({super.key, this.isUpdate = false});

  final bool isUpdate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F4F4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, size: 22.sp),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Image.asset(
              'assets/images/election_update_success.png',
              width: 150.w,
              height: 120.h,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 18.h),
            Text(
              isUpdate ? 'Account Details updated' : 'Account Details added',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 22.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              isUpdate
                  ? 'You have successfully updated your account details. Your payment will now be deposited to the new details provided'
                  : 'You have successfully added your account details. Your payment will now be deposited to the new details provided',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 15.sp,
                height: 1.45,
              ),
            ),
            SizedBox(height: 28.h),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: Size.fromHeight(52.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text('Okay', style: TextStyle(fontSize: 15.sp)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
