import '../models/weather.dart';
import '../models/tide.dart';

/// 垂钓区域类型
enum FishingZoneType {
  upwind('迎风区', '风吹向岸边的区域'),
  crosswind('侧风区', '风平行于岸边的区域'),
  downwind('背风区', '风从岸边吹走的区域');

  final String name;
  final String description;
  const FishingZoneType(this.name, this.description);
}

/// 风向垂钓分析结果
class WindAnalysisResult {
  final FishingZoneType recommendedZone; // 推荐垂钓区域
  final int confidence;                   // 推荐置信度 (0-100)
  final String reason;                    // 推荐理由
  final List<String> tips;                // 垂钓技巧建议
  final Map<FishingZoneType, int> zoneScores; // 各区域评分
  final TideFishingAnalysis? tideAnalysis; // 潮汐分析结果

  WindAnalysisResult({
    required this.recommendedZone,
    required this.confidence,
    required this.reason,
    required this.tips,
    required this.zoneScores,
    this.tideAnalysis,
  });

  /// 获取推荐区域的评分
  int get recommendedScore => zoneScores[recommendedZone] ?? 0;
}

/// 风向垂钓分析服务
/// 根据气候信息结合季节分析最佳垂钓区域
class WindAnalysisService {
  /// 分析最佳垂钓区域
  /// [weather] 当前天气信息
  /// [latitude] 纬度（用于判断南北半球季节）
  /// [tideData] 潮汐数据（可选）
  WindAnalysisResult analyze(Weather weather, {double? latitude, TideData? tideData}) {
    final season = weather.season;
    final windDir = weather.windDirectionEnum;
    final windSpeed = weather.windSpeed;
    final temperature = weather.temperature;
    final pressure = weather.pressure;

    // 计算各区域基础分数
    Map<FishingZoneType, int> scores = {
      FishingZoneType.upwind: 50,
      FishingZoneType.crosswind: 50,
      FishingZoneType.downwind: 50,
    };

    List<String> tips = [];
    List<String> reasons = [];

    // ===== 季节因素分析 =====
    switch (season) {
      case Season.spring:
        // 春季：万物复苏，鱼从深水游向浅水觅食
        // 迎风区水温回升快，含氧量高，食物多
        scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! + 25;
        scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 15;
        reasons.add('春季鱼类活跃觅食，迎风区水温回升快、含氧量高');
        tips.add('春季选择水深1.5-2.5米的浅水区');
        tips.add('可使用红虫、蚯蚓等活饵');
        break;

      case Season.summer:
        // 夏季：高温时鱼躲避在阴凉处
        if (temperature > 30) {
          // 高温时选背风区和侧风区
          scores[FishingZoneType.downwind] = scores[FishingZoneType.downwind]! + 20;
          scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 15;
          scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! - 10;
          reasons.add('夏季高温，鱼类躲避在背风阴凉处');
          tips.add('选择有遮阴的水域或深水区');
          tips.add('建议清晨或傍晚出钓');
        } else {
          // 温度适中时迎风区含氧量高
          scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! + 15;
          scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 10;
          reasons.add('夏季温度适中，迎风区含氧量充足');
          tips.add('可尝试钓浮或钓半水');
        }
        break;

      case Season.autumn:
        // 秋季：鱼类大量进食准备过冬
        // 迎风区食物丰富，氧气充足
        scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! + 30;
        scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 20;
        reasons.add('秋季鱼类积极觅食准备过冬，迎风区食物丰富');
        tips.add('秋季是垂钓黄金季节，全天可钓');
        tips.add('使用玉米、麦粒等素饵效果好');
        break;

      case Season.winter:
        // 冬季：鱼活动减少，喜欢水温稳定的区域
        // 背风区水温相对稳定
        scores[FishingZoneType.downwind] = scores[FishingZoneType.downwind]! + 25;
        scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 10;
        scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! - 15;
        reasons.add('冬季水温低，背风区水温相对稳定');
        tips.add('选择向阳的深水区');
        tips.add('使用红虫、小饵团，放慢节奏');
        break;
    }

    // ===== 风力因素分析 =====
    if (windSpeed < 2) {
      // 微风或无风
      tips.add('风力较小，各区域差异不大');
    } else if (windSpeed < 5) {
      // 2-3级风，最适合垂钓
      scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! + 10;
      reasons.add('微风条件下迎风区水面有轻微波动，利于隐蔽');
    } else if (windSpeed < 8) {
      // 4-5级风
      scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 10;
      scores[FishingZoneType.downwind] = scores[FishingZoneType.downwind]! + 5;
      tips.add('风力较大，可选择侧风区便于抛竿');
    } else {
      // 6级以上大风
      scores[FishingZoneType.downwind] = scores[FishingZoneType.downwind]! + 15;
      scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! - 20;
      reasons.add('大风天气背风区更安全且便于操作');
      tips.add('大风天注意安全，使用重坠');
    }

    // ===== 气压因素分析 =====
    if (pressure >= 1015 && pressure <= 1025) {
      // 最佳气压范围
      tips.add('气压适宜，鱼类活跃度高');
    } else if (pressure < 1000) {
      // 低气压
      scores.updateAll((key, value) => value - 10);
      tips.add('气压偏低，鱼可能上浮，尝试钓浮');
    } else if (pressure > 1030) {
      // 高气压
      tips.add('气压偏高，鱼可能下沉至深水');
    }

    // ===== 温度因素分析 =====
    if (temperature < 5) {
      scores.updateAll((key, value) => value - 15);
      tips.add('温度过低，鱼活性差，需要耐心');
    } else if (temperature > 35) {
      scores.updateAll((key, value) => value - 10);
      tips.add('温度过高，选择阴凉时段和水域');
    }

    // ===== 潮汐因素分析 =====
    TideFishingAnalysis? tideAnalysis;
    if (tideData != null) {
      tideAnalysis = _analyzeTideImpact(tideData, scores, tips, reasons);
    }

    // ===== 确定推荐区域 =====
    FishingZoneType recommendedZone = FishingZoneType.upwind;
    int maxScore = 0;
    scores.forEach((zone, score) {
      if (score > maxScore) {
        maxScore = score;
        recommendedZone = zone;
      }
    });

    // 计算置信度
    int confidence = _calculateConfidence(scores, recommendedZone);

    // 组合推荐理由
    String finalReason = reasons.isNotEmpty
        ? reasons.join('；')
        : '综合当前气象条件分析';

    return WindAnalysisResult(
      recommendedZone: recommendedZone,
      confidence: confidence,
      reason: finalReason,
      tips: tips,
      zoneScores: scores,
      tideAnalysis: tideAnalysis,
    );
  }

  /// 计算推荐置信度
  int _calculateConfidence(Map<FishingZoneType, int> scores, FishingZoneType recommended) {
    final sortedScores = scores.values.toList()..sort((a, b) => b.compareTo(a));
    if (sortedScores.length < 2) return 50;

    // 置信度基于第一名和第二名的分差
    final diff = sortedScores[0] - sortedScores[1];
    if (diff > 30) return 95;
    if (diff > 20) return 85;
    if (diff > 10) return 70;
    if (diff > 5) return 60;
    return 50;
  }

  /// 分析潮汐对钓鱼的影响
  TideFishingAnalysis _analyzeTideImpact(
    TideData tideData,
    Map<FishingZoneType, int> scores,
    List<String> tips,
    List<String> reasons,
  ) {
    final status = tideData.getCurrentStatus();
    int tideScore;
    String tideReason;
    List<String> tideTips = [];

    switch (status) {
      case TideStatus.rising:
        // 涨潮：鱼随潮水进入近岸，迎风区效果更好
        tideScore = 90;
        tideReason = '涨潮期间鱼类活跃';
        scores[FishingZoneType.upwind] = scores[FishingZoneType.upwind]! + 15;
        scores[FishingZoneType.crosswind] = scores[FishingZoneType.crosswind]! + 10;
        reasons.add('涨潮期间，迎风区鱼类觅食活跃');
        tips.add('涨潮配合风向，鱼类聚集在迎风浅水区');
        tideTips.addAll(['选择近岸浅水区', '饵料可适当增大']);
        break;

      case TideStatus.highTide:
        // 满潮：鱼分散，各区域差异减小
        tideScore = 70;
        tideReason = '满潮鱼类分散';
        reasons.add('满潮期间，鱼类分散在各水层');
        tips.add('满潮时可尝试不同水深');
        tideTips.addAll(['尝试钓浮或钓半水', '关注水草边缘']);
        break;

      case TideStatus.falling:
        // 落潮：鱼向深水移动，背风区可能更好
        tideScore = 75;
        tideReason = '落潮鱼类向深水移动';
        scores[FishingZoneType.downwind] = scores[FishingZoneType.downwind]! + 10;
        reasons.add('落潮期间，鱼类向深水区移动');
        tips.add('落潮时关注深水区和流水汇聚处');
        tideTips.addAll(['向深水区移动', '关注水流汇聚点']);
        break;

      case TideStatus.lowTide:
        // 干潮：鱼聚集在深水，整体评分降低
        tideScore = 50;
        tideReason = '干潮期间钓鱼效果一般';
        scores.updateAll((key, value) => value - 10);
        tips.add('干潮期间建议等待涨潮或选择深水区');
        tideTips.addAll(['选择深水区域', '可提前准备下一波涨潮']);
        break;

      case TideStatus.slack:
        // 平潮：转换期，活性降低
        tideScore = 65;
        tideReason = '潮水转换期';
        tips.add('潮水转换期，鱼口可能较慢');
        tideTips.addAll(['耐心等待', '调整装备准备下一波潮汐']);
        break;
    }

    // 考虑潮差大小
    final tideRange = tideData.maxHeight - tideData.minHeight;
    if (tideRange > 3.0) {
      // 大潮
      tideScore = (tideScore * 1.1).clamp(0, 100).toInt();
      scores.updateAll((key, value) => (value * 1.05).toInt());
      tips.add('今日大潮，潮差大，钓获机会增加');
    } else if (tideRange < 1.5) {
      // 小潮
      tideScore = (tideScore * 0.9).toInt();
      tips.add('今日小潮，需耐心等待鱼口');
    }

    return TideFishingAnalysis(
      status: status,
      score: tideScore,
      recommendation: tideReason,
      tips: tideTips,
    );
  }

  /// 获取区域描述
  String getZoneDescription(FishingZoneType zone, WindDirection windDir) {
    switch (zone) {
      case FishingZoneType.upwind:
        return '选择${windDir.name}吹来的方向，面对来风垂钓';
      case FishingZoneType.downwind:
        return '选择${windDir.opposite.name}方向，背对来风垂钓';
      case FishingZoneType.crosswind:
        return '选择与${windDir.name}垂直的位置，侧对来风垂钓';
    }
  }

  /// 获取区域在图像中的大致方位建议
  /// [windDir] 风向
  /// [imageWidth] 图像宽度
  /// [imageHeight] 图像高度
  /// 返回推荐区域的相对位置描述
  String getZonePositionHint(FishingZoneType zone, WindDirection windDir) {
    // 假设用户拍摄时面向水域
    switch (zone) {
      case FishingZoneType.upwind:
        switch (windDir) {
          case WindDirection.north:
            return '图像上方区域（北侧来风）';
          case WindDirection.south:
            return '图像下方区域（南侧来风）';
          case WindDirection.east:
            return '图像右侧区域（东侧来风）';
          case WindDirection.west:
            return '图像左侧区域（西侧来风）';
          case WindDirection.northEast:
            return '图像右上方区域（东北来风）';
          case WindDirection.northWest:
            return '图像左上方区域（西北来风）';
          case WindDirection.southEast:
            return '图像右下方区域（东南来风）';
          case WindDirection.southWest:
            return '图像左下方区域（西南来风）';
          default:
            return '无法确定具体位置';
        }
      case FishingZoneType.downwind:
        // 背风区是迎风区的反方向
        return getZonePositionHint(FishingZoneType.upwind, windDir.opposite);
      case FishingZoneType.crosswind:
        return '图像中与风向垂直的区域';
    }
  }
}
