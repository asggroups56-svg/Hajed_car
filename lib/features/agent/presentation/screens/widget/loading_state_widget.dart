import 'package:car/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, required this.context});
  final BuildContext context;

  @override
  Widget build(BuildContext ctx) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, _) => _ShimmerCard(),
              childCount: 5,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColor.cardColor(context),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColor.borderColor(context).withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [_box(context, 80.w, 24.h), _box(context, 70.w, 24.h)],
          ),
          Gap(14.h),
          Divider(height: 1, color: AppColor.borderColor(context).withValues(alpha: 0.12)),
          Gap(14.h),
          Row(
            children: [
              _box(context, 42.w, 42.h, circle: true),
              Gap(12.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _box(context, 50.w, 11.h),
                  Gap(6.h),
                  _box(context, 140.w, 15.h),
                ],
              ),
            ],
          ),
          Gap(12.h),
          Row(
            children: [
                Expanded(child: _box(context, double.infinity, 34.h)),
              Gap(8.w),
                Expanded(child: _box(context, double.infinity, 34.h)),
            ],
          ),
          Gap(8.h),
          _box(context, double.infinity, 34.h),
          Gap(12.h),
          _box(context, double.infinity, 48.h),
        ],
      ),
    );
  }

  Widget _box(BuildContext context, double w, double h, {bool circle = false}) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColor.borderColor(context).withValues(alpha: 0.45),
        borderRadius: circle ? BorderRadius.circular(100) : BorderRadius.circular(8.r),
      ),
    );
  }
}
