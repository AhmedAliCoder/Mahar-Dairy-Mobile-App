class PaymentModel {
  const PaymentModel({
    required this.id,
    this.orderId = '',
    this.animalId = '',
    this.amount = 0,
    this.method = '',
    this.status = 'pending',
    this.transactionId = '',
    this.failureReason = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String orderId;
  final String animalId;
  final num amount;
  final String method;
  final String status;
  final String transactionId;
  final String failureReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PaymentModel.fromJson(Map<String, dynamic> json) => PaymentModel(
    id: json['id']?.toString() ?? json['paymentId']?.toString() ?? '',
    orderId: json['orderId']?.toString() ?? '',
    animalId: json['animalId']?.toString() ?? '',
    amount:
        num.tryParse((json['amount'] ?? json['totalAmount'] ?? 0).toString()) ??
        0,
    method:
        json['method']?.toString() ?? json['paymentMethod']?.toString() ?? '',
    status: json['status']?.toString() ?? 'pending',
    transactionId: json['transactionId']?.toString() ?? '',
    failureReason:
        json['failureReason']?.toString() ?? json['error']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
  );
}
