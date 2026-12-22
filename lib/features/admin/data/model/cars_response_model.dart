import 'dart:convert';

import 'package:car/core/network/contants.dart';
import 'package:equatable/equatable.dart';

String? _reservationDateValue(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key]?.toString().trim();
    if (value != null && value.isNotEmpty && value.toLowerCase() != 'null') {
      return value;
    }
  }

  // Some API responses change the casing or add an underscore to the same
  // reservation field. Match those variants without changing the value sent
  // by the backend.
  final normalizedJson = <String, dynamic>{
    for (final entry in json.entries)
      entry.key.toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ''):
          entry.value,
  };
  for (final key in keys) {
    final normalizedKey = key.toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    final value = normalizedJson[normalizedKey]?.toString().trim();
    if (value != null && value.isNotEmpty && value.toLowerCase() != 'null') {
      return value;
    }
  }
  return null;
}

class CarsModel extends Equatable {
  final List<CarModel> data;

  const CarsModel({required this.data});

  factory CarsModel.fromJson(Map<String, dynamic> json) {
    final List<dynamic> parsedData = json['Data'] != null
        ? jsonDecode(json['Data'])
        : [];

    return CarsModel(
      data: parsedData.map((e) => CarModel.fromJson(e)).toList(),
    );
  }

  @override
  List<Object?> get props => [data];
}

class CarModel extends Equatable {
  final String? itemCode;
  final String? itemName;
  final int? groupCode;
  final String? storeCode;
  final int? carStatus;
  final int? carType;
  final String? chassisNo;
  final String? bodyColor;
  final int? transmission;
  final String? fuelType;
  final int? makeYear;
  final double? costPrice;
  final double? salePrice;
  final int? colorCode;
  final bool? mobileShow;
  final String? customerName;
  final String? ADVANCED_AMOUNT;
  final String? carimage;
  final String? color;
  final String? Luxury;

  /// LPO number returned by the reserved-cars endpoint (LPONO field).
  final String? lpoNo;
  final String? lpoDate;

  /// Reservation end timestamp when the backend exposes it, so bank bookings
  /// keep their three-day window even without a local stored expiry.
  final String? reservationEnd;
  final String? reservedName;
  final double? advancedAmount;
  final String? transDate;
  final double? paintingsVal;
  final String? specificName;
  final String? storeName;
  final String? transNo;
  final double? transNet;

  /// Returns individual specification items parsed from [specificName].
  List<String> get specificSpecifications {
    if (specificName == null || specificName!.trim().isEmpty) return [];
    return specificName!
        .split(RegExp(r'[;\n؛]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  const CarModel({
    this.ADVANCED_AMOUNT,
    this.itemCode,
    this.itemName,
    this.groupCode,
    this.storeCode,
    this.carStatus,
    this.carType,
    this.chassisNo,
    this.bodyColor,
    this.transmission,
    this.fuelType,
    this.makeYear,
    this.costPrice,
    this.salePrice,
    this.colorCode,
    this.mobileShow,
    this.lpoNo,
    this.lpoDate,
    this.reservationEnd,
    this.reservedName,
    this.advancedAmount,
    this.transDate,
    this.customerName,
    this.carimage,
    this.color,
    this.paintingsVal,
    this.specificName,
    this.Luxury,
    this.storeName,
    this.transNo,
    this.transNet,
  });

  factory CarModel.fromJson(Map<String, dynamic> json) {
    return CarModel(
      itemCode: json['ITEM_CODE'],
      itemName: json['ITEM_NAME'] ?? json['ITEMS_NAME'],
      groupCode: json['GROUP_CODE'],
      storeCode:
          json['STORE_CODE']?.toString() ?? json['STORECODE']?.toString(),
      carStatus: json['CAR_STATUS'],
      carType: json['CAR_TYPE'],
      chassisNo: json['CHASSIS_NO'],
      bodyColor: json['BODY_COLOR'] ?? json['Color'],
      transmission: json['TRANSMISSION'],
      fuelType: json['FUEL_TYPE'],
      makeYear: json['MAKE_YEAR'],
      costPrice:
          (json['COST_PRICE'] as num?)?.toDouble() ??
          double.tryParse(json['COST_PRICE']?.toString() ?? ''),
      salePrice:
          (json['SALE_PRICE'] as num?)?.toDouble() ??
          double.tryParse(json['SALE_PRICE']?.toString() ?? '') ??
          (json['Sale_Price'] as num?)?.toDouble() ??
          (json['salePrice'] as num?)?.toDouble() ??
          (json['PRICE'] as num?)?.toDouble() ??
          double.tryParse(json['PRICE']?.toString() ?? '') ??
          (json['PRICE_DEALING'] as num?)?.toDouble() ??
          (json['TRANS_NET'] as num?)?.toDouble(),
      colorCode: json['COLOR_CODE'],
      mobileShow: json['MobileShow'],
      reservedName: json['REPRES_NAME']?.toString(),
      advancedAmount:
          (json['ADVANCED_AMOUNT'] as num?)?.toDouble() ??
          double.tryParse(json['ADVANCED_AMOUNT']?.toString() ?? ''),
      transDate: json['TRANS_DATE']?.toString(),
      lpoNo: json['LPONO']?.toString() ?? json['LPO_NO']?.toString(),
      lpoDate: _reservationDateValue(json, const [
        'LPODATE',
        'LPO_DATE',
        'RESERVBEGIN',
        'RESERV_BEGIN',
        'RESERVATION_BEGIN',
        'RESERVATION_START',
        'TRANS_DATE',
      ]),
      reservationEnd: _reservationDateValue(json, const [
        'RESERVEND',
        'RESERV_END',
        'RESERVATION_END',
        'RESERVATIONEND',
        'LPOEND',
        'LPO_END',
        'LDATE',
        'L_DATE',
        'ENDDATE',
        'END_DATE',
      ]),
      customerName: json['CUSTOMER_NAME']?.toString(),
      ADVANCED_AMOUNT: json['ADVANCED_AMOUNT']?.toString(),
      carimage:
          json['carimage']?.toString() ??
          json['CAR_IMAGE']?.toString() ??
          json['carImage']?.toString(),
      color: json['Color']?.toString(),
      paintingsVal:
          (json['PaintingsVal'] as num?)?.toDouble() ??
          (json['PAINTINGS_VAL'] as num?)?.toDouble() ??
          (json['paintingsVal'] as num?)?.toDouble() ??
          double.tryParse(json['PaintingsVal']?.toString() ?? '') ??
          double.tryParse(json['PAINTINGS_VAL']?.toString() ?? '') ??
          double.tryParse(json['paintingsVal']?.toString() ?? ''),
      specificName: () {
        final raw =
            json['SPECIFIC_NAME']?.toString() ??
            json['specificName']?.toString();
        if (raw == null || raw.trim().isEmpty || raw.toLowerCase() == 'null')
          return null;
        return raw.trim();
      }(),
      Luxury:
          json['LUXURY']?.toString() ??
          json['luxury']?.toString() ??
          json['Luxury']?.toString(),
      storeName: () {
        final raw =
            json['STORE_NAME'] ??
            json['storeName'] ??
            json['StoreName'] ??
            json['STORE_ENAME'] ??
            json['store_name'] ??
            json['STORENAME'] ??
            json['store'];
        if (raw == null ||
            raw.toString().trim().isEmpty ||
            raw.toString().toLowerCase() == 'null') {
          return null;
        }
        return raw.toString().trim();
      }(),
      transNo: json['TRANS_NO']?.toString(),
      transNet:
          (json['TRANS_NET'] as num?)?.toDouble() ??
          double.tryParse(json['TRANS_NET']?.toString() ?? ''),
    );
  }

  String? get luxury => Luxury;

  List<String> get imageUrls {
    if (carimage == null ||
        carimage!.trim().isEmpty ||
        carimage!.trim().toLowerCase() == 'null') {
      return const [];
    }

    return carimage!
        .split(',')
        .map((image) {
          final path = image.trim();
          if (path.isEmpty) return '';
          final url = path.startsWith('http://') || path.startsWith('https://')
              ? path
              : '${Constants.baseImage}${path.replaceFirst(RegExp(r'^[/\\]+'), '')}';
          return Uri.encodeFull(url);
        })
        .where((image) => image.isNotEmpty)
        .toList();
  }

  @override
  List<Object?> get props => [
    itemCode,
    itemName,
    groupCode,
    storeCode,
    carStatus,
    carType,
    chassisNo,
    bodyColor,
    transmission,
    fuelType,
    makeYear,
    costPrice,
    salePrice,
    colorCode,
    mobileShow,
    lpoNo,
    lpoDate,
    reservationEnd,
    reservedName,
    customerName,
    ADVANCED_AMOUNT,
    carimage,
    paintingsVal,
    specificName,
    Luxury,
    storeName,
  ];
}
