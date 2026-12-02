import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import 'animal_model.dart';

class OfflineAnimalDraft {
  const OfflineAnimalDraft({
    required this.operationId,
    required this.animal,
    required this.mainImage,
    required this.extraImages,
    required this.video,
    required this.createdAt,
    this.status = OfflineAnimalDraftStatus.pending,
    this.error = '',
  });

  final String operationId;
  final AnimalModel animal;
  final Map<String, dynamic> mainImage;
  final List<Map<String, dynamic>> extraImages;
  final Map<String, dynamic>? video;
  final DateTime createdAt;
  final OfflineAnimalDraftStatus status;
  final String error;

  factory OfflineAnimalDraft.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status']?.toString();
    return OfflineAnimalDraft(
      operationId: json['operationId']?.toString() ?? '',
      animal: AnimalModel.fromJson(
        Map<String, dynamic>.from(json['animal'] as Map),
      ),
      mainImage: Map<String, dynamic>.from(json['mainImage'] as Map),
      extraImages:
          (json['extraImages'] as List<dynamic>? ?? [])
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList(),
      video:
          json['video'] is Map
              ? Map<String, dynamic>.from(json['video'] as Map)
              : null,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      status: OfflineAnimalDraftStatus.values.firstWhere(
        (status) => status.name == rawStatus,
        orElse: () => OfflineAnimalDraftStatus.pending,
      ),
      error: json['error']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'operationId': operationId,
    'animal': animal.toJson(),
    'mainImage': mainImage,
    'extraImages': extraImages,
    'video': video,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'error': error,
  };

  XFile toXFile(Map<String, dynamic> file) => XFile.fromData(
    base64Decode(file['bytes']?.toString() ?? ''),
    name: file['name']?.toString() ?? 'animal-file',
    mimeType: file['mimeType']?.toString(),
  );

  XFile get mainImageFile => toXFile(mainImage);

  List<XFile> get extraImageFiles =>
      extraImages.map(toXFile).toList(growable: false);

  XFile? get videoFile => video == null ? null : toXFile(video!);

  OfflineAnimalDraft copyWith({
    AnimalModel? animal,
    Map<String, dynamic>? mainImage,
    List<Map<String, dynamic>>? extraImages,
    Map<String, dynamic>? video,
    OfflineAnimalDraftStatus? status,
    String? error,
  }) => OfflineAnimalDraft(
    operationId: operationId,
    animal: animal ?? this.animal,
    mainImage: mainImage ?? this.mainImage,
    extraImages: extraImages ?? this.extraImages,
    video: video ?? this.video,
    createdAt: createdAt,
    status: status ?? this.status,
    error: error ?? this.error,
  );
}

enum OfflineAnimalDraftStatus { pending, failed }
