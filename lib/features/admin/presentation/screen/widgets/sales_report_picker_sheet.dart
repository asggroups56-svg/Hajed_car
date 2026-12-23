import 'dart:async';

import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/network/status.state.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/features/admin/data/model/customer_model.dart';
import 'package:car/features/admin/data/model/representative_model.dart';
import 'package:car/features/admin/presentation/cubit/admin_cubit.dart';
import 'package:car/features/admin/presentation/cubit/admin_state.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

/// Result returned by the sales report picker sheets.
/// A `null` [item] means "All" (clear the selected filter).
class SalesReportPickerResult<T> {
  const SalesReportPickerResult(this.item);

  final T? item;
}

class SalesReportSalesmanPickerSheet extends StatelessWidget {
  const SalesReportSalesmanPickerSheet({
    super.key,
    required this.title,
    this.selectedNo,
  });

  final String title;
  final int? selectedNo;

  @override
  Widget build(BuildContext context) {
    return _SalesReportPickerSheetShell(
      title: title,
      hint: AppLocaleKey.searchSalesmanHint.tr(),
      onSearch: (query) => context.read<AdminCubit>().searchRepresentatives(
        query.isEmpty ? null : query,
      ),
      child: Column(
        children: [
          _PickerAllTile(
            selected: selectedNo == null,
            onTap: () => Navigator.pop(
              context,
              const SalesReportPickerResult<RepresentativeModel>(null),
            ),
          ),
          Expanded(
            child: BlocBuilder<AdminCubit, AdminState>(
              buildWhen: (previous, current) =>
                  previous.searchRepresentativesStatus != current.searchRepresentativesStatus,
              builder: (context, state) {
                return _pickerList<RepresentativeModel>(
                  context: context,
                  status: state.searchRepresentativesStatus,
                  selectedId: selectedNo,
                  emptyText: AppLocaleKey.noSalesmenFound.tr(),
                  idOf: (rep) => rep.represNo,
                  titleOf: _representativeName,
                  subtitleOf: _representativeSubtitle,
                  icon: Icons.badge_outlined,
                  onRetry: () => context.read<AdminCubit>().searchRepresentatives(null),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SalesReportCustomerPickerSheet extends StatelessWidget {
  const SalesReportCustomerPickerSheet({
    super.key,
    required this.title,
    this.selectedNo,
  });

  final String title;
  final int? selectedNo;

  @override
  Widget build(BuildContext context) {
    return _SalesReportPickerSheetShell(
      title: title,
      hint: AppLocaleKey.searchCustomerHint.tr(),
      onSearch: (query) => context.read<AdminCubit>().searchCustomers(
        query.isEmpty ? null : query,
      ),
      child: Column(
        children: [
          _PickerAllTile(
            selected: selectedNo == null,
            onTap: () => Navigator.pop(
              context,
              const SalesReportPickerResult<CustomerModel>(null),
            ),
          ),
          Expanded(
            child: BlocBuilder<AdminCubit, AdminState>(
              buildWhen: (previous, current) =>
                  previous.searchCustomersStatus != current.searchCustomersStatus,
              builder: (context, state) {
                return _pickerList<CustomerModel>(
                  context: context,
                  status: state.searchCustomersStatus,
                  selectedId: selectedNo,
                  emptyText: AppLocaleKey.noCustomersFound.tr(),
                  idOf: (customer) => customer.customerNo,
                  titleOf: _customerName,
                  subtitleOf: _customerSubtitle,
                  icon: Icons.person_outline_rounded,
                  onRetry: () => context.read<AdminCubit>().searchCustomers(null),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _representativeName(RepresentativeModel rep) {
  final name = (rep.represName ?? '').trim();
  if (name.isNotEmpty) return name;
  final nameEng = (rep.represNameEng ?? '').trim();
  if (nameEng.isNotEmpty) return nameEng;
  return '${rep.represNo ?? '—'}';
}

String _representativeSubtitle(RepresentativeModel rep) {
  final code = '${AppLocaleKey.code.tr()}: ${rep.represNo ?? '—'}';
  final area = (rep.areaName ?? '').trim();
  return area.isEmpty ? code : '$code  •  $area';
}

String _customerName(CustomerModel customer) {
  final name = (customer.customerName ?? '').trim();
  if (name.isNotEmpty) return name;
  final nameEng = (customer.customerNameEng ?? '').trim();
  if (nameEng.isNotEmpty) return nameEng;
  return '${customer.customerNo ?? '—'}';
}

String _customerSubtitle(CustomerModel customer) {
  final code = '${AppLocaleKey.code.tr()}: ${customer.customerNo ?? '—'}';
  final phone = (customer.tel1 ?? '').trim();
  return phone.isEmpty ? code : '$code  •  $phone';
}

class _SalesReportPickerSheetShell extends StatefulWidget {
  const _SalesReportPickerSheetShell({
    required this.title,
    required this.hint,
    required this.onSearch,
    required this.child,
  });

  final String title;
  final String hint;
  final ValueChanged<String> onSearch;
  final Widget child;

  @override
  State<_SalesReportPickerSheetShell> createState() => _SalesReportPickerSheetShellState();
}

class _SalesReportPickerSheetShellState extends State<_SalesReportPickerSheetShell> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSearch('');
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) widget.onSearch(query.trim());
    });
  }

  void _onSubmitted(String query) {
    _debounce?.cancel();
    widget.onSearch(query.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.82,
        child: Container(
          decoration: BoxDecoration(
            color: AppColor.scaffoldColor(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: Column(
            children: [
              Gap(8.h),
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColor.greyColor(context).withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              Gap(12.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.bodyMedium(context).copyWith(
                          fontSize: 15.sp,
                          color: AppColor.blackTextColor(context),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColor.greyColor(context),
                        size: 20.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Gap(6.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Container(
                  height: 42.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: AppColor.cardColor(context),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: AppColor.borderColor(context).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: AppColor.greyColor(context), size: 18.sp),
                      Gap(8.w),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: _onChanged,
                          onSubmitted: _onSubmitted,
                          textInputAction: TextInputAction.search,
                          style: AppTextStyle.bodyMedium(context).copyWith(fontSize: 13.sp),
                          decoration: InputDecoration(
                            hintText: widget.hint,
                            hintStyle: AppTextStyle.bodySmall(
                              context,
                            ).copyWith(fontSize: 12.sp, color: AppColor.hintColor(context)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Gap(8.h),
              Expanded(child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerAllTile extends StatelessWidget {
  const _PickerAllTile({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = AppColor.primaryColor(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 16.r,
          backgroundColor: primary.withValues(alpha: 0.12),
          child: Icon(Icons.select_all_rounded, color: primary, size: 17.sp),
        ),
        title: Text(
          AppLocaleKey.all.tr(),
          style: AppTextStyle.bodyMedium(context).copyWith(
            fontSize: 13.sp,
            color: selected ? primary : AppColor.blackTextColor(context),
            fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
        trailing: selected ? Icon(Icons.check_circle_rounded, color: primary, size: 20.sp) : null,
      ),
    );
  }
}

Widget _pickerList<T>({
  required BuildContext context,
  required StatusState<List<T>> status,
  required int? selectedId,
  required String emptyText,
  required int? Function(T) idOf,
  required String Function(T) titleOf,
  required String Function(T) subtitleOf,
  required IconData icon,
  required VoidCallback onRetry,
}) {
  final primary = AppColor.primaryColor(context);
  final grey = AppColor.greyColor(context);
  final borderColor = AppColor.borderColor(context);

  if (status.isLoading) {
    return const Center(child: CircularProgressIndicator.adaptive());
  }
  if (status.isFailure) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 36.sp, color: grey),
            Gap(8.h),
            Text(
              status.error ?? AppLocaleKey.unableToLoadData.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyMedium(
                context,
              ).copyWith(fontSize: 13.sp, color: grey),
            ),
            Gap(8.h),
            TextButton(
              onPressed: onRetry,
              child: Text(AppLocaleKey.tryAgain.tr()),
            ),
          ],
        ),
      ),
    );
  }

  final seen = <int>{};
  final items = <T>[];
  for (final item in status.data ?? <T>[]) {
    final id = idOf(item);
    if (id == null || !seen.add(id)) continue;
    items.add(item);
  }
  if (items.isEmpty) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 36.sp, color: grey),
          Gap(8.h),
          Text(
            emptyText,
            style: AppTextStyle.bodyMedium(
              context,
            ).copyWith(fontSize: 13.sp, color: grey),
          ),
        ],
      ),
    );
  }

  return ListView.separated(
    padding: EdgeInsets.fromLTRB(14.w, 2.h, 14.w, 20.h),
    itemCount: items.length,
    separatorBuilder: (_, _) =>
        Divider(height: 1, color: borderColor.withValues(alpha: 0.12)),
    itemBuilder: (context, index) {
      final item = items[index];
      final id = idOf(item);
      final isSelected = selectedId != null && selectedId == id;
      final title = titleOf(item);
      return ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.zero,
        onTap: () => Navigator.pop(
          context,
          SalesReportPickerResult<T>(item),
        ),
        leading: CircleAvatar(
          radius: 16.r,
          backgroundColor: primary.withValues(alpha: 0.12),
          child: Icon(icon, color: primary, size: 17.sp),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.bodyMedium(context).copyWith(
            fontSize: 13.sp,
            color: isSelected ? primary : AppColor.blackTextColor(context),
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w800,
          ),
        ),
        subtitle: Text(
          subtitleOf(item),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.bodySmall(
            context,
          ).copyWith(fontSize: 11.sp, color: grey),
        ),
        trailing: isSelected
            ? Icon(Icons.check_circle_rounded, color: primary, size: 20.sp)
            : null,
      );
    },
  );
}
