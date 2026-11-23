import 'dart:convert';

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

num? _parseNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  return num.tryParse(value.toString());
}

class AnimalCalf {
  const AnimalCalf({
    required this.gender,
    required this.color,
    required this.age,
    required this.weight,
    required this.health,
  });

  final String gender;
  final String color;
  final String age;
  final String weight;
  final String health;

  Map<String, dynamic> toJson() => {
    'gender': gender,
    'color': color,
    'age': age,
    'weight': weight,
    'health': health,
  };

  factory AnimalCalf.fromJson(Map<String, dynamic> json) => AnimalCalf(
    gender: json['gender']?.toString() ?? '',
    color: json['color']?.toString() ?? '',
    age: json['age']?.toString() ?? '',
    weight: json['weight']?.toString() ?? '',
    health: json['health']?.toString() ?? '',
  );
}

class AnimalPricePrediction {
  const AnimalPricePrediction({
    required this.predictedPrice,
    required this.modelVersion,
    this.requestId = '',
    this.predictionDate,
    this.confidence,
  });

  final num predictedPrice;
  final String modelVersion;
  final String requestId;
  final DateTime? predictionDate;
  final double? confidence;

  factory AnimalPricePrediction.fromJson(Map<String, dynamic> json) {
    final price =
        _parseNum(
          json['aiPredictedPrice'] ?? json['predictedPrice'] ?? json['price'],
        ) ??
        0;
    return AnimalPricePrediction(
      predictedPrice: price,
      modelVersion:
          json['aiModelVersion']?.toString() ??
          json['modelVersion']?.toString() ??
          '',
      requestId: json['requestId']?.toString() ?? '',
      predictionDate: _parseDate(
        json['aiPredictionDate'] ?? json['predictionDate'],
      ),
      confidence:
          _parseNum(
            json['confidence'] ?? json['aiPredictionConfidence'],
          )?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'aiPredictedPrice': predictedPrice,
    if (modelVersion.isNotEmpty) 'aiModelVersion': modelVersion,
    if (requestId.isNotEmpty) 'requestId': requestId,
    if (predictionDate != null)
      'aiPredictionDate': predictionDate!.toIso8601String(),
    if (confidence != null) 'confidence': confidence,
  };
}

class AnimalHealthPrediction {
  const AnimalHealthPrediction({
    required this.predictedHealth,
    required this.modelVersion,
    this.requestId = '',
    this.confidence,
    this.predictionDate,
  });

  final String predictedHealth;
  final String modelVersion;
  final String requestId;
  final double? confidence;
  final DateTime? predictionDate;

  factory AnimalHealthPrediction.fromJson(Map<String, dynamic> json) {
    final confidenceValue =
        _parseNum(json['aiHealthConfidence'] ?? json['confidence'])?.toDouble();
    return AnimalHealthPrediction(
      predictedHealth:
          json['aiPredictedHealth']?.toString() ??
          json['predictedHealth']?.toString() ??
          '',
      modelVersion:
          json['aiHealthModelVersion']?.toString() ??
          json['modelVersion']?.toString() ??
          '',
      requestId: json['requestId']?.toString() ?? '',
      confidence: confidenceValue,
      predictionDate: _parseDate(
        json['aiHealthPredictionDate'] ?? json['predictionDate'],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    if (predictedHealth.isNotEmpty) 'aiPredictedHealth': predictedHealth,
    if (modelVersion.isNotEmpty) 'aiHealthModelVersion': modelVersion,
    if (requestId.isNotEmpty) 'requestId': requestId,
    if (confidence != null) 'aiHealthConfidence': confidence,
    if (predictionDate != null)
      'aiHealthPredictionDate': predictionDate!.toIso8601String(),
  };
}

class AnimalModel {
  final String id;
  final String ownerId;

  // =========================================================
  // BASIC ANIMAL DETAILS
  // =========================================================

  final String animalType;
  final String breed;
  final String gender;
  final String age;
  final String color;

  // =========================================================
  // PHYSICAL / HEALTH DETAILS
  // =========================================================

  final String weight;
  final String health;
  final String vaccinationStatus;
  final String vaccinationDetails;
  final String milk;
  final String lactation;
  final String breedingInfo;
  final List<AnimalCalf> calves;

  // =========================================================
  // SALE DETAILS
  // =========================================================

  final String saleType;

  // Auction
  final String startPrice;
  final String bidIncrement;
  final String auctionDuration;

  // Actual auction schedule
  final DateTime? auctionStartDateTime;
  final DateTime? auctionEndDateTime;

  // Fixed sale
  final String fixedPrice;
  final String discountPrice;

  String get salePrice {
    if (saleType != 'fixed') return startPrice;
    final discount = num.tryParse(discountPrice);
    return discount != null && discount > 0 ? discountPrice : fixedPrice;
  }

  // =========================================================
  // LOCATION
  // =========================================================

  final String city;
  final String area;

  // =========================================================
  // DESCRIPTION
  // =========================================================

  final String description;

  // =========================================================
  // MEDIA
  // =========================================================

  final String mainImage;
  final List<String> extraImages;
  final String videoUrl;
  final String status;
  final String moderationNote;
  final int bidCount;
  final String latestOrderStatus;
  final String latestPaymentStatus;

  // =========================================================
  // CREATED AT
  // =========================================================

  final DateTime? createdAt;

  final num? aiPredictedPrice;
  final String aiModelVersion;
  final DateTime? aiPredictionDate;
  final String aiPredictedHealth;
  final double? aiHealthConfidence;
  final String aiHealthModelVersion;
  final DateTime? aiHealthPredictionDate;

  const AnimalModel({
    required this.id,
    required this.ownerId,

    required this.animalType,
    required this.breed,
    required this.gender,
    required this.age,
    required this.color,

    required this.weight,
    required this.health,
    required this.vaccinationStatus,
    required this.vaccinationDetails,
    required this.milk,
    required this.lactation,
    required this.breedingInfo,
    this.calves = const [],

    required this.saleType,

    required this.startPrice,
    required this.bidIncrement,
    required this.auctionDuration,

    required this.auctionStartDateTime,
    required this.auctionEndDateTime,

    required this.fixedPrice,
    this.discountPrice = '',

    required this.city,
    required this.area,

    required this.description,

    required this.mainImage,
    required this.extraImages,
    required this.videoUrl,
    this.status = 'pending',
    this.moderationNote = '',
    this.bidCount = 0,
    this.latestOrderStatus = '',
    this.latestPaymentStatus = '',

    this.createdAt,
    this.aiPredictedPrice,
    this.aiModelVersion = '',
    this.aiPredictionDate,
    this.aiPredictedHealth = '',
    this.aiHealthConfidence,
    this.aiHealthModelVersion = '',
    this.aiHealthPredictionDate,
  });

  // =========================================================
  // EMPTY MODEL
  // =========================================================

  static AnimalModel empty() {
    return const AnimalModel(
      id: '',
      ownerId: '',

      animalType: '',
      breed: '',
      gender: '',
      age: '',
      color: '',

      weight: '',
      health: '',
      vaccinationStatus: '',
      vaccinationDetails: '',
      milk: '',
      lactation: '',
      breedingInfo: '',

      saleType: 'auction',

      startPrice: '',
      bidIncrement: '',
      auctionDuration: '',

      auctionStartDateTime: null,
      auctionEndDateTime: null,

      fixedPrice: '',

      city: '',
      area: '',

      description: '',

      mainImage: '',
      extraImages: [],
      videoUrl: '',

      createdAt: null,
      aiPredictedPrice: null,
      aiModelVersion: '',
      aiPredictionDate: null,
      aiPredictedHealth: '',
      aiHealthConfidence: null,
      aiHealthModelVersion: '',
      aiHealthPredictionDate: null,
    );
  }

  // =========================================================
  // TO JSON
  // =========================================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,

      // Basic
      'animalType': animalType,
      'breed': breed,
      'gender': gender,
      'age': age,
      'color': color,

      // Physical / Health
      'weight': weight,
      'health': health,
      'vaccinationStatus': vaccinationStatus,
      'vaccinationDetails': vaccinationDetails,
      'milk': milk,
      'lactation': lactation,
      'breedingInfo': breedingInfo,
      if (calves.isNotEmpty)
        'calves': calves.map((calf) => calf.toJson()).toList(),

      // Sale
      'saleType': saleType,

      // Auction
      'startPrice': startPrice,
      'bidIncrement': bidIncrement,
      'auctionDuration': auctionDuration,

      'auctionStartDateTime': auctionStartDateTime?.toIso8601String(),

      'auctionEndDateTime': auctionEndDateTime?.toIso8601String(),

      // Fixed
      'fixedPrice': fixedPrice,
      'discountPrice': discountPrice,

      // Location
      'city': city,
      'area': area,

      // Description
      'description': description,

      // Media
      'mainImage': mainImage,
      'extraImages': extraImages,
      'videoUrl': videoUrl,
      'status': status,
      'moderationNote': moderationNote,

      // Created
      'createdAt': createdAt?.toIso8601String(),
      if (aiPredictedPrice != null) 'aiPredictedPrice': aiPredictedPrice,
      if (aiModelVersion.isNotEmpty) 'aiModelVersion': aiModelVersion,
      if (aiPredictionDate != null)
        'aiPredictionDate': aiPredictionDate!.toIso8601String(),
      if (aiPredictedHealth.isNotEmpty) 'aiPredictedHealth': aiPredictedHealth,
      if (aiHealthConfidence != null) 'aiHealthConfidence': aiHealthConfidence,
      if (aiHealthModelVersion.isNotEmpty)
        'aiHealthModelVersion': aiHealthModelVersion,
      if (aiHealthPredictionDate != null)
        'aiHealthPredictionDate': aiHealthPredictionDate!.toIso8601String(),
    };
  }

  // =========================================================
  // FROM JSON
  // =========================================================

  factory AnimalModel.fromJson(Map<String, dynamic> json) {
    // ---------------------------------------------------------
    // Created At
    // ---------------------------------------------------------

    DateTime? parsedCreatedAt;

    final createdAtValue = json['createdAt'];

    if (createdAtValue != null) {
      if (createdAtValue is String) {
        parsedCreatedAt = DateTime.tryParse(createdAtValue);
      } else if (createdAtValue is DateTime) {
        parsedCreatedAt = createdAtValue;
      }
    }

    // ---------------------------------------------------------
    // Auction Start DateTime
    // ---------------------------------------------------------

    DateTime? parsedAuctionStartDateTime;

    final auctionStartValue = json['auctionStartDateTime'];

    if (auctionStartValue != null) {
      if (auctionStartValue is String) {
        parsedAuctionStartDateTime = DateTime.tryParse(auctionStartValue);
      } else if (auctionStartValue is DateTime) {
        parsedAuctionStartDateTime = auctionStartValue;
      }
    }

    // ---------------------------------------------------------
    // Auction End DateTime
    // ---------------------------------------------------------

    DateTime? parsedAuctionEndDateTime;

    final auctionEndValue = json['auctionEndDateTime'] ?? json['auctionEndAt'];

    if (auctionEndValue != null) {
      if (auctionEndValue is String) {
        parsedAuctionEndDateTime = DateTime.tryParse(auctionEndValue);
      } else if (auctionEndValue is DateTime) {
        parsedAuctionEndDateTime = auctionEndValue;
      }
    }

    // ---------------------------------------------------------
    // Extra Images
    // ---------------------------------------------------------

    final extraImagesData = json['extraImages'];

    List<String> parsedExtraImages = [];

    if (extraImagesData is List) {
      parsedExtraImages =
          extraImagesData.map((image) => image.toString()).toList();
    }

    final calvesData = json['calves'];
    List<AnimalCalf> parsedCalves = [];
    if (calvesData is String && calvesData.isNotEmpty) {
      try {
        final decodedCalves = jsonDecode(calvesData);
        if (decodedCalves is List) {
          parsedCalves =
              decodedCalves
                  .whereType<Map>()
                  .map(
                    (calf) =>
                        AnimalCalf.fromJson(Map<String, dynamic>.from(calf)),
                  )
                  .toList();
        }
      } on FormatException {
        parsedCalves = [];
      }
    } else if (calvesData is List) {
      parsedCalves =
          calvesData
              .whereType<Map>()
              .map(
                (calf) => AnimalCalf.fromJson(Map<String, dynamic>.from(calf)),
              )
              .toList();
    }

    // ---------------------------------------------------------
    // Return Model
    // ---------------------------------------------------------

    final aiPredictedPrice = _parseNum(
      json['aiPredictedPrice'] ?? json['predictedPrice'] ?? json['price'],
    );
    final aiHealthConfidence =
        _parseNum(json['aiHealthConfidence'] ?? json['confidence'])?.toDouble();

    return AnimalModel(
      id: json['id']?.toString() ?? '',
      ownerId: json['ownerId']?.toString() ?? '',

      // Basic
      animalType: json['animalType']?.toString() ?? '',
      breed: json['breed']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      age: json['age']?.toString() ?? '',
      color: json['color']?.toString() ?? '',

      // Physical / Health
      weight: json['weight']?.toString() ?? '',
      health: json['health']?.toString() ?? '',
      vaccinationStatus: json['vaccinationStatus']?.toString() ?? '',
      vaccinationDetails: json['vaccinationDetails']?.toString() ?? '',
      milk: json['milk']?.toString() ?? '',
      lactation: json['lactation']?.toString() ?? '',
      breedingInfo: json['breedingInfo']?.toString() ?? '',
      calves: parsedCalves,

      // Sale
      saleType: json['saleType']?.toString() ?? 'auction',

      // Auction
      startPrice: json['startPrice']?.toString() ?? '',
      bidIncrement: json['bidIncrement']?.toString() ?? '',
      auctionDuration: json['auctionDuration']?.toString() ?? '',

      auctionStartDateTime: parsedAuctionStartDateTime,
      auctionEndDateTime: parsedAuctionEndDateTime,

      // Fixed
      fixedPrice: json['fixedPrice']?.toString() ?? '',
      discountPrice: json['discountPrice']?.toString() ?? '',

      // Location
      city: json['city']?.toString() ?? '',
      area: json['area']?.toString() ?? '',

      // Description
      description: json['description']?.toString() ?? '',

      // Media
      mainImage: json['mainImage']?.toString() ?? '',
      extraImages: parsedExtraImages,
      videoUrl: json['videoUrl']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      moderationNote: json['moderationNote']?.toString() ?? '',
      bidCount:
          int.tryParse(
            (json['bidCount'] ?? json['bid_count'] ?? 0).toString(),
          ) ??
          0,
      latestOrderStatus:
          json['latestOrderStatus']?.toString() ??
          json['latest_order_status']?.toString() ??
          '',
      latestPaymentStatus:
          json['latestPaymentStatus']?.toString() ??
          json['latest_payment_status']?.toString() ??
          '',

      // Created
      createdAt: parsedCreatedAt,
      aiPredictedPrice: aiPredictedPrice,
      aiModelVersion: json['aiModelVersion']?.toString() ?? '',
      aiPredictionDate: _parseDate(
        json['aiPredictionDate'] ?? json['predictionDate'],
      ),
      aiPredictedHealth:
          json['aiPredictedHealth']?.toString() ??
          json['predictedHealth']?.toString() ??
          '',
      aiHealthConfidence: aiHealthConfidence,
      aiHealthModelVersion: json['aiHealthModelVersion']?.toString() ?? '',
      aiHealthPredictionDate: _parseDate(
        json['aiHealthPredictionDate'] ?? json['predictionDate'],
      ),
    );
  }

  // =========================================================
  // COPY WITH
  // =========================================================

  AnimalModel copyWith({
    String? id,
    String? ownerId,

    String? animalType,
    String? breed,
    String? gender,
    String? age,
    String? color,

    String? weight,
    String? health,
    String? vaccinationStatus,
    String? vaccinationDetails,
    String? milk,
    String? lactation,
    String? breedingInfo,
    List<AnimalCalf>? calves,

    String? saleType,

    String? startPrice,
    String? bidIncrement,
    String? auctionDuration,

    DateTime? auctionStartDateTime,
    DateTime? auctionEndDateTime,

    String? fixedPrice,
    String? discountPrice,

    String? city,
    String? area,

    String? description,

    String? mainImage,
    List<String>? extraImages,
    String? videoUrl,
    String? status,
    String? moderationNote,
    int? bidCount,
    String? latestOrderStatus,
    String? latestPaymentStatus,

    DateTime? createdAt,
    num? aiPredictedPrice,
    String? aiModelVersion,
    DateTime? aiPredictionDate,
    String? aiPredictedHealth,
    double? aiHealthConfidence,
    String? aiHealthModelVersion,
    DateTime? aiHealthPredictionDate,
  }) {
    return AnimalModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,

      animalType: animalType ?? this.animalType,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      color: color ?? this.color,

      weight: weight ?? this.weight,
      health: health ?? this.health,
      vaccinationStatus: vaccinationStatus ?? this.vaccinationStatus,
      vaccinationDetails: vaccinationDetails ?? this.vaccinationDetails,
      milk: milk ?? this.milk,
      lactation: lactation ?? this.lactation,
      breedingInfo: breedingInfo ?? this.breedingInfo,
      calves: calves ?? this.calves,

      saleType: saleType ?? this.saleType,

      startPrice: startPrice ?? this.startPrice,
      bidIncrement: bidIncrement ?? this.bidIncrement,
      auctionDuration: auctionDuration ?? this.auctionDuration,

      auctionStartDateTime: auctionStartDateTime ?? this.auctionStartDateTime,

      auctionEndDateTime: auctionEndDateTime ?? this.auctionEndDateTime,

      fixedPrice: fixedPrice ?? this.fixedPrice,
      discountPrice: discountPrice ?? this.discountPrice,

      city: city ?? this.city,
      area: area ?? this.area,

      description: description ?? this.description,

      mainImage: mainImage ?? this.mainImage,
      extraImages: extraImages ?? this.extraImages,
      videoUrl: videoUrl ?? this.videoUrl,
      status: status ?? this.status,
      moderationNote: moderationNote ?? this.moderationNote,
      bidCount: bidCount ?? this.bidCount,
      latestOrderStatus: latestOrderStatus ?? this.latestOrderStatus,
      latestPaymentStatus: latestPaymentStatus ?? this.latestPaymentStatus,

      createdAt: createdAt ?? this.createdAt,
      aiPredictedPrice: aiPredictedPrice ?? this.aiPredictedPrice,
      aiModelVersion: aiModelVersion ?? this.aiModelVersion,
      aiPredictionDate: aiPredictionDate ?? this.aiPredictionDate,
      aiPredictedHealth: aiPredictedHealth ?? this.aiPredictedHealth,
      aiHealthConfidence: aiHealthConfidence ?? this.aiHealthConfidence,
      aiHealthModelVersion: aiHealthModelVersion ?? this.aiHealthModelVersion,
      aiHealthPredictionDate:
          aiHealthPredictionDate ?? this.aiHealthPredictionDate,
    );
  }
}
