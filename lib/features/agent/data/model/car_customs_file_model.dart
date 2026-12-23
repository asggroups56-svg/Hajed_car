import 'dart:convert';

import 'package:car/core/config/app_config.dart';
import 'package:equatable/equatable.dart';

class CarCustomsFileModel extends Equatable {
  final int ser;
  final int transCode;
  final int transType;
  final int pageId;
  final String? fileName;
  final String filePath;
  final String? notes;
  final bool customsCard;
  final int? colorCode;

  const CarCustomsFileModel({
    this.ser = 0,
    this.transCode = 0,
    this.transType = 0,
    this.pageId = 0,
    this.fileName,
    this.filePath = '',
    this.notes,
    this.customsCard = false,
    this.colorCode,
  });

  String get fullUrl {
    final clean = filePath.trim();
    if (clean.isEmpty) return '';
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    return '${AppConfig.baseImage}$clean';
  }

  bool get isPdf => filePath.trim().toLowerCase().endsWith('.pdf');

  bool get isImage {
    final lower = filePath.trim().toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');
  }

  factory CarCustomsFileModel.fromJson(Map<String, dynamic> json) {
    return CarCustomsFileModel(
      ser: num.tryParse(json['ser']?.toString() ?? '')?.toInt() ?? 0,
      transCode: num.tryParse(json['Transcode']?.toString() ?? '')?.toInt() ?? 0,
      transType: num.tryParse(json['Transtype']?.toString() ?? '')?.toInt() ?? 0,
      pageId: num.tryParse(json['pageid']?.toString() ?? '')?.toInt() ?? 0,
      fileName: json['File_name']?.toString(),
      filePath: json['File_path']?.toString() ?? '',
      notes: json['Notes']?.toString(),
      customsCard: json['Customs_card'] == true || json['Customs_card']?.toString() == '1',
      colorCode: num.tryParse(json['color_code']?.toString() ?? '')?.toInt(),
    );
  }

  static List<CarCustomsFileModel> listFromResponse(dynamic data) {
    if (data == null) return const [];
    final List<dynamic> list;
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return const [];
      final decoded = jsonDecode(trimmed);
      list = decoded is List ? decoded : const [];
    } else if (data is List) {
      list = data;
    } else {
      return const [];
    }
    return list
        .whereType<Map>()
        .map((e) => CarCustomsFileModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  List<Object?> get props => [
    ser,
    transCode,
    transType,
    pageId,
    fileName,
    filePath,
    notes,
    customsCard,
    colorCode,
  ];
}
