import 'dart:async';

import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/utils/reservation_duration.dart';
import 'package:car/features/admin/data/model/cars_response_model.dart';
import 'package:car/features/home/data/model/cancel_reserved_car_model.dart';
import 'package:car/features/home/data/repository/home_repo.dart';
import 'package:flutter/foundation.dart';

/// Service that schedules a [Timer] per reserved car item.
/// When the reservation window expires the [HomeRepo.cancelreservedcar]
/// endpoint is called automatically, then [onExpired] is invoked so
/// CartCubit can refresh the list.
class CartReservationService {
  final HomeRepo homeRepo;

  CartReservationService({required this.homeRepo});

  static const Duration customerReservationWindow =
      ReservationDurations.customerDefault;
  static const Duration agentReservationWindow =
      ReservationDurations.agentIndividualDefault;

  // key → itemCode, value → active timer
  final Map<String, Timer> _timers = {};

  // key → itemCode, value → reminder timer scheduled one hour before expiry.
  final Map<String, Timer> _reminderTimers = {};

  // key → itemCode, value → whether the reminder notification has already been sent.
  final Set<String> _reminderSent = <String>{};

  // key → itemCode, value → the DateTime this reservation expires at.
  // Exposed so the UI can compute a live countdown instead of guessing.
  final Map<String, DateTime> _expiryTimes = {};

  // key → itemCode, value → the DateTime this reservation started at.
  final Map<String, DateTime> _reservationStarts = {};

  /// Returns the expiry [DateTime] for [itemCode], or null if there is no
  /// active timer for it (e.g. not reserved, or already expired/cancelled).
  DateTime? expiryTimeFor(String itemCode) => _expiryTimes[itemCode];

  /// Remember the first reservation timestamp for [car].
  void rememberReservationStart({
    required CarModel car,
    DateTime? reservedAt,
    bool isAgent = false,
    Duration? reservationWindow,
  }) {
    final String key = car.itemCode ?? car.hashCode.toString();
    final DateTime startTime = reservedAt ?? DateTime.now();
    _reservationStarts[_reservationStartKey(key, isAgent)] = startTime;
    HiveMethods.updateReservationStartedAt(key, startTime, isAgent: isAgent);
    if (reservationWindow != null) {
      HiveMethods.updateReservationExpiresAt(
        key,
        startTime.add(reservationWindow),
        isAgent: isAgent,
      );
    }
  }

  /// Schedule auto-cancellation for [car] using the typed [CarModel] directly.
  ///
  /// The timer uses the first reservation timestamp if it was previously saved;
  /// otherwise it falls back to the provided [reservedAt] or [DateTime.now].
  void scheduleExpiryForModel({
    required CarModel car,
    required VoidCallback onExpired,
    DateTime? reservedAt,
    bool isAgent = false,
  }) {
    final String key = car.itemCode ?? car.hashCode.toString();
    final String startKey = _reservationStartKey(key, isAgent);

    // Cancel any existing timer for the same item (idempotent).
    _timers[key]?.cancel();
    _reminderTimers[key]?.cancel();

    final DateTime? explicitEnd = ReservationWindow.tryParse(
      car.reservationEnd,
    );
    final DateTime? lpoStart = ReservationWindow.tryParse(car.lpoDate);
    final DateTime? storedStart =
        _reservationStarts[startKey] ??
        _readStoredStartTime(key, isAgent: isAgent);
    final DateTime from =
        lpoStart ?? reservedAt ?? storedStart ?? DateTime.now();
    if (lpoStart != null || storedStart == null) {
      _reservationStarts[startKey] = from;
      HiveMethods.updateReservationStartedAt(key, from, isAgent: isAgent);
    }

    final Duration reservationWindow = isAgent
        ? _agentReservationWindowFor(car)
        : customerReservationWindow;
    final DateTime? storedExpiry = _readStoredExpiryTime(key, isAgent: isAgent);
    // A locally-created booking stores the exact expiry (including the chosen
    // agent reservation type). It stays authoritative as long as the server
    // row still refers to the same reservation start.
    final bool storedExpiryMatchesStart =
        storedExpiry != null &&
        !(storedExpiry.hour == 0 &&
            storedExpiry.minute == 0 &&
            storedExpiry.second == 0) &&
        (lpoStart == null ||
            (storedStart != null &&
                _isSameReservationStart(lpoStart, storedStart)));
    final bool explicitEndIsMidnight =
        explicitEnd != null &&
        explicitEnd.hour == 0 &&
        explicitEnd.minute == 0 &&
        explicitEnd.second == 0;
    // Priority: non-midnight server end date, then exact local stored expiry
    // (when it matches the same reservation start), then LPO_DATE + duration.
    final DateTime expiryTime;
    if (explicitEnd != null && !explicitEndIsMidnight) {
      expiryTime = explicitEnd;
      HiveMethods.updateReservationExpiresAt(
        key,
        explicitEnd,
        isAgent: isAgent,
      );
    } else if (lpoStart != null && storedExpiryMatchesStart) {
      expiryTime = storedExpiry;
    } else if (explicitEnd != null && explicitEndIsMidnight && lpoStart != null) {
      final startDate = DateTime(lpoStart.year, lpoStart.month, lpoStart.day);
      final endDate = DateTime(
        explicitEnd.year,
        explicitEnd.month,
        explicitEnd.day,
      );
      final dayDiff = endDate.difference(startDate).inDays;
      final duration = dayDiff >= 3
          ? Duration(days: dayDiff)
          : reservationWindow;
      expiryTime = lpoStart.add(duration);
      HiveMethods.updateReservationExpiresAt(
        key,
        expiryTime,
        isAgent: isAgent,
      );
    } else if (lpoStart != null) {
      expiryTime = lpoStart.add(reservationWindow);
    } else {
      expiryTime = storedExpiry ?? from.add(reservationWindow);
    }
    final Duration remaining = expiryTime.difference(DateTime.now());

    _expiryTimes[key] = expiryTime;

    if (remaining <= Duration.zero) {
      // Already expired – fire immediately (async so we don't block callers).
      Future.microtask(
        () => _doCancelModel(car: car, onExpired: onExpired, isAgent: isAgent),
      );
      return;
    }

    _timers[key] = Timer(
      remaining,
      () => _doCancelModel(car: car, onExpired: onExpired, isAgent: isAgent),
    );

    if (kDebugMode) {
      debugPrint(
        '[CartReservationService] Scheduled cancel for $key '
        'in ${remaining.inMinutes} min ${remaining.inSeconds % 60} sec',
      );
    }
  }

  /// Cancel a pending timer without calling the endpoint.
  void cancelTimer(Map<String, dynamic> car, {bool isAgent = false}) {
    final String key =
        car['itemCode']?.toString() ??
        car['name']?.toString() ??
        car.hashCode.toString();
    _timers[key]?.cancel();
    _reminderTimers[key]?.cancel();
    _timers.remove(key);
    _reminderTimers.remove(key);
    _expiryTimes.remove(key);
    _reservationStarts.remove(_reservationStartKey(key, isAgent));
    _reminderSent.remove(key);
    HiveMethods.clearReservationStartedAt(key, isAgent: isAgent);
  }

  /// Cancel all pending timers (e.g., on logout / clear cart).
  void disposeAll() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _reminderTimers.clear();
    _expiryTimes.clear();
    _reservationStarts.clear();
    _reminderSent.clear();
  }

  // ─── Private ─────────────────────────────────────────────────────────────

  String _reservationStartKey(String itemCode, bool isAgent) =>
      isAgent ? 'agent:$itemCode' : itemCode;

  DateTime? _readStoredStartTime(String key, {required bool isAgent}) {
    final String? stored = HiveMethods.getReservationStartedAt(
      key,
      isAgent: isAgent,
    );
    if (stored == null || stored.isEmpty) return null;
    return DateTime.tryParse(stored);
  }

  DateTime? _readStoredExpiryTime(String key, {required bool isAgent}) {
    final String? stored = HiveMethods.getReservationExpiresAt(
      key,
      isAgent: isAgent,
    );
    if (stored == null || stored.isEmpty) return null;
    return DateTime.tryParse(stored);
  }

  bool _isSameReservationStart(DateTime a, DateTime b) =>
      a.difference(b).abs() <= const Duration(minutes: 1);

  /// Bank reservations last three days; every other agent booking lasts one
  /// day. When the server row has no explicit end timestamp, the customer
  /// name carries the same bank/showroom hint the reserve dialog uses.
  Duration _agentReservationWindowFor(CarModel car) {
    final customerName = (car.customerName ?? '').toLowerCase();
    final isBank =
        customerName.contains('بنك') ||
        customerName.contains('مصرف') ||
        customerName.contains('bank') ||
        customerName.contains('تمويل') ||
        customerName.contains('finance');
    return isBank
        ? ReservationDurations.agentBankDefault
        : ReservationDurations.agentIndividualDefault;
  }

  Future<void> _doCancelModel({
    required CarModel car,
    required VoidCallback onExpired,
    required bool isAgent,
  }) async {
    final String key = car.itemCode ?? car.hashCode.toString();
    _timers.remove(key);
    _reminderTimers.remove(key);
    _expiryTimes.remove(key);
    _reservationStarts.remove(_reservationStartKey(key, isAgent));
    _reminderSent.remove(key);
    HiveMethods.clearReservationStartedAt(key, isAgent: isAgent);

    final model = CancelReservedCarModel(
      lpoNo: car.lpoNo ?? '',
      itemCode: car.itemCode ?? '',
      storeCode: int.tryParse(car.storeCode?.toString() ?? '') ?? 0,
      notes: 'Auto-cancelled after reservation window expired',
      customerNo: HiveMethods.getUserCode() != null
          ? int.tryParse(HiveMethods.getUserCode()!) ?? 0
          : 0,
      represCode:
          int.tryParse(
            (isAgent
                    ? HiveMethods.getRepresentativeCode()
                    : HiveMethods.getRepresentativeNo()) ??
                '',
          ) ??
          0,
    );

    if (kDebugMode) {
      debugPrint(
        '[CartReservationService] Auto-cancelling ${model.itemCode} '
        '| lpoNo=${model.lpoNo} | storeCode=${model.storeCode}',
      );
    }

    await homeRepo.cancelreservedcar(model);

    // Notify the cubit regardless of API result.
    onExpired();
  }
}
