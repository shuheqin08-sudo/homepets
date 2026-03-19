class Pet {
  final int id;
  final String name;
  final String petType;
  final int level;
  final int experience;
  final String? imageUrl;
  final int ownerId;
  final int familyId;
  final int levelThreshold;
  final String? nextLevelImage;

  Pet({
    required this.id,
    required this.name,
    required this.petType,
    required this.level,
    required this.experience,
    this.imageUrl,
    required this.ownerId,
    required this.familyId,
    required this.levelThreshold,
    this.nextLevelImage,
  });

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as int,
      name: json['name'] as String,
      petType: json['pet_type'] as String,
      level: json['level'] as int,
      experience: json['experience'] as int,
      imageUrl: json['image_url'] as String?,
      ownerId: json['owner_id'] as int,
      familyId: json['family_id'] as int,
      levelThreshold: json['level_threshold'] as int,
      nextLevelImage: json['next_level_image'] as String?,
    );
  }

  double get progress {
    if (levelThreshold == 0) return 1.0;
    return experience / levelThreshold;
  }
}
