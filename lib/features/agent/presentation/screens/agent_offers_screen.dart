import 'dart:io';
import 'dart:typed_data';

import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/custom_widgets/custom_app_bar/custom_app_bar.dart';
import 'package:car/core/custom_widgets/custom_image/custom_network_image.dart';
import 'package:car/core/custom_widgets/custom_toast/custom_toast.dart';
import 'package:car/core/localization/app_locale_keys.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:car/core/utils/common_methods.dart';
import 'package:car/features/agent/data/model/car_customs_file_model.dart';
import 'package:car/features/agent/data/model/offer_model.dart';
import 'package:car/features/agent/presentation/cubit/agent_cubit.dart';
import 'package:car/features/agent/presentation/cubit/agent_state.dart';
import 'package:car/features/agent/presentation/screens/car_quotation_preview_screen.dart';
import 'package:car/features/agent/presentation/screens/widget/empty_state_widget.dart';
import 'package:car/features/agent/presentation/screens/widget/error_state_widget.dart';
import 'package:car/features/agent/presentation/screens/widget/loading_state_widget.dart';
import 'package:car/features/agent/presentation/screens/widget/offer_card_widget.dart';
import 'package:car/features/agent/presentation/screens/widget/quotation_chassis_choice_dialog.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AgentOffersScreen extends StatefulWidget {
  const AgentOffersScreen({super.key});

  @override
  State<AgentOffersScreen> createState() => _AgentOffersScreenState();
}

class _AgentOffersScreenState extends State<AgentOffersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<int, List<CarCustomsFileModel>> _customsFilesCache = {};
  final Set<int> _requestedCustomsIds = {};
  final Set<int> _downloadingCustomsIds = {};

  @override
  void initState() {
    super.initState();
    _refreshOffers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refreshOffers() {
    _customsFilesCache.clear();
    _requestedCustomsIds.clear();
    final represNo = int.tryParse(HiveMethods.getUserCode() ?? '1') ?? 1;
    context.read<AgentCubit>().getOffers(null, represNo, null);
    _searchController.clear();
  }

  void _onSearch(String v) {
    final represNo = int.tryParse(HiveMethods.getUserCode() ?? '1') ?? 1;
    context.read<AgentCubit>().getOffers(v.isEmpty ? null : v, represNo, null);
  }

  void _ensureCustomsCardLoaded(OfferModel offer) {
    if (_requestedCustomsIds.contains(offer.listNo)) return;
    _requestedCustomsIds.add(offer.listNo);
    context.read<AgentCubit>()
        .getCarsImageData(
          id: offer.listNo,
          makeYear: (offer.makeYear ?? '').toString(),
        )
        .then((result) {
          if (!mounted) return;
          result.fold(
            (_) {
              setState(() => _customsFilesCache[offer.listNo] = const []);
            },
            (files) {
              final validFiles = files.where((f) => f.fullUrl.isNotEmpty).toList();
              setState(() => _customsFilesCache[offer.listNo] = validFiles);
            },
          );
        });
  }

  Future<void> _showOffer(OfferModel offer, List<OfferModel> offers) async {
    final showChassis = await showQuotationChassisChoiceDialog(context);
    if (showChassis == null || !mounted) return;

    final printResult = await context.read<AgentCubit>().printOfferPrice(
      listNo: offer.listNo,
      listType: 1,
      withChassis: showChassis,
    );
    if (!mounted) return;
    final failure = printResult.fold((failure) => failure, (_) => null);
    if (failure != null) {
      CommonMethods.showToast(message: failure.errMessage, type: ToastType.error);
      return;
    }
    final pdfBytes = printResult.fold((_) => Uint8List(0), (bytes) => bytes);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarQuotationOffersPreviewScreen(
          offerId: offer.listNo,
          offers: offers,
          showChassis: showChassis,
          pdfBytes: pdfBytes,
        ),
      ),
    );
  }

  Future<void> _downloadCustomsFile(OfferModel offer, CarCustomsFileModel file) async {
    if (_downloadingCustomsIds.contains(offer.listNo)) return;
    final isAr = context.locale.languageCode == 'ar';
    final encodedUrl = Uri.encodeFull(file.fullUrl);
    setState(() => _downloadingCustomsIds.add(offer.listNo));
    try {
      final response = await http.get(Uri.parse(encodedUrl));
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final ext = file.isPdf ? 'pdf' : 'png';
        final tempFile = File(
          '${dir.path}/customs_card_${offer.listNo}_${DateTime.now().millisecondsSinceEpoch}.$ext',
        );
        await tempFile.writeAsBytes(response.bodyBytes);
        await SharePlus.instance.share(
          ShareParams(files: [XFile(tempFile.path)]),
        );
      } else {
        if (mounted) {
          CommonMethods.showToast(
            message: isAr ? 'تعذر تحميل البطاقة الجمركية' : 'Failed to download customs card',
            type: ToastType.error,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        CommonMethods.showToast(
          message: isAr ? 'تعذر تحميل البطاقة الجمركية' : 'Failed to download customs card',
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingCustomsIds.remove(offer.listNo));
    }
  }

  Future<void> _openCustomsFile(OfferModel offer, CarCustomsFileModel file) async {
    final encodedUrl = Uri.encodeFull(file.fullUrl);
    if (file.isPdf) {
      final uri = Uri.tryParse(encodedUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.all(12.w),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: CustomNetworkImage(
                imageUrl: encodedUrl,
                fit: BoxFit.contain,
                width: double.infinity,
              ),
            ),
            Positioned(
              top: 8.h,
              left: 8.w,
              child: IconButton(
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                onPressed: () => _downloadCustomsFile(offer, file),
              ),
            ),
            Positioned(
              top: 8.h,
              right: 8.w,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.scaffoldColor(context),
      appBar: CustomAppBar(
        context,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColor.blackTextColor(context),
            size: 20.sp,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocaleKey.agentCommissionsSales.tr(),
          style: AppTextStyle.bodyLarge(
            context,
          ).copyWith(color: AppColor.blackTextColor(context), fontWeight: FontWeight.w900),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
            child: Container(
              height: 48.h,
              decoration: BoxDecoration(
                color: AppColor.cardColor(context),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: AppColor.borderColor(context).withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Gap(14.w),
                  Icon(Icons.search_rounded, color: AppColor.greyColor(context), size: 20.sp),
                  Gap(10.w),
                  Expanded(
                    child: TextFormField(
                      controller: _searchController,
                      onChanged: _onSearch,
                      style: AppTextStyle.bodyMedium(
                        context,
                      ).copyWith(color: AppColor.blackTextColor(context), fontSize: 14.sp),
                      decoration: InputDecoration(
                        hintText: AppLocaleKey.search.tr(),
                        hintStyle: AppTextStyle.bodyMedium(
                          context,
                        ).copyWith(color: AppColor.hintColor(context), fontSize: 14.sp),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (_, val, __) {
                      if (val.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: AppColor.greyColor(context),
                          size: 18.sp,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch('');
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          Gap(12.h),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _refreshOffers(),
              color: AppColor.primaryColor(context),
              child: BlocBuilder<AgentCubit, AgentState>(
                builder: (context, state) {
                  if (state.offersStatus.isLoading) {
                    return LoadingState(context: context);
                  }
                  if (state.offersStatus.isFailure) {
                    return ErrorState(
                      message: state.offersStatus.error ?? AppLocaleKey.noData.tr(),
                      onRetry: _refreshOffers,
                    );
                  }

                  final offers = state.offersStatus.data ?? [];

                  if (offers.isEmpty) {
                    return EmptyState(
                      title: AppLocaleKey.no_offers.tr(),
                      subtitle: AppLocaleKey.no_offers_desc.tr(),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                    itemCount: offers.length,
                    itemBuilder: (context, index) {
                      final offer = offers[index];
                      _ensureCustomsCardLoaded(offer);
                      final customsFiles = _customsFilesCache[offer.listNo];
                      final hasCustomsCard = customsFiles != null && customsFiles.isNotEmpty;
                      return GestureDetector(
                        onTap: () => _showOffer(offer, offers),
                        child: OfferCard(
                          offer: offer,
                          onViewCustomsCard: hasCustomsCard
                              ? () => _openCustomsFile(offer, customsFiles.first)
                              : null,
                          onDownloadCustomsCard: hasCustomsCard
                              ? () => _downloadCustomsFile(offer, customsFiles.first)
                              : null,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
