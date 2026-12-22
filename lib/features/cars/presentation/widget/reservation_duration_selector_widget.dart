import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/core/utils/reservation_duration.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

/// Lets the user/representative choose the reservation window dynamically.
/// The selected [Duration] is used for the booking request, countdown timer
/// and localized duration labels.
class ReservationDurationSelectorWidget extends StatelessWidget {
  final Duration selectedDuration;
  final ValueChanged<Duration> onChanged;
  final List<Duration> options;

  const ReservationDurationSelectorWidget({
    super.key,
    required this.selectedDuration,
    required this.onChanged,
    this.options = ReservationDurations.selectable,
  });

  @override
  Widget build(BuildContext context) {
    final minDuration = options.isEmpty
        ? ReservationDurations.agentIndividualDefault
        : options.reduce((a, b) => a < b ? a : b);
    final maxDuration = options.isEmpty
        ? ReservationDurations.agentBankDefault
        : options.reduce((a, b) => a > b ? a : b);
    final minDays = minDuration.inDays;
    final maxDays = maxDuration.inDays;
    final availableOptions = {
      ...options,
      if (selectedDuration >= minDuration && selectedDuration <= maxDuration)
        selectedDuration,
    }.toList()..sort((a, b) => a.compareTo(b));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.timer_outlined,
              size: 16.sp,
              color: AppColor.primaryColor(context),
            ),
            Gap(6.w),
            Text(
              AppLocaleKey.reservationDurationLabel.tr(),
              style: AppTextStyle.bodySmall(context).copyWith(
                fontWeight: FontWeight.w800,
                color: AppColor.blackTextColor(context),
              ),
            ),
          ],
        ),
        Gap(8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: availableOptions.map((duration) {
            final isSelected = duration == selectedDuration;
            return GestureDetector(
              key: ValueKey('reservation-duration-${duration.inMinutes}'),
              onTap: () => onChanged(duration),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColor.primaryColor(context)
                      : AppColor.scaffoldColor(context),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: isSelected
                        ? AppColor.primaryColor(context)
                        : AppColor.borderColor(context).withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  duration.inMinutes > 0 &&
                          duration.inMinutes % Duration.minutesPerDay == 0
                      ? ReservationDurationLabel.formatDays(duration.inDays)
                      : ReservationDurationLabel.format(duration),
                  style: AppTextStyle.bodySmall(context).copyWith(
                    color: isSelected
                        ? AppColor.whiteColor(context)
                        : AppColor.blackTextColor(
                            context,
                          ).withValues(alpha: 0.75),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        Gap(8.h),
        Text(
          AppLocaleKey.reservationAllowedRange.tr(
            namedArgs: {'min': '$minDays', 'max': '$maxDays'},
          ),
          style: AppTextStyle.bodySmall(context).copyWith(
            color: AppColor.greyColor(context),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
