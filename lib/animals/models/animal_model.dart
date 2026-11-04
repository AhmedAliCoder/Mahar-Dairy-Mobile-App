import 'dart:convert';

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

  // Actual auction schedule
  final DateTime? auctionStartDateTime;
  final DateTime? auctionEndDateTime;

  // Fixed sale
  final String fixedPrice;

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
  // AI PREDICTION
  // =========================================================

  final String aiPrice;
  final String aiHealth;
  final String aiPredictionStatus;

  // =========================================================
  // CREATED AT
  // =========================================================

  final DateTime? createdAt;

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

    required this.auctionStartDateTime,
    required this.auctionEndDateTime,

    required this.fixedPrice,

    required this.city,
    required this.area,

    required this.description,

    required this.mainImage,
    required this.extraImages,
    required this.videoUrl,
    this.status = 'pending',
    this.moderationNote = '',
    this.aiPrice = '',
    this.aiHealth = '',
    this.aiPredictionStatus = '',

    this.createdAt,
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
      aiPrice: '',
      aiHealth: '',
      aiPredictionStatus: '',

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
      'aiPrice': aiPrice,
      'aiHealth': aiHealth,
      'aiPredictionStatus': aiPredictionStatus,

      // Created
      'createdAt': createdAt?.toIso8601String(),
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

      auctionStartDateTime: parsedAuctionStartDateTime,
      auctionEndDateTime: parsedAuctionEndDateTime,

      // Fixed
      fixedPrice: json['fixedPrice']?.toString() ?? '',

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
      aiPrice: json['aiPrice']?.toString() ?? json['estimatedPricePKR']?.toString() ?? '',
      aiHealth: json['aiHealth']?.toString() ?? json['predictedHealth']?.toString() ?? '',
      aiPredictionStatus: json['aiPredictionStatus']?.toString() ?? json['predictionStatus']?.toString() ?? '',

      // Created
      createdAt: parsedCreatedAt,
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

    String? city,
    String? area,

    String? description,

    String? mainImage,
    List<String>? extraImages,
    String? videoUrl,
    String? status,
    String? moderationNote,
    String? aiPrice,
    String? aiHealth,
    String? aiPredictionStatus,

    DateTime? createdAt,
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

      city: city ?? this.city,
      area: area ?? this.area,

      description: description ?? this.description,

      mainImage: mainImage ?? this.mainImage,
      extraImages: extraImages ?? this.extraImages,
      videoUrl: videoUrl ?? this.videoUrl,
      status: status ?? this.status,
      moderationNote: moderationNote ?? this.moderationNote,
      aiPrice: aiPrice ?? this.aiPrice,
      aiHealth: aiHealth ?? this.aiHealth,
      aiPredictionStatus: aiPredictionStatus ?? this.aiPredictionStatus,

      createdAt: createdAt ?? this.createdAt,
    );
  }
}
