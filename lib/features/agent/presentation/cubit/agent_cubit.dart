import 'dart:typed_data';

import 'package:car/core/error/failures.dart';
import 'package:car/core/network/status.state.dart';
import 'package:car/features/agent/data/model/car_customs_file_model.dart';
import 'package:car/features/agent/data/model/creat_offer_internal_model.dart';
import 'package:car/features/agent/data/model/creat_offer_model.dart';
import 'package:car/features/agent/data/repo/agent_repo.dart';
import 'package:car/features/agent/presentation/cubit/agent_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AgentCubit extends Cubit<AgentState> {
  final AgentRepo agentRepo;

  AgentCubit(this.agentRepo) : super(const AgentState());

  Future<void> getColors(String? searchVal) async {
    emit(state.copyWith(colorsStatus: const StatusState.loading()));
    final result = await agentRepo.getColors(searchVal);
    result.fold(
      (failure) {
        emit(state.copyWith(colorsStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(colorsStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> getCustomer(String? Searchval) async {
    emit(state.copyWith(customersStatus: const StatusState.loading()));
    final result = await agentRepo.getCustomer(Searchval);
    result.fold(
      (failure) {
        emit(state.copyWith(customersStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(customersStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> getOffers(String? Searchval, int REPRESNO, int? LISTNO) async {
    emit(state.copyWith(offersStatus: const StatusState.loading()));
    final result = await agentRepo.getOffers(Searchval, REPRESNO, LISTNO);
    result.fold(
      (failure) {
        emit(state.copyWith(offersStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(offersStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> getExternalOffers(String? searchVal, int represNo, int? listNo) async {
    emit(state.copyWith(externalOffersStatus: const StatusState.loading()));
    final result = await agentRepo.getExternalOffers(searchVal, represNo, listNo);
    result.fold(
      (failure) {
        emit(state.copyWith(externalOffersStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(state.copyWith(externalOffersStatus: StatusState.success(response)));
      },
    );
  }

  Future<void> getSingleOffer(int REPRESNO, int LISTNO) async {
    emit(state.copyWith(singleOfferStatus: const StatusState.loading()));
    final result = await agentRepo.getOffers(null, REPRESNO, LISTNO);
    result.fold(
      (failure) {
        emit(state.copyWith(singleOfferStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        final offer = response.isNotEmpty ? response.first : null;
        emit(state.copyWith(singleOfferStatus: StatusState.success(offer)));
      },
    );
  }

  Future<Either<Failure, Uint8List>> printOfferPrice({
    required int listNo,
    required int listType,
    required bool withChassis,
  }) {
    return agentRepo.printOfferPrice(listNo: listNo, listType: listType, withChassis: withChassis);
  }

  Future<void> addbookingpermission(CreatOfferInternalModel offer) async {
    emit(state.copyWith(bookingPermissionStatus: const StatusState.loading()));
    final result = await agentRepo.addbookingpermission(offer);
    result.fold(
      (failure) {
        emit(state.copyWith(bookingPermissionStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(
          state.copyWith(
            bookingPermissionStatus: StatusState.success(response, message: response.message),
          ),
        );
      },
    );
  }

  Future<Either<Failure, Unit>> addCustomsCard({
    required String itemCode,
    required int listNo,
    required String makeYear,
    required int colorCode,
  }) {
    return agentRepo.addCustomsCard(
      itemCode: itemCode,
      listNo: listNo,
      makeYear: makeYear,
      colorCode: colorCode,
    );
  }

  Future<Either<Failure, List<CarCustomsFileModel>>> getCarsImageData({
    required int id,
    required String makeYear,
  }) {
    return agentRepo.getCarsImageData(id: id, makeYear: makeYear);
  }

  Future<void> addExternalofferprice(CreatOfferModel offer) async {
    emit(state.copyWith(createOfferStatus: const StatusState.loading()));
    final result = await agentRepo.addExternalofferprice(offer);
    result.fold(
      (failure) {
        emit(state.copyWith(createOfferStatus: StatusState.failure(failure.errMessage)));
      },
      (response) {
        emit(
          state.copyWith(
            createOfferStatus: StatusState.success(response, message: response.message),
          ),
        );
      },
    );
  }

  Future<void> getCustomerProfile(String code) async {
    emit(state.copyWith(customerProfileStatus: const StatusState.loading()));
    final result = await agentRepo.getCustomerProfile(code);
    result.fold(
      (failure) {
        emit(state.copyWith(customerProfileStatus: StatusState.failure(failure.errMessage)));
      },
      (profile) {
        emit(state.copyWith(customerProfileStatus: StatusState.success(profile)));
      },
    );
  }

  void resetCreateOfferStatus() {
    emit(state.copyWith(createOfferStatus: const StatusState.initial()));
  }

  void resetBookingPermissionStatus() {
    emit(state.copyWith(bookingPermissionStatus: const StatusState.initial()));
  }

  void resetCustomerProfileStatus() {
    emit(state.copyWith(customerProfileStatus: const StatusState.initial()));
  }
}
