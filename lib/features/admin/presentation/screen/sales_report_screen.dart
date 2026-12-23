import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/features/admin/data/model/customer_model.dart';
import 'package:car/features/admin/data/model/representative_model.dart';
import 'package:car/features/admin/data/model/sales_report_request_model.dart';
import 'package:car/features/admin/presentation/cubit/admin_cubit.dart';
import 'package:car/features/admin/presentation/cubit/admin_state.dart';
import 'package:car/features/admin/presentation/screen/report_pdf_preview_screen.dart';
import 'package:car/features/admin/presentation/screen/widgets/sales_report_picker_sheet.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fromDateController = TextEditingController();
  final TextEditingController _toDateController = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;
  RepresentativeModel? _fromSalesman;
  RepresentativeModel? _toSalesman;
  CustomerModel? _fromCustomer;
  CustomerModel? _toCustomer;
  bool _showValidation = false;

  static DateTime get _defaultFromDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  static DateTime get _defaultToDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _applyDefaultDates();
  }

  void _applyDefaultDates() {
    final from = _defaultFromDate;
    final to = _defaultToDate;
    _fromDate = from;
    _toDate = to;
    _fromDateController.text = DateFormat('yyyy-MM-dd', 'en').format(from);
    _toDateController.text = DateFormat('yyyy-MM-dd', 'en').format(to);
  }

  @override
  void dispose() {
    _fromDateController.dispose();
    _toDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final initialDate = isFrom ? (_fromDate ?? now) : (_toDate ?? _fromDate ?? now);
    final firstDate = isFrom ? DateTime(2000) : (_fromDate ?? DateTime(2000));
    final safeInitialDate = initialDate.isBefore(firstDate) ? firstDate : initialDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final formatted = DateFormat('yyyy-MM-dd', 'en').format(picked);
    setState(() {
      if (isFrom) {
        _fromDate = picked;
        _fromDateController.text = formatted;
      } else {
        _toDate = picked;
        _toDateController.text = formatted;
      }
    });
    if (_showValidation) _formKey.currentState?.validate();
  }

  Future<void> _pickSalesman({required bool isFrom}) async {
    final cubit = context.read<AdminCubit>();
    final current = isFrom ? _fromSalesman : _toSalesman;
    final result = await showModalBottomSheet<SalesReportPickerResult<RepresentativeModel>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: SalesReportSalesmanPickerSheet(
          title: (isFrom ? AppLocaleKey.fromSalesman : AppLocaleKey.toSalesman).tr(),
          selectedNo: current?.represNo,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromSalesman = result.item;
      } else {
        _toSalesman = result.item;
      }
    });
  }

  Future<void> _pickCustomer({required bool isFrom}) async {
    final cubit = context.read<AdminCubit>();
    final current = isFrom ? _fromCustomer : _toCustomer;
    final result = await showModalBottomSheet<SalesReportPickerResult<CustomerModel>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: SalesReportCustomerPickerSheet(
          title: (isFrom ? AppLocaleKey.fromCustomerNo : AppLocaleKey.toCustomerNo).tr(),
          selectedNo: current?.customerNo,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromCustomer = result.item;
      } else {
        _toCustomer = result.item;
      }
    });
  }

  Future<void> _generateReport() async {
    setState(() => _showValidation = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final fromDate = _fromDate;
    final toDate = _toDate;
    if (fromDate == null || toDate == null) return;
    if (fromDate.isAfter(toDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocaleKey.invalidDateRange.tr())),
      );
      return;
    }
    await context.read<AdminCubit>().getSalesReport(
      SalesReportRequestModel(
        fromSalesman: _fromSalesman?.represNo,
        toSalesman: _toSalesman?.represNo,
        fromDate: fromDate,
        toDate: toDate,
        fromCustomerNo: _fromCustomer?.customerNo,
        toCustomerNo: _toCustomer?.customerNo,
      ),
    );
  }

  void _resetFilters() {
    _formKey.currentState?.reset();
    setState(() {
      _applyDefaultDates();
      _fromSalesman = null;
      _toSalesman = null;
      _fromCustomer = null;
      _toCustomer = null;
      _showValidation = false;
    });
    context.read<AdminCubit>().resetSalesReportStatus();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return BlocConsumer<AdminCubit, AdminState>(
      listenWhen: (previous, current) =>
          previous.salesReportStatus != current.salesReportStatus,
      listener: (context, state) {
        final status = state.salesReportStatus;
        if (status.isSuccess) {
          final bytes = status.data;
          if (bytes == null || bytes.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppLocaleKey.reportGenerationFailed.tr())),
            );
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReportPdfPreviewScreen(
                bytes: Uint8List.fromList(bytes),
                fileName: 'sales_report.pdf',
              ),
            ),
          );
        } else if (status.isFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                status.error ?? AppLocaleKey.reportGenerationFailed.tr(),
              ),
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoadingReport = state.salesReportStatus.isLoading;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: maxHeight),
            decoration: BoxDecoration(
              color: AppColor.scaffoldColor(context),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .18),
                  blurRadius: 24,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 10.h),
                  _buildDragHandle(context),
                  _buildHeader(context),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 16.h),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionHeader(context, isLoadingReport),
                            SizedBox(height: 14.h),
                            Row(
                              children: [
                                Expanded(
                                  child: _selectorField(
                                    context,
                                    label: AppLocaleKey.fromSalesman.tr(),
                                    valueText: _salesmanLabel(_fromSalesman),
                                    selected: _fromSalesman != null,
                                    icon: Icons.badge_outlined,
                                    onTap: () => _pickSalesman(isFrom: true),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: _selectorField(
                                    context,
                                    label: AppLocaleKey.toSalesman.tr(),
                                    valueText: _salesmanLabel(_toSalesman),
                                    selected: _toSalesman != null,
                                    icon: Icons.badge_outlined,
                                    onTap: () => _pickSalesman(isFrom: false),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),
                            Row(
                              children: [
                                Expanded(
                                  child: _selectorField(
                                    context,
                                    label: AppLocaleKey.fromCustomerNo.tr(),
                                    valueText: _customerLabel(_fromCustomer),
                                    selected: _fromCustomer != null,
                                    icon: Icons.storefront_outlined,
                                    onTap: () => _pickCustomer(isFrom: true),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: _selectorField(
                                    context,
                                    label: AppLocaleKey.toCustomerNo.tr(),
                                    valueText: _customerLabel(_toCustomer),
                                    selected: _toCustomer != null,
                                    icon: Icons.storefront_outlined,
                                    onTap: () => _pickCustomer(isFrom: false),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _dateField(
                                    context,
                                    controller: _fromDateController,
                                    label: AppLocaleKey.fromDate.tr(),
                                    onTap: () => _pickDate(isFrom: true),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: _dateField(
                                    context,
                                    controller: _toDateController,
                                    label: AppLocaleKey.toDate.tr(),
                                    onTap: () => _pickDate(isFrom: false),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildFooter(context, isLoadingReport),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDragHandle(BuildContext context) => Container(
    width: 40.w,
    height: 4.h,
    decoration: BoxDecoration(
      color: AppColor.greyColor(context).withValues(alpha: .4),
      borderRadius: BorderRadius.circular(4.r),
    ),
  );

  Widget _buildHeader(BuildContext context) {
    final primary = AppColor.primaryColor(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 14.w, 10.h),
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [primary, primary.withValues(alpha: .72)],
              ),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: .24),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              color: Colors.white,
              size: 24.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocaleKey.salesReport.tr(),
                  style: AppTextStyle.titleMedium(context).copyWith(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  AppLocaleKey.salesReportDesc.tr(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodySmall(context).copyWith(
                    fontSize: 11.5.sp,
                    color: AppColor.greyColor(context),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Material(
            color: AppColor.cardColor(context),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: EdgeInsets.all(8.w),
                child: Icon(
                  Icons.close_rounded,
                  size: 19.sp,
                  color: AppColor.greyColor(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, bool isLoadingReport) {
    return Row(
      children: [
        Icon(
          Icons.tune_rounded,
          color: AppColor.primaryColor(context),
          size: 18.sp,
        ),
        SizedBox(width: 8.w),
        Text(
          AppLocaleKey.searchFilters.tr(),
          style: AppTextStyle.bodyMedium(context).copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: isLoadingReport ? null : _resetFilters,
          style: TextButton.styleFrom(
            foregroundColor: AppColor.primaryColor(context),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: Icon(Icons.restart_alt_rounded, size: 16.sp),
          label: Text(AppLocaleKey.resetFilters.tr()),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context, bool isLoadingReport) {
    return Container(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 14.h),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AppColor.borderColor(context).withValues(alpha: .25),
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52.h,
        child: FilledButton.icon(
          onPressed: isLoadingReport ? null : _generateReport,
          icon: isLoadingReport
              ? SizedBox.square(
                  dimension: 18.w,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.picture_as_pdf_rounded),
          label: Text(AppLocaleKey.searchAndViewReport.tr()),
          style: FilledButton.styleFrom(
            backgroundColor: AppColor.primaryColor(context),
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColor.primaryColor(
              context,
            ).withValues(alpha: .55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
        ),
      ),
    );
  }

  String _salesmanLabel(RepresentativeModel? value) {
    if (value == null) return AppLocaleKey.all.tr();
    final name = (value.represName ?? '').trim().isNotEmpty
        ? value.represName!.trim()
        : (value.represNameEng ?? '').trim();
    final no = value.represNo;
    if (name.isEmpty) return no == null ? AppLocaleKey.all.tr() : '$no';
    return no == null ? name : '$no - $name';
  }

  String _customerLabel(CustomerModel? value) {
    if (value == null) return AppLocaleKey.all.tr();
    final name = (value.customerName ?? '').trim().isNotEmpty
        ? value.customerName!.trim()
        : (value.customerNameEng ?? '').trim();
    final no = value.customerNo;
    if (name.isEmpty) return no == null ? AppLocaleKey.all.tr() : '$no';
    return no == null ? name : '$no - $name';
  }

  Widget _selectorField(
    BuildContext context, {
    required String label,
    required String valueText,
    required bool selected,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final primary = AppColor.primaryColor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, label),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14.r),
            child: Ink(
              height: 50.h,
              padding: EdgeInsetsDirectional.only(start: 10.w, end: 8.w),
              decoration: BoxDecoration(
                color: AppColor.cardColor(context),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: selected
                      ? primary.withValues(alpha: .4)
                      : AppColor.borderColor(context).withValues(alpha: .35),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: selected ? .12 : .07),
                      borderRadius: BorderRadius.circular(9.r),
                    ),
                    child: Icon(icon, color: primary, size: 16.sp),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.bodyMedium(context).copyWith(
                        fontSize: 12.5.sp,
                        color: selected
                            ? AppColor.blackTextColor(context)
                            : AppColor.greyColor(context),
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColor.greyColor(context),
                    size: 20.sp,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required VoidCallback onTap,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(context, label),
      TextFormField(
        controller: controller,
        readOnly: true,
        onTap: onTap,
        textDirection: ui.TextDirection.ltr,
        style: AppTextStyle.bodyMedium(context).copyWith(fontSize: 12.5.sp),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return AppLocaleKey.dateRequired.tr();
          }
          return null;
        },
        decoration: InputDecoration(
          hintText: 'yyyy-MM-dd',
          hintStyle: AppTextStyle.bodySmall(
            context,
          ).copyWith(color: AppColor.hintColor(context), fontSize: 12.5.sp),
          contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
          suffixIconConstraints: BoxConstraints(minWidth: 36.w, minHeight: 36.w),
          suffixIcon: Padding(
            padding: EdgeInsetsDirectional.only(end: 8.w),
            child: Icon(
              Icons.calendar_month_rounded,
              color: AppColor.primaryColor(context),
              size: 19.sp,
            ),
          ),
          filled: true,
          fillColor: AppColor.cardColor(context),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide(
              color: AppColor.borderColor(context).withValues(alpha: .35),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide(
              color: AppColor.primaryColor(context),
              width: 1.4,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide(color: AppColor.redColor(context)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide(
              color: AppColor.redColor(context),
              width: 1.4,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _label(BuildContext context, String title) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Text(
      title,
      style: AppTextStyle.bodySmall(context).copyWith(
        fontSize: 12.sp,
        color: AppColor.blackTextColor(context),
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
