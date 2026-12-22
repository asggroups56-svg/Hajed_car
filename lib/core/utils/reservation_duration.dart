import 'package:car/core/localization/app_locale_keys.dart';
import 'package:easy_localization/easy_localization.dart';

/// Supported reservation durations. The values are kept here so booking
/// requests, countdown timers and UI labels always agree on the same window.
class ReservationDurations {
  static const Duration twelveHours = Duration(hours: 12);
  static const Duration twentyFourHours = Duration(hours: 24);
  static const Duration fortyEightHours = Duration(hours: 48);
  static const Duration seventyTwoHours = Duration(hours: 72);

  /// The booking endpoint's reservation window (`RESERVBEGIN` → `RESERVEND`)
  /// is bounded to 1–3 days. The representative chooses whole days inside it.
  static const int agentMinDays = 1;
  static const int agentMaxDays = 3;

  static const List<Duration> selectable = [
    twentyFourHours,
    fortyEightHours,
    seventyTwoHours,
  ];

  static const List<int> selectableDays = [1, 2, 3];

  static const Duration customerDefault = twentyFourHours;

  /// Individuals and dealerships/showrooms hold a reservation for 12 hours.
  static const Duration agentIndividualDefault = twelveHours;
  static const Duration agentShowroomDefault = twelveHours;

  /// Bank reservations are held for three days from the reservation date.
  static const Duration agentBankDefault = seventyTwoHours;

  /// Clamps a representative's chosen number of days to the allowed window.
  static int clampedAgentDays(int days) =>
      days.clamp(agentMinDays, agentMaxDays);

  static Duration agentDurationForDays(int days) =>
      Duration(days: clampedAgentDays(days));

  /// Normalizes any duration to a whole-day value inside the allowed window.
  static Duration normalizeAgentDuration(Duration duration) {
    final hours = duration.inHours;
    final days = hours <= 0 ? agentMinDays : (hours / 24).ceil();
    return agentDurationForDays(days);
  }

  static bool isAgentDurationAllowed(Duration duration) {
    final hours = duration.inHours;
    return duration.inMinutes == hours * 60 &&
        hours % Duration.hoursPerDay == 0 &&
        hours >= agentMinDays * Duration.hoursPerDay &&
        hours <= agentMaxDays * Duration.hoursPerDay;
  }

  /// Default reservation duration for a representative booking type:
  /// 0 = individual, 1 = showroom, 2 = bank.
  static Duration forAgentType(int reservationType) {
    switch (reservationType) {
      case 2:
        return agentBankDefault;
      case 1:
        return agentShowroomDefault;
      case 0:
      default:
        return agentIndividualDefault;
    }
  }

  /// The representative's selected number of days, bounded by the timeframe
  /// accepted by the booking endpoint, falling back to the type default.
  static Duration resolveAgentDuration({
    required int reservationType,
    int? days,
  }) {
    if (days == null) return forAgentType(reservationType);
    return agentDurationForDays(days);
  }

  static Duration defaultFor({required bool isAgent}) {
    return isAgent ? agentIndividualDefault : customerDefault;
  }
}

/// Start/end pair for a reservation. Provides the ISO date-time format used
/// by the booking API (`yyyy-MM-dd'T'HH:mm:ss`).
class ReservationWindow {
  final DateTime startsAt;
  final Duration duration;

  const ReservationWindow({required this.startsAt, required this.duration});

  DateTime get endsAt => startsAt.add(duration);

  static String formatIso(DateTime dateTime) {
    String two(int value) => value.toString().padLeft(2, '0');
    final year = dateTime.year.toString().padLeft(4, '0');
    return '$year-${two(dateTime.month)}-${two(dateTime.day)}'
        'T${two(dateTime.hour)}:${two(dateTime.minute)}:${two(dateTime.second)}';
  }

  static DateTime? tryParse(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    return DateTime.tryParse(trimmed);
  }

  String get startIso => formatIso(startsAt);
  String get endIso => formatIso(endsAt);
}

/// Localized display label for a reservation duration (e.g. "12 Hours",
/// "3 Days") shared by all screens so it changes with the selected interval.
class ReservationDurationLabel {
  /// Day label used by the representative's reservation day selector.
  static String formatDays(int days) {
    if (days == 1) return AppLocaleKey.reservationDurationOneDay.tr();
    return AppLocaleKey.reservationDurationDays.tr(args: ['$days']);
  }

  static String format(Duration duration) {
    final totalMinutes = duration.inMinutes;
    if (totalMinutes > 0 &&
        totalMinutes % Duration.minutesPerDay == 0 &&
        totalMinutes >= 48 * 60) {
      final days = totalMinutes ~/ Duration.minutesPerDay;
      return AppLocaleKey.reservationDurationDays.tr(args: ['$days']);
    }
    if (totalMinutes > 0 && totalMinutes % Duration.minutesPerHour == 0) {
      final hours = totalMinutes ~/ Duration.minutesPerHour;
      return AppLocaleKey.reservationDurationHours.tr(args: ['$hours']);
    }
    final hours = duration.inHours;
    if (hours > 0) {
      return AppLocaleKey.reservationDurationHours.tr(args: ['$hours']);
    }
    final minutes = duration.inMinutes;
    return AppLocaleKey.reservationDurationMinutes.tr(args: ['$minutes']);
  }
}
