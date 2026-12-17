import 'dart:developer';

import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/custom_widgets/custom_toast/custom_toast.dart';
import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/routes/routes_name.dart';
import 'package:car/core/services/deep_link_service.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/utils/common_methods.dart';
import 'package:car/core/utils/navigator_methods.dart';
import 'package:car/features/auth/presentation/view/cubit/auth_cubit.dart';
import 'package:car/features/auth/presentation/view/screen/widget/custom_FormL_login_widget.dart';
import 'package:car/features/home/presentation/view/screen/main_layout.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});
  final _formKey = GlobalKey<FormState>();
  void _onClose(BuildContext context) {
    HiveMethods.updateIsGuest(true);
    NavigatorMethods.pushNamedAndRemoveUntil(context, RoutesName.mainLayout);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AuthCubit>();
    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _onClose(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColor.scaffoldColor(context),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AppColor.secondAppColor(context),
                AppColor.gradientSecondaryColor(context),
                AppColor.primaryColor(context).withValues(alpha: 0.1),
              ],
            ),
          ),
          child: BlocConsumer<AuthCubit, AuthState>(
            listener: (context, state) {
              if (state.loginStatus.isSuccess) {
                CommonMethods.showToast(
                  message: AppLocaleKey.loginSuccess.tr(),
                  type: ToastType.success,
                );
                if (HiveMethods.isUserRole()) {
                  MainLayout.tabIndex.value = 0;
                  NavigatorMethods.pushNamedAndRemoveUntil(context, RoutesName.mainLayout);
                } else if (HiveMethods.isAgentRole()) {
                  NavigatorMethods.pushReplacementNamed(context, RoutesName.agentDashboard);
                } else {
                  NavigatorMethods.pushReplacementNamed(context, RoutesName.adminDashboard);
                }

                // Replay a deep link that was deferred because login was
                // required. No-op when there is no pending link.
                Future<void>.delayed(const Duration(milliseconds: 600), () {
                  DeepLinkService.flushPendingAfterLogin();
                });
              }
              if (state.loginStatus.isFailure) {
                log(state.loginStatus.error?.toString() ?? 'Login failed');
                final error = state.loginStatus.error ?? 'Login failed';
                CommonMethods.showToast(message: error, type: ToastType.error);
              }
            },
            builder: (context, state) {
              return SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.topStart,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _onClose(context),
                              borderRadius: BorderRadius.circular(20.r),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 14.w),
                                decoration: BoxDecoration(
                                  color: AppColor.primaryColor(context).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: AppColor.primaryColor(context).withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      AppLocaleKey.skip.tr(),
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColor.primaryColor(context),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.sp,
                                      ),
                                    ),
                                    Gap(4.w),
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 11.sp,
                                      color: AppColor.primaryColor(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        CustomFormLoginWidget(formKey: _formKey, cubit: cubit),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
