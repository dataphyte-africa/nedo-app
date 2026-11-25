import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/auth_back_button.dart';
import '../models/bank_account_details.dart';
import '../models/bank_option.dart';
import '../providers/account_details_provider.dart';
import '../widgets/account_details_components.dart';

class AccountDetailsScreen extends ConsumerStatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  ConsumerState<AccountDetailsScreen> createState() =>
      _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  final accountNumberController = TextEditingController();
  BankOption? selectedBank;
  AccountNameStatus accountNameStatus = AccountNameStatus.empty;
  String? accountName;
  bool saving = false;
  int verificationRequest = 0;
  bool editingExisting = false;
  BankAccountDetails? cachedAccount;

  @override
  void initState() {
    super.initState();
    cachedAccount = ref.read(authControllerProvider).user?.bankAccount;
  }

  @override
  void dispose() {
    accountNumberController.dispose();
    super.dispose();
  }

  void _selectBank(BankOption bank) {
    setState(() {
      selectedBank = bank;
      accountNameStatus = AccountNameStatus.empty;
      accountName = null;
    });
    _verifyWhenReady();
  }

  void _onAccountNumberChanged(String value) {
    if (value.trim().length < 10) {
      verificationRequest++;
      if (accountNameStatus != AccountNameStatus.empty || accountName != null) {
        setState(() {
          accountNameStatus = AccountNameStatus.empty;
          accountName = null;
        });
      }
      return;
    }
    _verifyWhenReady();
  }

  void _verifyWhenReady() {
    if (selectedBank == null ||
        accountNumberController.text.trim().length != 10) {
      return;
    }
    _verifyAccount();
  }

  Future<void> _verifyAccount() async {
    final request = ++verificationRequest;
    setState(() {
      accountNameStatus = AccountNameStatus.verifying;
      accountName = null;
    });

    try {
      final account = await ref
          .read(accountDetailsRepositoryProvider)
          .resolve(
            bankCode: selectedBank!.code,
            accountNumber: accountNumberController.text.trim(),
          );
      if (!mounted || request != verificationRequest) return;
      if (account.accountName.trim().isEmpty) {
        setState(() => accountNameStatus = AccountNameStatus.notFound);
        return;
      }
      setState(() {
        accountName = account.accountName;
        accountNameStatus = AccountNameStatus.found;
      });
    } catch (_) {
      if (mounted && request == verificationRequest) {
        setState(() => accountNameStatus = AccountNameStatus.notFound);
      }
    }
  }

  Future<void> _addAccount() async {
    if (selectedBank == null) {
      AppToast.info(context, 'Select a bank name to continue.');
      return;
    }
    if (accountNumberController.text.trim().length != 10) {
      AppToast.info(context, 'Enter a valid 10-digit account number.');
      return;
    }
    if (accountNameStatus == AccountNameStatus.verifying) {
      AppToast.info(context, 'Wait while we verify your account details.');
      return;
    }
    if (accountNameStatus != AccountNameStatus.found) {
      AppToast.error(context, 'We could not verify this account.');
      return;
    }

    setState(() => saving = true);
    try {
      final account = await ref
          .read(accountDetailsRepositoryProvider)
          .add(
            bankCode: selectedBank!.code,
            accountNumber: accountNumberController.text.trim(),
          );
      await ref.read(authControllerProvider.notifier).setBankAccount(account);
      cachedAccount = account;
      if (!mounted) return;
      await showAccountDetailsSuccessSheet(context, isUpdate: editingExisting);
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _editExistingAccount(BankAccountDetails account) {
    final banks = ref.read(banksProvider).valueOrNull ?? supportedBanks;
    BankOption? bank;
    for (final option in banks) {
      if (option.code == account.bankCode) {
        bank = option;
        break;
      }
    }
    setState(() {
      editingExisting = true;
      selectedBank =
          bank ?? BankOption(code: account.bankCode, name: account.bankName);
      accountNumberController.text = account.accountNumber;
      accountName = account.accountName;
      accountNameStatus = AccountNameStatus.found;
    });
  }

  @override
  Widget build(BuildContext context) {
    final existingAccount =
        ref.watch(authControllerProvider).user?.bankAccount ?? cachedAccount;
    final showingExistingAccount = existingAccount != null && !editingExisting;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 0),
              child: SizedBox(
                height: 40.h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AuthBackButton(onPressed: () => context.pop()),
                    ),
                    Text(
                      'Account details',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 24.h),
                children: [
                  Text(
                    'Account Details',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    showingExistingAccount
                        ? 'Your payment will be deposited to this\naccount details'
                        : 'Add your account details below, this is where\nwe will send your payout to',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 16.sp,
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: 34.h),
                  if (showingExistingAccount)
                    ExistingBankAccountCard(account: existingAccount)
                  else ...[
                    AccountBankField(
                      value: selectedBank,
                      banks:
                          ref.watch(banksProvider).valueOrNull ??
                          supportedBanks,
                      onChanged: _selectBank,
                    ),
                    SizedBox(height: 26.h),
                    AppTextField(
                      label: 'Account number',
                      controller: accountNumberController,
                      labelAbove: true,
                      hintText: 'Input account number',
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onChanged: _onAccountNumberChanged,
                    ),
                    SizedBox(height: 26.h),
                    Text(
                      'Account name',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    AccountNameStatusCard(
                      status: accountNameStatus,
                      accountName: accountName,
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 18.h),
                child: AppButton(
                  label: showingExistingAccount
                      ? 'Update account details'
                      : editingExisting
                      ? 'Update account details'
                      : 'Add account',
                  loading: saving,
                  onPressed: showingExistingAccount
                      ? () => _editExistingAccount(existingAccount)
                      : _addAccount,
                  height: 52,
                  elevation: 5,
                  shadowColor: const Color(0x350284C7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
