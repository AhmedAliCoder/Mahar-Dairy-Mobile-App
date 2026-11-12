class PaymentQuote {
  const PaymentQuote({
    required this.animalId,
    required this.animalType,
    required this.breed,
    required this.mainImage,
    required this.sellerName,
    required this.animalPrice,
    required this.commission,
    required this.totalAmount,
  });

  final String animalId;
  final String animalType;
  final String breed;
  final String mainImage;
  final String sellerName;
  final num animalPrice;
  final num commission;
  final num totalAmount;

  factory PaymentQuote.fromJson(Map<String, dynamic> json) => PaymentQuote(
    animalId: json['animalId']?.toString() ?? '',
    animalType: json['animalType']?.toString() ?? '',
    breed: json['breed']?.toString() ?? '',
    mainImage: json['mainImage']?.toString() ?? '',
    sellerName: json['sellerName']?.toString() ?? 'Seller',
    animalPrice: _number(json['animalPrice']),
    commission: _number(json['commission']),
    totalAmount: _number(json['totalAmount']),
  );
}

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.orderId,
    required this.transactionId,
    required this.method,
    required this.status,
    required this.amount,
    required this.commission,
    required this.totalAmount,
    this.buyerName = '',
    this.sellerName = '',
    this.animalType = '',
    this.breed = '',
    this.mainImage = '',
    this.createdAt,
  });

  final String id;
  final String orderId;
  final String transactionId;
  final String method;
  final String status;
  final num amount;
  final num commission;
  final num totalAmount;
  final String buyerName;
  final String sellerName;
  final String animalType;
  final String breed;
  final String mainImage;
  final DateTime? createdAt;

  bool get isCashOnDelivery => method == 'cod';

  factory PaymentModel.fromJson(Map<String, dynamic> json) => PaymentModel(
    id: json['id']?.toString() ?? '',
    orderId: json['orderId']?.toString() ?? '',
    transactionId: json['transactionId']?.toString() ?? '',
    method:
        json['method']?.toString() ?? json['paymentMethod']?.toString() ?? '',
    status: json['status']?.toString() ?? 'pending',
    amount: _number(json['amount'] ?? json['animalPrice']),
    commission: _number(json['commission']),
    totalAmount: _number(json['totalAmount'] ?? json['amount']),
    buyerName: json['buyerName']?.toString() ?? '',
    sellerName: json['sellerName']?.toString() ?? '',
    animalType: json['animalType']?.toString() ?? '',
    breed: json['breed']?.toString() ?? '',
    mainImage: json['mainImage']?.toString() ?? '',
    createdAt: DateTime.tryParse(
      json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '',
    ),
  );
}

num _number(dynamic value) => num.tryParse(value?.toString() ?? '') ?? 0;
