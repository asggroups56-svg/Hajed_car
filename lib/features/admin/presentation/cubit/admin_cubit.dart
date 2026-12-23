import 'dart:typed_data';

import 'package:car/core/network/status.state.dart';
import 'package:car/features/admin/data/model/sales_report_request_model.dart';
import 'package:car/features/admin/data/repo/admin_repo.dart';
import 'package:car/features/admin/presentation/cubit/admin_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminCubit extends Cubit<AdminState> {
  AdminRepo adminRepo;
  int _carsStatusRequestId = 0;
  int _salesReportRequestId = 0;

  AdminCubit(this.adminRepo) : super(AdminState());

  Future<void> getCarsCountStatus() async {
    emit(state.copyWith(getCarsCountStatus: const StatusState.loading()));
    final result = await adminRepo.getcarscount();
    result.fold(
      (failure) {
        emit(state.copyWith(getCarsCountStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(getCarsCountStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> getCarsStatus(int carstatus, int? CUSTOMER_NO, {int? represCode}) async {
    final requestId = ++_carsStatusRequestId;
    emit(state.copyWith(getCarsStatus: const StatusState.loading()));
    final result = await adminRepo.getCars(carstatus, CUSTOMER_NO, represCode: represCode);
    if (requestId != _carsStatusRequestId) return;

    result.fold(
      (failure) {
        emit(state.copyWith(getCarsStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(getCarsStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> searchRepresentatives(String? searchVal) async {
    emit(state.copyWith(searchRepresentativesStatus: const StatusState.loading()));
    final result = await adminRepo.searchRepresentatives(searchVal);
    result.fold(
      (failure) {
        emit(state.copyWith(searchRepresentativesStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(searchRepresentativesStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> searchCustomers(String? searchVal) async {
    emit(state.copyWith(searchCustomersStatus: const StatusState.loading()));
    final result = await adminRepo.searchCustomers(searchVal);
    result.fold(
      (failure) {
        emit(state.copyWith(searchCustomersStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(searchCustomersStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> searchSuppliers(String? searchVal) async {
    emit(state.copyWith(searchSuppliersStatus: const StatusState.loading()));
    final result = await adminRepo.searchSuppliers(searchVal);
    result.fold(
      (failure) {
        emit(state.copyWith(searchSuppliersStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(searchSuppliersStatus: StatusState.success(response)));
      },
    );
  }

  Future<bool> cancelReservedCar({
    required String lpoNo,
    required String chassisNo,
    required String itemCode,
  }) async {
    final result = await adminRepo.cancelReservedCar(
      lpoNo: lpoNo,
      chassisNo: chassisNo,
      itemCode: itemCode,
    );
    return result.fold((_) => false, (_) {
      getCarsStatus(2, null);
      getCarsCountStatus();
      return true;
    });
  }

  Future<void> getSalesReport(SalesReportRequestModel model) async {
    final requestId = ++_salesReportRequestId;
    emit(state.copyWith(salesReportStatus: const StatusState.loading()));
    final result = await adminRepo.getSalesReportPdf(model);
    if (isClosed || requestId != _salesReportRequestId) return;

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            salesReportStatus: StatusState.failure(
              failure.errMessage,
              statusCode: failure.statusCode,
            ),
          ),
        );
      },
      (Uint8List bytes) {
        emit(state.copyWith(salesReportStatus: StatusState.success(bytes)));
      },
    );
  }

  void resetSalesReportStatus() {
    if (isClosed) return;
    _salesReportRequestId++;
    emit(state.copyWith(salesReportStatus: const StatusState.initial()));
  }
}
