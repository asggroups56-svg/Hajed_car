import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/routes/routes_name.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/features/admin/presentation/screen/widgets/header_action_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class HeaderAdminDashboardWidget extends StatelessWidget {
  const HeaderAdminDashboardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocaleKey.centralDashboard.tr(),
                style: AppTextStyle.titleMedium(context).copyWith(
                  color: AppColor.blackTextColor(context),
                  fontWeight: FontWeight.w900,
                  fontSize: 22.sp,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Gap(4.h),
              Text(
                AppLocaleKey.performanceSummary.tr(),
                style: AppTextStyle.bodySmall(context).copyWith(
                  color: AppColor.blackTextColor(context).withValues(alpha: (0.4)),
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Gap(16.w),
        Row(
          children: [
            // HeaderActionWidget(
            //   icon: Icons.notifications_none_rounded,
            //   color: AppColor.primaryColor(context),
            //   onTap: () => Navigator.pushNamed(context, RoutesName.adminNotifications),
            // ),
            // Gap(12.w),
            HeaderActionWidget(
              icon: Icons.logout_rounded,
              color: AppColor.redColor(context),
              onTap: () {
                HiveMethods.deleteToken();
                HiveMethods.updateRole('user');
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  RoutesName.loginScreen,
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
