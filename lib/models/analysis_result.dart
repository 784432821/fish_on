import '../services/wind_analysis_service.dart';
import 'tide.dart';

/// AI分析结果模型
class AnalysisResult {
  final String imagePath;
  final String processedImagePath;
  final List<FishingPoint> fishingPoints;
  final double overallScore;
  final List<String> recommendations;
  final Map<String, double> featureAreas;
  final DateTime analyzedAt;
  final WindAnalysisResult? windAnalysis; // 风向分析结果
  final TideData? tideData; // 潮汐数据

  AnalysisResult({
    required this.imagePath,
    required this.processedImagePath,
    required this.fishingPoints,
    required this.overallScore,
    required this.recommendations,
    required this.featureAreas,
    required this.analyzedAt,
    this.windAnalysis,
    this.tideData,
  });
}

/// 推荐钓点位置
class FishingPoint {
  final double x; // 相对坐标 0-1
  final double y; // 相对坐标 0-1
  final double score;
  final String reason;
  final PointType type;

  FishingPoint({
    required this.x,
    required this.y,
    required this.score,
    required this.reason,
    required this.type,
  });
}

/// 钓点类型
enum PointType {
  grassEdge,      // 水草边缘
  deepShallow,    // 深浅交界
  obstacle,       // 障碍物附近
  shaded,         // 阴凉区
  slowWater,      // 缓流区
}

extension PointTypeExtension on PointType {
  String get displayName {
    switch (this) {
      case PointType.grassEdge:
        return '水草边缘';
      case PointType.deepShallow:
        return '深浅交界';
      case PointType.obstacle:
        return '障碍物附近';
      case PointType.shaded:
        return '阴凉区域';
      case PointType.slowWater:
        return '缓流区';
    }
  }

  String get description {
    switch (this) {
      case PointType.grassEdge:
        return '水草边缘是鱼类觅食的理想区域，适合钓鲫鱼、鲤鱼';
      case PointType.deepShallow:
        return '深浅水交界处是鱼道，鱼类经常在此游动觅食';
      case PointType.obstacle:
        return '障碍物附近是鱼类躲藏的场所，常有大鱼';
      case PointType.shaded:
        return '阴凉区域在夏季尤其受鱼类欢迎';
      case PointType.slowWater:
        return '水流缓慢处适合鱼类栖息，是绝佳钓点';
    }
  }
}
