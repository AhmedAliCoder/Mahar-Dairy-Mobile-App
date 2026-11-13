import 'dart:convert';

double? _parseProbability(dynamic value) {
  final probability = double.tryParse(value?.toString() ?? '');
  return probability != null &&
          probability.isFinite &&
          probability >= 0 &&
          probability <= 1
      ? probability
      : null;
}

class AnimalPricePrediction {
  const AnimalPricePrediction({
    required this.predictedPrice,
    required this.modelVersion,
    required this.predictedAt,
    this.requestId,
  });

  final double predictedPrice;
  final String modelVersion;
  final DateTime? predictedAt;
  final String? requestId;

  factory AnimalPricePrediction.fromJson(Map<String, dynamic> json) {
    final price = double.tryParse(json['aiPredictedPrice']?.toString() ?? '');
    if (price == null || !price.isFinite || price <= 0) {
      throw const FormatException('AI model returned an invalid price.');
    }
    return AnimalPricePrediction(
      predictedPrice: price,
      modelVersion: json['aiModelVersion']?.toString() ?? '',
      predictedAt: DateTime.tryParse(
        json['aiPredictionDate']?.toString() ?? '',
      ),
      requestId: json['requestId']?.toString(),
    );
  }
}

class AnimalHealthPrediction {
  const AnimalHealthPrediction({
    required this.predictedHealth,
    required this.modelVersion,
    required this.predictedAt,
    this.confidence,
    this.requestId,
  });

  final String predictedHealth;
  final String modelVersion;
  final DateTime? predictedAt;
  final double? confidence;
  final String? requestId;

  factory AnimalHealthPrediction.fromJson(Map<String, dynamic> json) {
    final predictedHealth = json['aiPredictedHealth']?.toString().trim() ?? '';
    final confidence = _parseProbability(json['aiHealthConfidence']);
    if (predictedHealth.isEmpty ||
        (json['aiHealthConfidence'] != null && confidence == null)) {
      throw const FormatException(
        'AI model returned an invalid health prediction.',
      );
    }
    return AnimalHealthPrediction(
      predictedHealth: predictedHealth,
      confidence: confidence,
      modelVersion: json['aiHealthModelVersion']?.toString() ?? '',
      predictedAt: DateTime.tryParse(
        json['aiHealthPredictionDate']?.toString() ?? '',
      ),
      requestId: json['requestId']?.toString(),
    );
  }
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
  final double? currentHighestBid;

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

  // =========================================================
  // CREATED AT
  // =========================================================

  final DateTime? createdAt;
  final double? aiPredictedPrice;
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
    this.vaccinationStatus = '',
    this.vaccinationDetails = '',
    required this.milk,
    this.lactation = '',
    this.breedingInfo = '',
    this.calves = const [],

    required this.saleType,

    required this.startPrice,
    required this.bidIncrement,
    required this.auctionDuration,
    this.currentHighestBid,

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
      currentHighestBid: _parsePositivePrice(json['currentHighestBid']),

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

      // Created
      createdAt: parsedCreatedAt,
      aiPredictedPrice: _parsePositivePrice(json['aiPredictedPrice']),
      aiModelVersion: json['aiModelVersion']?.toString() ?? '',
      aiPredictionDate: DateTime.tryParse(
        json['aiPredictionDate']?.toString() ?? '',
      ),
      aiPredictedHealth: json['aiPredictedHealth']?.toString() ?? '',
      aiHealthConfidence: _parseProbability(json['aiHealthConfidence']),
      aiHealthModelVersion: json['aiHealthModelVersion']?.toString() ?? '',
      aiHealthPredictionDate: DateTime.tryParse(
        json['aiHealthPredictionDate']?.toString() ?? '',
      ),
    );
  }

  static double? _parsePositivePrice(dynamic value) {
    final price = double.tryParse(value?.toString() ?? '');
    return price != null && price.isFinite && price > 0 ? price : null;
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
    double? currentHighestBid,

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

    DateTime? createdAt,
    double? aiPredictedPrice,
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
      currentHighestBid: currentHighestBid ?? this.currentHighestBid,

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
