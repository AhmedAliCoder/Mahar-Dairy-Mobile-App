class AnimalModel {
  final String id;
  final String ownerId;

  final String animalType;
  final String breed;
  final String gender;
  final String age;
  final String color;

  final String weight;
  final String health;

  final String milk;
  final String lactation;

  final String saleType;

  final String startPrice;
  final String bidIncrement;
  final String auctionDuration;

  final String fixedPrice;
  final String discountPrice;

  final String city;
  final String area;

  final String description;

  final String mainImage;
  final List<String> extraImages;
  final String videoUrl;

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
    required this.milk,
    required this.lactation,
    required this.saleType,
    required this.startPrice,
    required this.bidIncrement,
    required this.auctionDuration,
    required this.fixedPrice,
    required this.discountPrice,
    required this.city,
    required this.area,
    required this.description,
    required this.mainImage,
    required this.extraImages,
    required this.videoUrl,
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
      milk: '',
      lactation: '',
      saleType: 'auction',
      startPrice: '',
      bidIncrement: '',
      auctionDuration: '',
      fixedPrice: '',
      discountPrice: '',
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

      'animalType': animalType,
      'breed': breed,
      'gender': gender,
      'age': age,
      'color': color,

      'weight': weight,
      'health': health,

      'milk': milk,
      'lactation': lactation,

      'saleType': saleType,

      'startPrice': startPrice,
      'bidIncrement': bidIncrement,
      'auctionDuration': auctionDuration,

      'fixedPrice': fixedPrice,
      'discountPrice': discountPrice,

      'city': city,
      'area': area,

      'description': description,

      'mainImage': mainImage,
      'extraImages': extraImages,
      'videoUrl': videoUrl,

      'createdAt': createdAt?.toIso8601String(),
    };
  }

  // =========================================================
  // FROM JSON
  // =========================================================

  factory AnimalModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedCreatedAt;

    final createdAtValue = json['createdAt'];

    if (createdAtValue != null) {
      if (createdAtValue is String) {
        parsedCreatedAt = DateTime.tryParse(createdAtValue);
      } else if (createdAtValue is DateTime) {
        parsedCreatedAt = createdAtValue;
      }
    }

    final extraImagesData = json['extraImages'];

    List<String> parsedExtraImages = [];

    if (extraImagesData is List) {
      parsedExtraImages =
          extraImagesData.map((image) => image.toString()).toList();
    }

    return AnimalModel(
      id: json['id']?.toString() ?? '',
      ownerId: json['ownerId']?.toString() ?? '',

      animalType: json['animalType']?.toString() ?? '',
      breed: json['breed']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      age: json['age']?.toString() ?? '',
      color: json['color']?.toString() ?? '',

      weight: json['weight']?.toString() ?? '',
      health: json['health']?.toString() ?? '',

      milk: json['milk']?.toString() ?? '',
      lactation: json['lactation']?.toString() ?? '',

      saleType: json['saleType']?.toString() ?? 'auction',

      startPrice: json['startPrice']?.toString() ?? '',
      bidIncrement: json['bidIncrement']?.toString() ?? '',
      auctionDuration: json['auctionDuration']?.toString() ?? '',

      fixedPrice: json['fixedPrice']?.toString() ?? '',
      discountPrice: json['discountPrice']?.toString() ?? '',

      city: json['city']?.toString() ?? '',
      area: json['area']?.toString() ?? '',

      description: json['description']?.toString() ?? '',

      mainImage: json['mainImage']?.toString() ?? '',
      extraImages: parsedExtraImages,
      videoUrl: json['videoUrl']?.toString() ?? '',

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
    String? milk,
    String? lactation,
    String? saleType,
    String? startPrice,
    String? bidIncrement,
    String? auctionDuration,
    String? fixedPrice,
    String? discountPrice,
    String? city,
    String? area,
    String? description,
    String? mainImage,
    List<String>? extraImages,
    String? videoUrl,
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

      milk: milk ?? this.milk,
      lactation: lactation ?? this.lactation,

      saleType: saleType ?? this.saleType,

      startPrice: startPrice ?? this.startPrice,
      bidIncrement: bidIncrement ?? this.bidIncrement,
      auctionDuration: auctionDuration ?? this.auctionDuration,

      fixedPrice: fixedPrice ?? this.fixedPrice,
      discountPrice: discountPrice ?? this.discountPrice,

      city: city ?? this.city,
      area: area ?? this.area,

      description: description ?? this.description,

      mainImage: mainImage ?? this.mainImage,
      extraImages: extraImages ?? this.extraImages,
      videoUrl: videoUrl ?? this.videoUrl,

      createdAt: createdAt ?? this.createdAt,
    );
  }
}
