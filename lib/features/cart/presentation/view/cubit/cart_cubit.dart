import 'dart:async';

import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/services/notification_service.dart';
import 'package:car/features/admin/data/model/cars_response_model.dart' as admin;
import 'package:car/features/admin/data/repo/admin_repo.dart';
import 'package:car/features/cart/presentation/view/cubit/cart_reservation_service.dart';
import 'package:car/features/home/data/model/cancel_reserved_car_model.dart';
import 'package:car/features/home/data/repository/home_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  final AdminRepo adminRepo;
  final HomeRepo homeRepo;
  late final CartReservationService _reservationService;
  bool _isAgentBookings = false;
  int _loadRequestId = 0;

  /// Locally created agent reservations awaiting the reservations endpoint.
  /// They are merged into server results so a freshly reserved car appears in
  /// "My Bookings" immediately, even if the backend list lags behind.
  final Map<String, admin.CarModel> _pendingAgentReservations = {};

  CartCubit({required this.adminRepo, required this.homeRepo}) : super(CartState.initial()) {
    _reservationService = CartReservationService(homeRepo: homeRepo);
    loadReservedCars();
  }

  // ─── Load reserved cars from API (carstatus=2, CUSTOMER_NO=userCode) ────

  Future<void> loadReservedCars({bool isAgent = false}) async {
    final requestId = ++_loadRequestId;
    final bool scopeChanged = _isAgentBookings != isAgent;
    if (scopeChanged) {
      _reservationService.disposeAll();
    }
    _isAgentBookings = isAgent;
    if (HiveMethods.isGuest()) {
      if (isAgent) _pendingAgentReservations.clear();
      emit(state.copyWith(isLoading: false, reservedCars: []));
      return;
    }

    final String? userCode = HiveMethods.getcode();
    final int? customerNo = isAgent ? null : int.tryParse(userCode ?? '');
    final int? represCode = isAgent
        ? int.tryParse(HiveMethods.getRepresentativeCode() ?? '')
        : null;

    if (!isAgent && customerNo == null) {
      emit(state.copyWith(isLoading: false, reservedCars: []));
      return;
    }

    emit(
      state.copyWith(
        isLoading: true,
        errorMessage: null,
        reservedCars: scopeChanged ? const [] : null,
      ),
    );

    final result = await adminRepo.getCars(2, customerNo, represCode: represCode);

    result.fold(
      (failure) {
        if (requestId != _loadRequestId || isClosed) return;
        emit(state.copyWith(isLoading: false, errorMessage: failure.errMessage));
      },
      (carsModel) {
        if (requestId != _loadRequestId || isClosed) return;
        final cars = _mergePendingReservations(carsModel.data, isAgent: isAgent);
        _scheduleAllTimers(cars);
        emit(
          state.copyWith(
            isLoading: false,
            reservedCars: cars,
            errorMessage: null,
          ),
        );
      },
    );
  }

  List<admin.CarModel> _mergePendingReservations(
    List<admin.CarModel> serverCars, {
    required bool isAgent,
  }) {
    if (!isAgent || _pendingAgentReservations.isEmpty) return serverCars;

    final merged = <admin.CarModel>[...serverCars];
    for (final entry in _pendingAgentReservations.entries.toList()) {
      final index = merged.indexWhere((car) => car.itemCode == entry.key);
      if (index < 0) {
        merged.insert(0, entry.value);
        continue;
      }

      final serverCar = merged[index];
      final bool serverHasBookingDetails =
          (serverCar.lpoNo?.trim().isNotEmpty ?? false) ||
          (serverCar.lpoDate?.trim().isNotEmpty ?? false);
      if (!serverHasBookingDetails && _hasReservationDetails(entry.value)) {
        // Keep the complete locally built reservation until the backend
        // list catches up with the booking details.
        merged[index] = entry.value;
      } else {
        _pendingAgentReservations.remove(entry.key);
      }
    }
    return merged;
  }

  bool _hasReservationDetails(admin.CarModel car) {
    return (car.lpoNo?.trim().isNotEmpty ?? false) ||
        (car.lpoDate?.trim().isNotEmpty ?? false) ||
        (car.customerName?.trim().isNotEmpty ?? false) ||
        (car.ADVANCED_AMOUNT?.trim().isNotEmpty ?? false) ||
        (car.advancedAmount != null && car.advancedAmount! > 0);
  }

  /// Immediately adds/replaces [car] in the reserved-cars list and schedules
  /// its expiry timer. Used right after a successful reservation so the
  /// reservation section reflects the new booking without waiting for a
  /// follow-up API round-trip.
  void upsertReservedCar(admin.CarModel car, {bool isAgent = false}) {
    final bool scopeChanged = _isAgentBookings != isAgent;
    if (scopeChanged) {
      _reservationService.disposeAll();
    }
    _isAgentBookings = isAgent;

    final String? itemCode = car.itemCode;
    if (isAgent && itemCode != null && itemCode.isNotEmpty) {
      _pendingAgentReservations[itemCode] = car;
    }

    final cars = scopeChanged ? <admin.CarModel>[] : <admin.CarModel>[...state.reservedCars];
    final index = cars.indexWhere((c) => c.itemCode == car.itemCode);
    if (index >= 0) {
      cars[index] = car;
    } else {
      cars.insert(0, car);
    }

    emit(
      state.copyWith(
        isLoading: false,
        errorMessage: null,
        reservedCars: cars,
      ),
    );

    _reservationService.scheduleExpiryForModel(
      car: car,
      onExpired: () => _onItemExpired(car),
      isAgent: isAgent,
    );
  }

  // ─── Cancel reservation: calls endpoint then removes locally ────────────
  // All required fields (lpoNo, storeCode) are taken directly from the CarModel.
  // No Hive map lookups needed.

  Future<void> cancelReservation(admin.CarModel car) async {
    final String lpoNo = car.lpoNo ?? '';
    final int storeCode = int.tryParse(car.storeCode?.toString() ?? '') ?? 0;
    final int customerNo = HiveMethods.getUserCode() != null
        ? int.tryParse(HiveMethods.getUserCode()!) ?? 0
        : 0;
    final int represCode = _isAgentBookings
        ? int.tryParse(HiveMethods.getRepresentativeCode() ?? '') ?? 0
        : int.tryParse(HiveMethods.getRepresentativeNo() ?? '') ?? 0;
    final model = CancelReservedCarModel(
      lpoNo: lpoNo,
      itemCode: car.itemCode ?? '',
      storeCode: storeCode,
      notes: 'Cancelled by user',
      customerNo: customerNo,
      represCode: represCode,
    );

    if (kDebugMode) {
      debugPrint(
        '[CartCubit] Calling cancelReservedCar for ${car.itemCode} '
        '| lpoNo=$lpoNo | storeCode=$storeCode',
      );
    }

    final result = await homeRepo.cancelreservedcar(model);

    result.fold(
      (failure) {
        if (kDebugMode) {
          debugPrint('[CartCubit] cancelReservation failed: ${failure.errMessage}');
        }
        emit(state.copyWith(errorMessage: failure.errMessage));
      },
      (response) {
        if (kDebugMode) {
          debugPrint('[CartCubit] cancelReservation success: ${response.msg}');
        }
        final key = car.itemCode;
        if (_isAgentBookings && key != null && key.isNotEmpty) {
          _pendingAgentReservations.remove(key);
        }
        final msg = response.msg.isNotEmpty ? response.msg : 'تم إلغاء الحجز بنجاح';
        emit(state.copyWith(cancellationMessage: msg));
        unawaited(
          NotificationService.showReservationCancelledNotification(
            carName: car.itemName ?? 'السيارة',
          ),
        );
      },
    );

    // Stop the auto-cancel timer for this car.
    _reservationService.cancelTimer({'itemCode': car.itemCode}, isAgent: _isAgentBookings);

    // Refresh from API (clear the cancellationMessage so it fires only once).
    if (!isClosed) unawaited(loadReservedCars(isAgent: _isAgentBookings));
  }

  // ─── Remove locally only (no endpoint – e.g., after auto-cancel) ─────────

  void removeFromCart(admin.CarModel car) {
    final key = car.itemCode;
    if (_isAgentBookings && key != null && key.isNotEmpty) {
      _pendingAgentReservations.remove(key);
    }
    _reservationService.cancelTimer({
      'itemCode': car.itemCode,
      'name': car.itemName,
    }, isAgent: _isAgentBookings);

    // Refresh the reserved-cars list from API.
    unawaited(loadReservedCars(isAgent: _isAgentBookings));
  }

  // ─── Clear all ───────────────────────────────────────────────────────────

  void clearCart() {
    _reservationService.disposeAll();
    _pendingAgentReservations.clear();
    emit(CartState.initial());
  }

  void rememberReservationStart(
    admin.CarModel car, {
    DateTime? reservedAt,
    bool isAgent = false,
    Duration? reservationWindow,
  }) {
    _reservationService.rememberReservationStart(
      car: car,
      reservedAt: reservedAt,
      isAgent: isAgent,
      reservationWindow: reservationWindow,
    );
  }

  // ─── Restore timers after app restart ────────────────────────────────────
  // Now uses the API data (reservedCars) as the source of truth instead of Hive maps.

  void restoreTimers() {
    _scheduleAllTimers(state.reservedCars);
  }

  // ─── Called when timer fires after the reservation window ends ──────────

  void _onItemExpired(admin.CarModel car) {
    if (kDebugMode) {
      debugPrint('[CartCubit] Item expired, removing from cart: ${car.itemCode}');
    }

    final key = car.itemCode;
    if (_isAgentBookings && key != null && key.isNotEmpty) {
      _pendingAgentReservations.remove(key);
    }
    if (!isClosed && key != null && key.isNotEmpty) {
      final remaining = state.reservedCars
          .where((item) => item.itemCode != key)
          .toList();
      if (remaining.length != state.reservedCars.length) {
        emit(state.copyWith(reservedCars: remaining));
      }
    }

    // Refresh the reserved-cars list from API.
    if (!isClosed) {
      unawaited(loadReservedCars(isAgent: _isAgentBookings));
    }
  }

  // ─── Schedule timers for all currently loaded cars ────────────────────────

  void _scheduleAllTimers(List<admin.CarModel> cars) {
    for (final car in cars) {
      _reservationService.scheduleExpiryForModel(
        car: car,
        onExpired: () => _onItemExpired(car),
        isAgent: _isAgentBookings,
      );
    }
  }

  /// Exposes the expiry [DateTime] for a given [itemCode] so the UI can
  /// render a live countdown. Returns null if there's no active timer
  /// for this item (e.g. state was just loaded and timers haven't been
  /// (re)scheduled yet).
  DateTime? expiryTimeFor(String? itemCode) {
    if (itemCode == null) return null;
    return _reservationService.expiryTimeFor(itemCode);
  }

  @override
  Future<void> close() {
    _reservationService.disposeAll();
    return super.close();
  }

  // ─── Helper ──────────────────────────────────────────────────────────────

  bool isInCart(String itemCode) {
    return state.reservedCars.any((c) => c.itemCode == itemCode);
  }
}
