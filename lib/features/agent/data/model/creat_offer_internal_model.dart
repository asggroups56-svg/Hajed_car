import 'package:equatable/equatable.dart';

class CreatOfferInternalModel extends Equatable {
  final String listNos;
  final String listNo;
  final DateTime? listDate; // تاريخ الحركة
  final String actListNo;
  final String listDesc;
  final String analytical;
  final int customerNo; // العميل
  final int represCode; // المندوب
  final DateTime? taamedDate; // تاريخ التعميد
  final DateTime? lastDate; // آخر موعد للتسليم
  final int areaNo;
  final int resType;
  final String paymentType;
  final String taamedNo;
  final double guarPrimary;
  final double guarFinal;
  final int deliveryPeriod;
  final int listPeriod;
  final DateTime? begDate; // تاريخ بداية التوريد
  final DateTime? endDate; // تاريخ نهاية التوريد
  final String receivePlace;
  final String notes;
  final String terms; // مواصفات العرض
  final double total; // الإجمالي
  final List<QuotationItemModel> subList;
  final String? CUSTOMERNAME;

  const CreatOfferInternalModel({
    this.listNos = '',
    this.listNo = '',
    this.listDate,
    this.actListNo = '',
    this.listDesc = '',
    this.analytical = '',
    this.customerNo = 0,
    this.represCode = 0,
    this.taamedDate,
    this.lastDate,
    this.areaNo = 0,
    this.resType = 0,
    this.paymentType = '',
    this.taamedNo = '',
    this.guarPrimary = 0,
    this.guarFinal = 0,
    this.deliveryPeriod = 0,
    this.listPeriod = 0,
    this.begDate,
    this.endDate,
    this.receivePlace = '',
    this.notes = '',
    this.terms = '',
    this.total = 0,
    this.subList = const [],
    this.CUSTOMERNAME,
  });

  factory CreatOfferInternalModel.fromJson(Map<String, dynamic> json) {
    return CreatOfferInternalModel(
      listNos: _toString(json['LISTNOs']),
      listNo: _toString(json['LISTNO']),
      listDate: _toDate(json['LISTDATE']),
      actListNo: _toString(json['ACTLISTNO']),
      listDesc: _toString(json['LISTDESC']),
      analytical: _toString(json['ANALYTICAL']),
      customerNo: _toInt(json['CUSTOMERNO']),
      represCode: _toInt(json['REPRESCODE']),
      taamedDate: _toDate(json['TAAMEDDATE']),
      lastDate: _toDate(json['LASTDATE']),
      areaNo: _toInt(json['AREANO']),
      resType: _toInt(json['RESTYPE']),
      paymentType: _toString(json['PAYMENTTYPE']),
      taamedNo: _toString(json['TAAMEDNO']),
      guarPrimary: _toDouble(json['GUARPRIMARY']),
      guarFinal: _toDouble(json['GUARFINAL']),
      deliveryPeriod: _toInt(json['DELIVERYPERIOD']),
      listPeriod: _toInt(json['LISTPERIOD']),
      begDate: _toDate(json['BEGDATE']),
      endDate: _toDate(json['ENDDATE']),
      receivePlace: _toString(json['RECEIVEPLACE']),
      notes: _toString(json['NOTES']),
      terms: _toString(json['TERMS']),
      total: _toDouble(json['TOTAL']),
      subList: (json['sub_list'] as List? ?? [])
          .map((e) => QuotationItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      CUSTOMERNAME: _toString(json['CUSTOMERNAME']),
    );
  }

  Map<String, dynamic> toJson() => {
    'LISTNOs': listNos,
    'LISTNO': listNo,
    'LISTDATE': _formatDateTime(listDate),
    'ACTLISTNO': actListNo,
    'LISTDESC': listDesc,
    'ANALYTICAL': analytical,
    'CUSTOMERNO': customerNo,
    'REPRESCODE': represCode,
    'TAAMEDDATE': _formatDate(taamedDate),
    'LASTDATE': _formatDate(lastDate),
    'AREANO': areaNo,
    'RESTYPE': resType,
    'PAYMENTTYPE': paymentType,
    'TAAMEDNO': taamedNo,
    'GUARPRIMARY': guarPrimary,
    'GUARFINAL': guarFinal,
    'DELIVERYPERIOD': deliveryPeriod,
    'LISTPERIOD': listPeriod,
    'BEGDATE': _formatDate(begDate),
    'ENDDATE': _formatDate(endDate),
    'RECEIVEPLACE': receivePlace,
    'NOTES': notes,
    'TERMS': terms,
    'TOTAL': total,
    'sub_list': subList.map((e) => e.toJson()).toList(),
    'CUSTOMERNAME': CUSTOMERNAME,
  };

  CreatOfferInternalModel copyWith({
    String? listNos,
    String? listNo,
    DateTime? listDate,
    String? actListNo,
    String? listDesc,
    String? analytical,
    int? customerNo,
    int? represCode,
    DateTime? taamedDate,
    DateTime? lastDate,
    int? areaNo,
    int? resType,
    String? paymentType,
    String? taamedNo,
    double? guarPrimary,
    double? guarFinal,
    int? deliveryPeriod,
    int? listPeriod,
    DateTime? begDate,
    DateTime? endDate,
    String? receivePlace,
    String? notes,
    String? terms,
    double? total,
    List<QuotationItemModel>? subList,
    String? CUSTOMERNAME,
  }) {
    return CreatOfferInternalModel(
      listNos: listNos ?? this.listNos,
      listNo: listNo ?? this.listNo,
      listDate: listDate ?? this.listDate,
      actListNo: actListNo ?? this.actListNo,
      listDesc: listDesc ?? this.listDesc,
      analytical: analytical ?? this.analytical,
      customerNo: customerNo ?? this.customerNo,
      represCode: represCode ?? this.represCode,
      taamedDate: taamedDate ?? this.taamedDate,
      lastDate: lastDate ?? this.lastDate,
      areaNo: areaNo ?? this.areaNo,
      resType: resType ?? this.resType,
      paymentType: paymentType ?? this.paymentType,
      taamedNo: taamedNo ?? this.taamedNo,
      guarPrimary: guarPrimary ?? this.guarPrimary,
      guarFinal: guarFinal ?? this.guarFinal,
      deliveryPeriod: deliveryPeriod ?? this.deliveryPeriod,
      listPeriod: listPeriod ?? this.listPeriod,
      begDate: begDate ?? this.begDate,
      endDate: endDate ?? this.endDate,
      receivePlace: receivePlace ?? this.receivePlace,
      notes: notes ?? this.notes,
      terms: terms ?? this.terms,
      total: total ?? this.total,
      subList: subList ?? this.subList,
      CUSTOMERNAME: CUSTOMERNAME ?? this.CUSTOMERNAME,
    );
  }

  @override
  List<Object?> get props => [
    listNos,
    listNo,
    listDate,
    actListNo,
    listDesc,
    analytical,
    customerNo,
    represCode,
    taamedDate,
    lastDate,
    areaNo,
    resType,
    paymentType,
    taamedNo,
    guarPrimary,
    guarFinal,
    deliveryPeriod,
    listPeriod,
    begDate,
    endDate,
    receivePlace,
    notes,
    terms,
    total,
    subList,
    CUSTOMERNAME,
  ];
}

class QuotationItemModel extends Equatable {
  final String itemCode; // كود السيارة
  final String itemName; // اسم السيارة
  final int colorCode; // كود اللون
  final String chassisNo; // رقم الشاسيه
  final int makeYear; // سنة الصنع
  final int qnty; // الكمية
  final double price; // السعر
  final String note; // المواصفات
  final double taxVal; // الضريبة
  final double paintingsVal; // قيمة اللوحات
  final String groupCode;

  const QuotationItemModel({
    this.itemCode = '',
    this.itemName = '',
    this.colorCode = 0,
    this.chassisNo = '',
    this.makeYear = 0,
    this.qnty = 1,
    this.price = 0,
    this.note = '',
    this.taxVal = 0,
    this.paintingsVal = 0,
    this.groupCode = '',
  });

  factory QuotationItemModel.fromJson(Map<String, dynamic> json) {
    return QuotationItemModel(
      itemCode: _toString(json['ITEM_CODE']),
      itemName: _toString(json['ITEM_NAME']),
      colorCode: _toInt(json['COLOR_CODE']),
      chassisNo: _toString(json['CHASSIS_NO']),
      makeYear: _toInt(json['MAKE_YEAR']),
      qnty: _toInt(json['QNTY']),
      price: _toDouble(json['PRICE']),
      note: _toString(json['NOTE']),
      taxVal: _toDouble(json['TAX_VAL']),
      paintingsVal: _toDouble(json['PAINTINGS_VAL']),
      groupCode: _toString(json['GROUP_CODE']),
    );
  }

  Map<String, dynamic> toJson() => {
    'ITEM_CODE': itemCode,
    'ITEM_NAME': itemName,
    'COLOR_CODE': colorCode,
    'CHASSIS_NO': chassisNo,
    'MAKE_YEAR': makeYear,
    'QNTY': qnty,
    'PRICE': price,
    'NOTE': note,
    'TAX_VAL': taxVal,
    'PAINTINGS_VAL': paintingsVal,
    'GROUP_CODE': groupCode,
  };

  QuotationItemModel copyWith({
    String? itemCode,
    String? itemName,
    int? colorCode,
    String? chassisNo,
    int? makeYear,
    int? qnty,
    double? price,
    String? note,
    double? taxVal,
    double? paintingsVal,
    String? groupCode,
  }) {
    return QuotationItemModel(
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      colorCode: colorCode ?? this.colorCode,
      chassisNo: chassisNo ?? this.chassisNo,
      makeYear: makeYear ?? this.makeYear,
      qnty: qnty ?? this.qnty,
      price: price ?? this.price,
      note: note ?? this.note,
      taxVal: taxVal ?? this.taxVal,
      paintingsVal: paintingsVal ?? this.paintingsVal,
      groupCode: groupCode ?? this.groupCode,
    );
  }

  @override
  List<Object?> get props => [
    itemCode,
    itemName,
    colorCode,
    chassisNo,
    makeYear,
    qnty,
    price,
    note,
    taxVal,
    paintingsVal,
    groupCode,
  ];
}

String _toString(dynamic v) => v?.toString() ?? '';

int _toInt(dynamic v) => num.tryParse(v?.toString() ?? '')?.toInt() ?? 0;

double _toDouble(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0;

DateTime? _toDate(dynamic v) => DateTime.tryParse(v?.toString() ?? '');

// yyyy-MM-dd
String _formatDate(DateTime? d) => d == null ? '' : d.toIso8601String().split('T').first;

// yyyy-MM-ddTHH:mm:ss
String _formatDateTime(DateTime? d) => d == null ? '' : d.toIso8601String().split('.').first;
