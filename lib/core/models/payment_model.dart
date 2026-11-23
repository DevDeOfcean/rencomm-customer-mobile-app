import 'package:equatable/equatable.dart';

class PaymentModel extends Equatable {
  final String id;
  final double amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final String receiptNumber;
  final String? transactionId;
  final String? notes;
  final String? tenantId;
  final String? propertyId;
  final String? leaseId;
  final String? roomId;
  final String? receivedById;
  final String? tenantName;
  final String? propertyName;
  final String? roomNumber;
  final bool isSecurityDeposit;
  final String? receivedByName;
  final String? createdByName;
  final DateTime? lastPaymentDate;
  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    required this.receiptNumber,
    this.transactionId,
    this.notes,
    this.tenantId,
    this.propertyId,
    this.leaseId,
    this.roomId,
    this.receivedById,
    this.tenantName,
    this.propertyName,
    this.roomNumber,
    this.isSecurityDeposit = false,
    this.receivedByName,
    this.createdByName,
    this.lastPaymentDate,
    required this.createdAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = json['paymentDate'] != null
          ? DateTime.parse(json['paymentDate'])
          : DateTime.now();
    } catch (_) {
      parsedDate = DateTime.now();
    }

    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now();
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    // Property name parsing
    String? propName = json['propertyName']?.toString();
    if (propName == null || propName.isEmpty || propName == 'N/A') {
      propName = json['property']?['name']?.toString() ??
          json['room']?['property']?['name']?.toString();
    }

    // Room number parsing
    String? roomNum = json['roomNumber']?.toString();
    if (roomNum == null || roomNum.isEmpty || roomNum == 'N/A') {
      roomNum = json['room']?['number']?.toString();
    }

    // Payment method formatting
    String method = (json['paymentMethod'] ?? 'cash').toString();

    return PaymentModel(
      id: json['id']?.toString() ?? '',
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      paymentMethod: method,
      paymentDate: parsedDate,
      receiptNumber: json['receiptNumber']?.toString() ?? '',
      transactionId: json['transactionId']?.toString(),
      notes: json['notes']?.toString(),
      tenantId: json['tenantId']?.toString() ?? '',
      propertyId: json['propertyId']?.toString() ?? '',
      leaseId: json['leaseId']?.toString(),
      roomId: json['roomId']?.toString(),
      receivedById: json['receivedById']?.toString() ?? '',
      tenantName: json['tenantName']?.toString() ?? json['tenant']?['name']?.toString(),
      propertyName: propName,
      roomNumber: roomNum,
      isSecurityDeposit: json['isSecurityDeposit'] == true ||
          json['isSecurityDeposit'] == 1 ||
          json['isSecurityDeposit']?.toString() == 'true',
      receivedByName: json['receivedByName']?.toString() ??
          json['receivedBy']?['name']?.toString(),
      createdByName: json['createdByName']?.toString() ??
          json['createdBy']?['name']?.toString(),
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'paymentDate': paymentDate.toIso8601String(),
      'receiptNumber': receiptNumber,
      'transactionId': transactionId,
      'notes': notes,
      'tenantId': tenantId,
      'propertyId': propertyId,
      'leaseId': leaseId,
      'roomId': roomId,
      'isSecurityDeposit': isSecurityDeposit,
      'receivedById': receivedById,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        amount,
        paymentMethod,
        paymentDate,
        receiptNumber,
        transactionId,
        notes,
        tenantId,
        propertyId,
        leaseId,
        roomId,
        receivedById,
        tenantName,
        propertyName,
        roomNumber,
        isSecurityDeposit,
        receivedByName,
        createdByName,
        createdAt,
      ];
}
