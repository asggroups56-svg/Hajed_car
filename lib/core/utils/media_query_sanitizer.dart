import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Clamps impossible negative insets reported while the iOS keyboard animates.
///
/// The iOS engine can report a large negative `viewInsets.bottom` for a single
/// frame when the keyboard is hidden mid-animation (flutter/flutter#193343).
/// That value makes `padding.bottom` huge and breaks widgets that use
/// `viewInsets.bottom` as padding, leaving semantics in a broken state that
/// then throws `!semantics.parentDataDirty` on every frame.
///
/// Keep the overridden metrics non-negative and recompute the derived padding
/// when such a frame is detected. Valid metrics are returned unchanged.
MediaQueryData sanitizeKeyboardInsets(MediaQueryData data) {
  final bool hasInvalidInsets =
      _isNegative(data.viewInsets.left) ||
      _isNegative(data.viewInsets.top) ||
      _isNegative(data.viewInsets.right) ||
      _isNegative(data.viewInsets.bottom) ||
      _isNegative(data.viewPadding.left) ||
      _isNegative(data.viewPadding.top) ||
      _isNegative(data.viewPadding.right) ||
      _isNegative(data.viewPadding.bottom);
  if (!hasInvalidInsets) return data;

  final EdgeInsets viewInsets = EdgeInsets.fromLTRB(
    _nonNegative(data.viewInsets.left),
    _nonNegative(data.viewInsets.top),
    _nonNegative(data.viewInsets.right),
    _nonNegative(data.viewInsets.bottom),
  );
  final EdgeInsets viewPadding = EdgeInsets.fromLTRB(
    _nonNegative(data.viewPadding.left),
    _nonNegative(data.viewPadding.top),
    _nonNegative(data.viewPadding.right),
    _nonNegative(data.viewPadding.bottom),
  );
  final EdgeInsets padding = EdgeInsets.fromLTRB(
    _nonNegative(viewPadding.left - viewInsets.left),
    _nonNegative(viewPadding.top - viewInsets.top),
    _nonNegative(viewPadding.right - viewInsets.right),
    _nonNegative(viewPadding.bottom - viewInsets.bottom),
  );

  return data.copyWith(
    viewInsets: viewInsets,
    viewPadding: viewPadding,
    padding: padding,
  );
}

bool _isNegative(double value) => !value.isFinite || value < 0;

double _nonNegative(double value) => value.isFinite ? math.max(0, value) : 0;
