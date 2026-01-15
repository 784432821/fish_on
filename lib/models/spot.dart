/// 钓点数据模型
class Spot {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String imagePath;
  final String? analysisImagePath;
  final String? notes;
  final double? score;
  final List<String>? recommendations;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Spot({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.imagePath,
    this.analysisImagePath,
    this.notes,
    this.score,
    this.recommendations,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'image_path': imagePath,
      'analysis_image_path': analysisImagePath,
      'notes': notes,
      'score': score,
      'recommendations': recommendations?.join('|'),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Spot.fromMap(Map<String, dynamic> map) {
    // 解析 recommendations，处理空字符串的情况
    List<String>? recommendations;
    final recStr = map['recommendations']?.toString();
    if (recStr != null && recStr.isNotEmpty) {
      recommendations = recStr.split('|').where((s) => s.isNotEmpty).toList();
      if (recommendations.isEmpty) recommendations = null;
    }

    return Spot(
      id: map['id'],
      name: map['name'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      imagePath: map['image_path'],
      analysisImagePath: map['analysis_image_path'],
      notes: map['notes'],
      score: map['score'],
      recommendations: recommendations,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'])
          : null,
    );
  }

  Spot copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    String? imagePath,
    String? analysisImagePath,
    String? notes,
    double? score,
    List<String>? recommendations,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Spot(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imagePath: imagePath ?? this.imagePath,
      analysisImagePath: analysisImagePath ?? this.analysisImagePath,
      notes: notes ?? this.notes,
      score: score ?? this.score,
      recommendations: recommendations ?? this.recommendations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
