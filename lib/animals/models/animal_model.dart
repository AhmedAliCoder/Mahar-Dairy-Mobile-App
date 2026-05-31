class AnimalModel {
  final String id;
  final String animalType;
  final String breed;
  final String gender;
  final String age;
  final String color;

  final String weight;
  final String healthStatus;

  final String milkPerDay;
  final String lactationPeriod;

  final String saleType;

  final String price;
  final String? discountPrice;

  final String city;
  final String area;

  final String description;

  final String mainImage;
  final List<String> extraImages;
  final String videoUrl;

  final DateTime createdAt;

  AnimalModel({
    required this.id,
    required this.animalType,
    required this.breed,
    required this.gender,
    required this.age,
    required this.color,
    required this.weight,
    required this.healthStatus,
    required this.milkPerDay,
    required this.lactationPeriod,
    required this.saleType,
    required this.price,
    this.discountPrice,
    required this.city,
    required this.area,
    required this.description,
    required this.mainImage,
    required this.extraImages,
    required this.videoUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'animalType': animalType,
      'breed': breed,
      'gender': gender,
      'age': age,
      'color': color,
      'weight': weight,
      'healthStatus': healthStatus,
      'milkPerDay': milkPerDay,
      'lactationPeriod': lactationPeriod,
      'saleType': saleType,
      'price': price,
      'discountPrice': discountPrice,
      'city': city,
      'area': area,
      'description': description,
      'mainImage': mainImage,
      'extraImages': extraImages,
      'videoUrl': videoUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AnimalModel.fromMap(Map<String, dynamic> map) {
    return AnimalModel(
      id: map['id'],
      animalType: map['animalType'],
      breed: map['breed'],
      gender: map['gender'],
      age: map['age'],
      color: map['color'],
      weight: map['weight'],
      healthStatus: map['healthStatus'],
      milkPerDay: map['milkPerDay'],
      lactationPeriod: map['lactationPeriod'],
      saleType: map['saleType'],
      price: map['price'],
      discountPrice: map['discountPrice'],
      city: map['city'],
      area: map['area'],
      description: map['description'],
      mainImage: map['mainImage'],
      extraImages: List<String>.from(map['extraImages']),
      videoUrl: map['videoUrl'],
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
