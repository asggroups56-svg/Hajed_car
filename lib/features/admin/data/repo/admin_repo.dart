import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/error/failures.dart';
import 'package:car/core/network/api_consumer.dart';
import 'package:car/core/network/end_points.dart';
import 'package:car/features/admin/data/model/cars_response_model.dart';
import 'package:car/features/admin/data/model/customer_model.dart';
import 'package:car/features/admin/data/model/representative_model.dart';
import 'package:car/features/admin/data/model/stock_statistics_model.dart';
import 'package:car/features/home/data/model/cancel_reserved_car_model.dart';
import 'package:car/features/home/data/model/cancel_reserved_car_response_model.dart';
import 'package:dartz/dartz.dart';

abstract interface class AdminRepo {
  Future<Either<Failure, List<StockStatisticsModel>>> getcarscount();
  Future<Either<Failure, CarsModel>> getCars(int carstatus, int? CUSTOMER_NO, {int? represCode});
  Future<Either<Failure, List<RepresentativeModel>>> searchRepresentatives(String? searchVal);
  Future<Either<Failure, List<CustomerModel>>> searchCustomers(String? searchVal);
  Future<Either<Failure, List<CustomerModel>>> searchSuppliers(String? searchVal);
  Future<Either<Failure, CancelReservedCarResponseModel>> cancelreservedcar(
    CancelReservedCarModel model,
  );
  Future<Either<Failure, Unit>> cancelReservedCar({
    required String lpoNo,
    required String chassisNo,
    required String itemCode,
  });
}

class AdminRepoImp implements AdminRepo {
  final ApiConsumer apiConsumer;

  AdminRepoImp({required this.apiConsumer});

  @override
  Future<Either<Failure, List<StockStatisticsModel>>> getcarscount() async {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.get(EndPoints.getcarscount);
        return StockStatisticsModel.listFromResponse(response['Data']);
      },
    );
  }

  @override
  Future<Either<Failure, CarsModel>> getCars(
    int carstatus,
    int? CUSTOMER_NO, {
    int? represCode,
  }) async {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.get(
          EndPoints.getcars,
          queryParameters: {
            'carstatus': carstatus,
            'CUSTOMER_NO': CUSTOMER_NO ?? '',
            'REPRESCODE': represCode ?? '',
          },
        );
        return CarsModel.fromJson(response);
      },
    );
  }

  @override
  Future<Either<Failure, List<RepresentativeModel>>> searchRepresentatives(
    String? searchVal,
  ) async {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.get(
          EndPoints.customer,
          queryParameters: {'TableName': 'sp_REPRES_DATA_search_sel', 'Searchval': searchVal},
        );
        return RepresentativeModel.listFromResponse(response['Data'] ?? response);
      },
    );
  }

  @override
  Future<Either<Failure, List<CustomerModel>>> searchCustomers(String? searchVal) async {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.get(
          EndPoints.customer,
          queryParameters: {'TableName': 'sp_CUSTOMER_DATA_search_sel', 'Searchval': searchVal},
        );
        return CustomerModel.listFromResponse(response['Data'] ?? response);
      },
    );
  }

  @override
  Future<Either<Failure, List<CustomerModel>>> searchSuppliers(String? searchVal) async {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.get(
          EndPoints.customer,
          queryParameters: {'TableName': 'sp_Supplier_DATA_search_sel', 'Searchval': searchVal},
        );
        return CustomerModel.listFromResponse(response['Data'] ?? response);
      },
    );
  }

  Future<Either<Failure, CancelReservedCarResponseModel>> cancelreservedcar(
    CancelReservedCarModel model,
  ) {
    return handleDioRequest(
      request: () async {
        final response = await apiConsumer.post(
          EndPoints.cancelreservedcar,
          body: model.toJson(),
          headers: {'username': Uri.encodeComponent(HiveMethods.getUserName().toString())},
        );
        final result = CancelReservedCarResponseModel.fromJson(response);

        // if (result.success) {
        //   try {
        //     await _sendCancelFcmNotification(model);
        //   } catch (e) {
        //     if (kDebugMode) {
        //       print('[cancelreservedcar FCM Error] $e');
        //     }
        //   }
        // }

        return result;
      },
    );
  }

  @override
  Future<Either<Failure, Unit>> cancelReservedCar({
    required String lpoNo,
    required String chassisNo,
    required String itemCode,
    int storeCode = 1,
    int customerNo = 0,
    int represCode = 0,
  }) async {
    final result = await cancelreservedcar(
      CancelReservedCarModel(
        lpoNo: lpoNo,
        itemCode: itemCode,
        storeCode: storeCode,
        notes: 'Admin cancelled reservation ($chassisNo)',
        customerNo: customerNo,
        represCode: represCode,
      ),
    );
    return result.map((_) => unit);
  }
}
