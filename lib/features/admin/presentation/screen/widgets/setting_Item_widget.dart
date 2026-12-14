import 'package:animate_do/animate_do.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SettingItemWidget extends StatelessWidget {
  const SettingItemWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final baseColor = AppColor.blackTextColor(context);
    return FadeInUp(
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: (0.03)),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: baseColor.withValues(alpha: (0.05))),
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
          onTap: onTap,
          leading: Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: (0.05)),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: baseColor, size: 20.sp),
          ),
          title: Text(
            title,
            style: AppTextStyle.bodyMedium(
              context,
            ).copyWith(color: baseColor, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            subtitle,
            style: AppTextStyle.bodySmall(context).copyWith(
              color: baseColor.withValues(alpha: (0.4)),
              fontSize: 11.sp,
            ),
          ),
          trailing: Icon(Icons.chevron_left_rounded, color: baseColor.withValues(alpha: (0.2))),
        ),
        ),
      ),
    );
  }
}
