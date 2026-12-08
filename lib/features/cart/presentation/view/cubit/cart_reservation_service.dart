import 'dart:async';

import 'package:car/core/cache/hive/hive_methods.dart';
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

  static const Duration customerReservationWindow = Duration(minutes: 3);
  static const Duration agentReservationWindow = Duration(hours: 12);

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
    if (isAgent && reservationWindow != null) {
      HiveMethods.updateReservationExpiresAt(
        key,
        startTime.add(reservationWindow),
        isAgent: true,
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

    final DateTime? storedStart =
        _reservationStarts[startKey] ?? _readStoredStartTime(key, isAgent: isAgent);
    final DateTime from = reservedAt ?? storedStart ?? DateTime.now();
    if (storedStart == null) {
      _reservationStarts[startKey] = from;
      HiveMethods.updateReservationStartedAt(key, from, isAgent: isAgent);
    }

    final reservationWindow = isAgent ? agentReservationWindow : customerReservationWindow;
    final DateTime expiryTime =
        (isAgent ? _readStoredExpiryTime(key) : null) ?? from.add(reservationWindow);
    final Duration remaining = expiryTime.difference(DateTime.now());

    _expiryTimes[key] = expiryTime;

    if (remaining <= Duration.zero) {
      // Already expired – fire immediately (async so we don't block callers).
      Future.microtask(() => _doCancelModel(car: car, onExpired: onExpired, isAgent: isAgent));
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
        car['itemCode']?.toString() ?? car['name']?.toString() ?? car.hashCode.toString();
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
    final String? stored = HiveMethods.getReservationStartedAt(key, isAgent: isAgent);
    if (stored == null || stored.isEmpty) return null;
    return DateTime.tryParse(stored);
  }

  DateTime? _readStoredExpiryTime(String key) {
    final String? stored = HiveMethods.getReservationExpiresAt(key, isAgent: true);
    if (stored == null || stored.isEmpty) return null;
    return DateTime.tryParse(stored);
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
      represCode: HiveMethods.getRepresentativeNo() != null
          ? int.tryParse(HiveMethods.getRepresentativeNo()!) ?? 0
          : 0,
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
