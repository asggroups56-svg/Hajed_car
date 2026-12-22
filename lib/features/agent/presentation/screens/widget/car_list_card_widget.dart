import 'package:car/core/custom_widgets/custom_image/custom_network_image.dart';
import 'package:car/core/custom_widgets/custom_sar_text.dart';
import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/services/deep_link_service.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/core/utils/date_time_parts.dart';
import 'package:car/features/agent/data/model/agent_models.dart';
import 'package:car/features/cars/presentation/widget/full_image_gallery_screen.dart';
import 'package:car/features/home/data/model/brand_cars_data_model.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class CarListCard extends StatelessWidget {
  final AgentCar car;
  final VoidCallback? onTap;

  const CarListCard({super.key, required this.car, this.onTap});

  @override
  Widget build(BuildContext context) {
    final availabilityColor = car.getAvailabilityColor(context);
    final double priceWithVat = car.priceWithVat;
    final lpoDateTime = DateTimeParts.split(car.lpoDate);
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: AppColor.cardColor(context),
        margin: EdgeInsets.only(bottom: 18.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28.r)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// =========================
            /// Car Image
            /// =========================
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28.r),
                    topRight: Radius.circular(28.r),
                  ),
                  child: GestureDetector(
                    onTap: () {
                      final images = <String>[
                        if (car.imageUrl.trim().isNotEmpty) car.imageUrl.trim(),
                        ...car.extraImages.where(
                          (e) => e.trim().isNotEmpty && e.trim() != car.imageUrl.trim(),
                        ),
                      ];
                      if (images.isEmpty) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullImageGalleryScreen(
                            images: images,
                            initialIndex: 0,
                            car: GetBrandCarsDataModel(
                              groupCode: 0,
                              groupName: car.brand,
                              grName: car.brand,
                              groupParent: 0,
                              groupLevel: 0,
                              itemCode: car.id,
                              itemType: 0,
                              itemName: car.name,
                              groupCode1: 0,
                              storeCode: '',
                              carStatus: 1,
                              carType: 0,
                              chassisNo: car.chassisNo,
                              bodyColor: car.color,
                              transmission: 0,
                              cylinder: '',
                              powerHourse: '',
                              fuelCapacity: '',
                              fuelType: '',
                              seatNo: 0,
                              doorNo: 0,
                              addType: 0,
                              colorCode: 0,
                              makeYear: int.tryParse(car.year.toString()) ?? 0,
                              notifyType: 0,
                              supplierCd: 0,
                              buyDate: '',
                              trNo: 0,
                              reasonId: 0,
                              mobileShow: true,
                              carImage: car.imageUrl,
                              color: car.color,
                              price: car.price.toString(),
                            ),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 200.h,
                      width: double.infinity,
                      color: AppColor.blueColor(context).withValues(alpha: 0.05),

                      child: car.imageUrl.trim().isNotEmpty
                          ? CustomNetworkImage(
                              imageUrl: car.imageUrl,
                              width: double.infinity,
                              height: 200.h,
                              fit: BoxFit.cover,
                            )
                          : Icon(
                              Icons.directions_car_filled_rounded,
                              size: 90.sp,
                              color: AppColor.blueColor(context).withValues(alpha: .35),
                            ),
                    ),
                  ),
                ),

                Positioned(
                  top: 14.h,
                  left: 14.w,
                  child: GestureDetector(
                    onTap: () => DeepLinkService.shareAgentCar(car),
                    child: Container(
                      padding: EdgeInsets.all(7.w),
                      decoration: BoxDecoration(
                        color: AppColor.cardColor(context).withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 6),
                        ],
                      ),
                      child: Icon(
                        Icons.share_outlined,
                        size: 16.sp,
                        color: AppColor.blackTextColor(context),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14.h,
                  right: 14.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: availabilityColor,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      car.availabilityLabel,
                      style: AppTextStyle.bodySmall(
                        context,
                      ).copyWith(color: AppColor.whiteColor(context), fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: EdgeInsets.all(18.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Brand
                  Text(
                    car.brand,
                    style: AppTextStyle.bodySmall(
                      context,
                    ).copyWith(color: AppColor.greyColor(context), fontWeight: FontWeight.w700),
                  ),

                  Gap(6.h),

                  /// Car Name
                  Text(
                    car.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColor.blackTextColor(context),
                    ),
                  ),

                  Gap(14.h),

                  /// Price
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8.w,
                    runSpacing: 4.h,
                    children: [
                      ValueWithCurrencyIcon(
                        text:
                            '${NumberFormat('#,###').format(priceWithVat)} ${AppLocaleKey.sar.tr()}',
                        textStyle: AppTextStyle.bodyLarge(context).copyWith(
                          color: AppColor.blueColor(context),
                          fontWeight: FontWeight.w900,
                          fontSize: 22.sp,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: AppColor.blueColor(context).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          'شامل الضريبة واللوحات',
                          style: TextStyle(
                            color: AppColor.blueColor(context),
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  Gap(18.h),

                  /// Specs
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      _SpecChip(icon: Icons.calendar_month_rounded, text: car.year),
                      _SpecChip(icon: Icons.numbers, text: '${car.mileage} '),
                      _SpecChip(icon: Icons.palette_outlined, text: car.color),
                      if (car.storeName != null && car.storeName!.trim().isNotEmpty)
                        _SpecChip(icon: Icons.store_rounded, text: car.storeName!),
                    ],
                  ),

                  Gap(20.h),

                  /// Reservation Info (only for reserved cars)
                  if (car.availability == CarAvailability.reserved) ...[
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: AppColor.orangeColor(context).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColor.orangeColor(context).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (car.customerName.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.person_rounded,
                                  size: 14.sp,
                                  color: AppColor.orangeColor(context),
                                ),
                                Gap(6.w),
                                Expanded(
                                  child: Text(
                                    '${AppLocaleKey.customer.tr()}: ${car.customerName}',
                                    style: AppTextStyle.bodySmall(context).copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.blackTextColor(context),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          if (car.customerName.isNotEmpty && car.reservedName.isNotEmpty) Gap(6.h),
                          if (car.reservedName.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.badge_rounded,
                                  size: 14.sp,
                                  color: AppColor.greyColor(context),
                                ),
                                Gap(6.w),
                                Expanded(
                                  child: Text(
                                    '${AppLocaleKey.representative.tr()}: ${car.reservedName}',
                                    style: AppTextStyle.bodySmall(context).copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColor.greyColor(context),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          if (car.lpoNo.isNotEmpty) ...[
                            if (car.customerName.isNotEmpty || car.reservedName.isNotEmpty)
                              Gap(6.h),
                            Row(
                              children: [
                                Icon(
                                  Icons.confirmation_number_rounded,
                                  size: 14.sp,
                                  color: AppColor.orangeColor(context),
                                ),
                                Gap(6.w),
                                Expanded(
                                  child: Text(
                                    'رقم الحجز: ${car.lpoNo}',
                                    style: AppTextStyle.bodySmall(context).copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.blackTextColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (lpoDateTime.hasDate) ...[
                            if (car.customerName.isNotEmpty ||
                                car.reservedName.isNotEmpty ||
                                car.lpoNo.isNotEmpty)
                              Gap(6.h),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_month_rounded,
                                  size: 14.sp,
                                  color: AppColor.orangeColor(context),
                                ),
                                Gap(6.w),
                                Expanded(
                                  child: Text(
                                    '${AppLocaleKey.reservationDate.tr()} ${lpoDateTime.date}',
                                    style: AppTextStyle.bodySmall(context).copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.blackTextColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (lpoDateTime.hasTime) ...[
                            Gap(6.h),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 14.sp,
                                  color: AppColor.orangeColor(context),
                                ),
                                Gap(6.w),
                                Expanded(
                                  child: Text(
                                    '${AppLocaleKey.reservationTime.tr()} ${lpoDateTime.time}',
                                    style: AppTextStyle.bodySmall(context).copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.blackTextColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Gap(12.h),
                  ],

                  /// Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: AppColor.blueColor(context),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                      ),
                      child: Text(
                        AppLocaleKey.details.tr(),
                        style: AppTextStyle.bodyMedium(context).copyWith(
                          color: AppColor.whiteColor(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SpecChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColor.blackTextColor(context).withValues(alpha: .04),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.sp, color: AppColor.hintColor(context)),
          Gap(6.w),
          Text(text, style: AppTextStyle.bodySmall(context).copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
