import 'dart:async';

import 'package:car/core/custom_widgets/custom_image/custom_network_image.dart';
import 'package:car/core/theme/app_colors.dart';
import 'package:car/core/theme/app_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class Car360ViewScreen extends StatefulWidget {
  final List<String> images;
  final String carName;

  const Car360ViewScreen({
    super.key,
    required this.images,
    required this.carName,
  });

  @override
  State<Car360ViewScreen> createState() => _Car360ViewScreenState();
}

class _Car360ViewScreenState extends State<Car360ViewScreen> {
  int _selectedTab = 0; // 0: All, 1: Exterior, 2: Interior
  int _currentIndex = 0;
  double _dragAccumulator = 0;
  bool _isAutoRotating = true;
  Timer? _autoTimer;

  late final List<String> _exteriorImages;
  late final List<String> _interiorImages;

  static const _interiorKeywords = [
    'مقصورة',
    'داخلية',
    'مقود',
    'ناقل',
    'interior',
    'cabin',
    'cockpit',
  ];

  @override
  void initState() {
    super.initState();
    _interiorImages = widget.images
        .where((url) => _interiorKeywords.any((k) => url.contains(k)))
        .toList();
    _exteriorImages = widget.images
        .where((url) => !_interiorKeywords.any((k) => url.contains(k)))
        .toList();
    _startAutoRotate();
  }

  void _startAutoRotate() {
    _autoTimer?.cancel();
    if (_activeImages.length > 1) {
      _autoTimer = Timer.periodic(const Duration(milliseconds: 600), (_) {
        if (!mounted) return;
        setState(() {
          _currentIndex = (_currentIndex + 1) % _activeImages.length;
        });
      });
    }
  }

  List<String> get _activeImages {
    switch (_selectedTab) {
      case 1:
        return _exteriorImages.isNotEmpty ? _exteriorImages : widget.images;
      case 2:
        return _interiorImages.isNotEmpty ? _interiorImages : widget.images;
      default:
        return widget.images;
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  void _toggleAutoRotate() {
    setState(() => _isAutoRotating = !_isAutoRotating);
    _autoTimer?.cancel();
    if (_isAutoRotating && _activeImages.length > 1) {
      _autoTimer = Timer.periodic(const Duration(milliseconds: 600), (_) {
        if (!mounted) return;
        setState(() {
          _currentIndex = (_currentIndex + 1) % _activeImages.length;
        });
      });
    }
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    final images = _activeImages;
    if (images.length <= 1) return;

    _dragAccumulator += details.delta.dx;
    const threshold = 36.0;
    if (_dragAccumulator.abs() >= threshold) {
      final steps = (_dragAccumulator / threshold).truncate();
      _dragAccumulator -= steps * threshold;
      setState(() {
        _currentIndex = (_currentIndex - steps) % images.length;
        if (_currentIndex < 0) _currentIndex += images.length;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = _activeImages;
    final safeIndex = images.isEmpty ? 0 : _currentIndex.clamp(0, images.length - 1);
    final angle = images.length > 1 ? ((safeIndex / images.length) * 360).round() : 0;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'عرض 360°',
              style: AppTextStyle.titleSmall(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.carName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.bodySmall(context).copyWith(
                color: Colors.white70,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Tabs: All / Exterior / Interior
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Row(
              children: [
                _buildTab(0, 'الكل (${widget.images.length})'),
                if (_exteriorImages.isNotEmpty) ...[
                  Gap(8.w),
                  _buildTab(1, 'خارجي (${_exteriorImages.length})'),
                ],
                if (_interiorImages.isNotEmpty) ...[
                  Gap(8.w),
                  _buildTab(2, 'داخلي (${_interiorImages.length})'),
                ],
              ],
            ),
          ),

          // Interactive 360° Viewer
          Expanded(
            child: GestureDetector(
              onHorizontalDragUpdate: _onHorizontalDragUpdate,
              onHorizontalDragEnd: (_) => _dragAccumulator = 0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (images.isNotEmpty)
                    InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 3.0,
                      child: CustomNetworkImage(
                        imageUrl: images[safeIndex],
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                  Positioned(
                    bottom: 16.h,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.threesixty_rounded, color: Colors.white, size: 18),
                          Gap(6.w),
                          Text(
                            'اسحب يميناً أو يساراً للتدوير • $angle°',
                            style: AppTextStyle.bodySmall(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Thumbnail strip
          if (images.length > 1)
            SizedBox(
              height: 68.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                itemCount: images.length,
                separatorBuilder: (_, _) => Gap(8.w),
                itemBuilder: (context, index) {
                  final isSelected = index == safeIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _currentIndex = index),
                    child: Container(
                      width: 64.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: isSelected
                              ? AppColor.primaryColor(context)
                              : Colors.white24,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CustomNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                },
              ),
            ),
          Gap(12.h),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
            _currentIndex = 0;
          });
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColor.primaryColor(context)
                : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12.r),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyle.bodySmall(context).copyWith(
              color: Colors.white,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
