import 'package:equatable/equatable.dart';

class SalesReportRequestModel extends Equatable {
  final int? fromSalesman;
  final int? toSalesman;
  final DateTime fromDate;
  final DateTime toDate;
  final int? fromCustomerNo;
  final int? toCustomerNo;

  const SalesReportRequestModel({
    this.fromSalesman,
    this.toSalesman,
    required this.fromDate,
    required this.toDate,
    this.fromCustomerNo,
    this.toCustomerNo,
  });

  Map<String, dynamic> toJson() {
    return {
      'FromSalesman': fromSalesman,
      'ToSalesman': toSalesman,
      'FromDate': _formatDate(fromDate),
      'ToDate': _formatDate(toDate),
      'FromCustomerNo': fromCustomerNo,
      'ToCustomerNo': toCustomerNo,
    };
  }

  static String _formatDate(DateTime date) => date.toIso8601String().split('T').first;

  @override
  List<Object?> get props => [
    fromSalesman,
    toSalesman,
    fromDate,
    toDate,
    fromCustomerNo,
    toCustomerNo,
  ];
}
