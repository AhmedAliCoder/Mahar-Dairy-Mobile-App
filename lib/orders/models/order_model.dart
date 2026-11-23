class OrderModel {
  final String id;
  final String animalId;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String sellerName;
  final num amount;
  final String status;
  final String paymentMethod;
  final String shippingName;
  final String shippingPhone;
  final String shippingCity;
  final String shippingAddress;
  final String notes;
  final String animalType;
  final String breed;
  final String saleType;
  final String paymentStatus;
  final String mainImage;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.animalId,
    required this.buyerId,
    required this.sellerId,
    this.buyerName = '',
    this.sellerName = '',
    required this.amount,
    required this.status,
    this.paymentMethod = 'cod',
    this.shippingName = '',
    this.shippingPhone = '',
    this.shippingCity = '',
    this.shippingAddress = '',
    this.notes = '',
    this.animalType = '',
    this.breed = '',
    this.saleType = '',
    this.paymentStatus = '',
    this.mainImage = '',
    this.createdAt,
    this.updatedAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id']?.toString() ?? '',
      animalId: json['animalId']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      sellerId: json['sellerId']?.toString() ?? '',
      buyerName: json['buyerName']?.toString() ?? '',
      sellerName: json['sellerName']?.toString() ?? '',
      amount: num.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'pending',
      paymentMethod: json['paymentMethod']?.toString() ?? 'cod',
      shippingName: json['shippingName']?.toString() ?? '',
      shippingPhone: json['shippingPhone']?.toString() ?? '',
      shippingCity: json['shippingCity']?.toString() ?? '',
      shippingAddress: json['shippingAddress']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      animalType: json['animalType']?.toString() ?? '',
      breed: json['breed']?.toString() ?? '',
      saleType: json['saleType']?.toString() ?? '',
      paymentStatus: json['paymentStatus']?.toString() ?? '',
      mainImage: json['mainImage']?.toString() ?? '',
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'animalId': animalId,
      'buyerId': buyerId,
      'sellerId': sellerId,
      'buyerName': buyerName,
      'sellerName': sellerName,
      'amount': amount,
      'status': status,
      'paymentMethod': paymentMethod,
      'shippingName': shippingName,
      'shippingPhone': shippingPhone,
      'shippingCity': shippingCity,
      'shippingAddress': shippingAddress,
      'notes': notes,
      'animalType': animalType,
      'breed': breed,
      'saleType': saleType,
      'paymentStatus': paymentStatus,
      'mainImage': mainImage,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
