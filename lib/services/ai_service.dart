import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../models/analysis_result.dart';
import '../models/weather.dart';
import '../models/tide.dart';
import 'wind_analysis_service.dart';

/// AI分析服务
/// 使用图像分割 + 规则引擎分析钓点
/// 结合天气和风向分析推荐最佳坐钓区域
class AIService {
  // TODO: 集成 TensorFlow Lite 模型
  // Interpreter? _interpreter;

  final WindAnalysisService _windAnalysisService = WindAnalysisService();

  /// 初始化模型
  Future<void> initialize() async {
    // TODO: 加载 TFLite 模型
    // final modelPath = AppConstants.segmentationModelPath;
    // _interpreter = await Interpreter.fromAsset(modelPath);
    print('AI服务初始化完成');
  }

  /// 分析图片，识别钓点
  /// [imagePath] 图片路径
  /// [weather] 天气信息（可选，用于风向分析）
  /// [latitude] 纬度（可选，用于季节判断）
  /// [tideData] 潮汐数据（可选，用于潮汐分析）
  Future<AnalysisResult> analyzeImage(
    String imagePath, {
    Weather? weather,
    double? latitude,
    TideData? tideData,
  }) async {
    // 读取图片
    final file = File(imagePath);
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) {
      throw Exception('无法解析图片');
    }

    // 进行风向分析（如果有天气信息，结合潮汐数据）
    WindAnalysisResult? windAnalysis;
    if (weather != null) {
      windAnalysis = _windAnalysisService.analyze(
        weather,
        latitude: latitude,
        tideData: tideData,
      );
    }

    // TODO: 使用真实的图像分割模型
    // 目前使用模拟分析，结合风向分析结果
    final result = await _analyzeWithWindDirection(
      imagePath,
      image,
      windAnalysis,
      weather,
      tideData,
    );

    return result;
  }

  /// 结合风向分析进行钓点分析
  Future<AnalysisResult> _analyzeWithWindDirection(
    String imagePath,
    img.Image image,
    WindAnalysisResult? windAnalysis,
    Weather? weather,
    TideData? tideData,
  ) async {
    final random = Random();
    final fishingPoints = <FishingPoint>[];
    final recommendations = <String>[];

    // 获取风向信息，用于调整推荐位置
    final windDir = weather?.windDirectionEnum ?? WindDirection.unknown;
    final recommendedZone = windAnalysis?.recommendedZone ?? FishingZoneType.upwind;

    // 根据风向分析调整推荐位置
    // 将图像分为9个区域，根据风向选择合适的区域
    double baseX, baseY;
    switch (recommendedZone) {
      case FishingZoneType.upwind:
        // 迎风区：根据风向选择来风方向的区域
        final positions = _getUpwindPosition(windDir);
        baseX = positions['x']!;
        baseY = positions['y']!;
        break;
      case FishingZoneType.downwind:
        // 背风区：选择风去的方向
        final positions = _getDownwindPosition(windDir);
        baseX = positions['x']!;
        baseY = positions['y']!;
        break;
      case FishingZoneType.crosswind:
        // 侧风区：选择与风向垂直的位置
        baseX = 0.5;
        baseY = 0.5;
        break;
    }

    // 主推荐点（根据风向分析）
    final mainPoint = FishingPoint(
      x: (baseX + random.nextDouble() * 0.15).clamp(0.1, 0.9),
      y: (baseY + random.nextDouble() * 0.15).clamp(0.1, 0.9),
      score: 0.85 + random.nextDouble() * 0.1,
      reason: '${recommendedZone.name}最佳位置，${windAnalysis?.reason ?? "综合分析推荐"}',
      type: PointType.grassEdge,
    );
    fishingPoints.add(mainPoint);

    // 添加风向相关的建议
    if (windAnalysis != null) {
      recommendations.add('推荐在${recommendedZone.name}垂钓，置信度${windAnalysis.confidence}%');
      recommendations.addAll(windAnalysis.tips);
    }

    // 模拟识别水草区域
    final grassPoint = FishingPoint(
      x: (0.3 + random.nextDouble() * 0.2).clamp(0.1, 0.9),
      y: (0.4 + random.nextDouble() * 0.2).clamp(0.1, 0.9),
      score: 0.80 + random.nextDouble() * 0.1,
      reason: '水草边缘2-3米处，鱼类觅食活跃区',
      type: PointType.grassEdge,
    );
    fishingPoints.add(grassPoint);
    recommendations.add('水草边缘适合钓鲫鱼、鲤鱼');

    // 模拟识别深浅水交界
    final boundaryPoint = FishingPoint(
      x: (0.5 + random.nextDouble() * 0.2).clamp(0.1, 0.9),
      y: (0.3 + random.nextDouble() * 0.2).clamp(0.1, 0.9),
      score: 0.75 + random.nextDouble() * 0.1,
      reason: '深浅水交界处，鱼道位置',
      type: PointType.deepShallow,
    );
    fishingPoints.add(boundaryPoint);

    // 根据天气条件添加特殊推荐
    if (weather != null) {
      if (weather.temperature > 30) {
        // 高温天气推荐阴凉区
        final shadedPoint = FishingPoint(
          x: 0.2 + random.nextDouble() * 0.2,
          y: 0.6 + random.nextDouble() * 0.2,
          score: 0.78 + random.nextDouble() * 0.1,
          reason: '高温天气，阴凉区域鱼类聚集',
          type: PointType.shaded,
        );
        fishingPoints.add(shadedPoint);
        recommendations.add('今日气温较高，优先选择阴凉区域');
      }

      if (weather.windSpeed > 5) {
        // 大风天气推荐缓流区
        final slowWaterPoint = FishingPoint(
          x: 0.7 + random.nextDouble() * 0.15,
          y: 0.5 + random.nextDouble() * 0.2,
          score: 0.72 + random.nextDouble() * 0.1,
          reason: '风力较大，缓流区便于观漂',
          type: PointType.slowWater,
        );
        fishingPoints.add(slowWaterPoint);
      }
    }

    // 计算总体评分（风向分析加权）
    double overallScore = 0;
    for (var point in fishingPoints) {
      overallScore += point.score;
    }
    overallScore = overallScore / fishingPoints.length * 100;

    // 如果有风向分析且置信度高，提升总分
    if (windAnalysis != null && windAnalysis.confidence > 70) {
      overallScore = (overallScore * 1.1).clamp(0, 100);
    }

    // 生成带标注的结果图片
    final processedImagePath = await _generateAnnotatedImage(
      imagePath,
      image,
      fishingPoints,
      windDir: windDir,
      recommendedZone: recommendedZone,
    );

    return AnalysisResult(
      imagePath: imagePath,
      processedImagePath: processedImagePath,
      fishingPoints: fishingPoints,
      overallScore: overallScore.clamp(0, 100),
      recommendations: recommendations,
      featureAreas: {
        'water': 0.6,
        'grass': 0.15,
        'shore': 0.2,
        'obstacle': 0.05,
      },
      analyzedAt: DateTime.now(),
      windAnalysis: windAnalysis,
      tideData: tideData,
    );
  }

  /// 获取迎风区位置
  Map<String, double> _getUpwindPosition(WindDirection windDir) {
    switch (windDir) {
      case WindDirection.north:
        return {'x': 0.5, 'y': 0.2}; // 上方
      case WindDirection.south:
        return {'x': 0.5, 'y': 0.7}; // 下方
      case WindDirection.east:
        return {'x': 0.8, 'y': 0.5}; // 右侧
      case WindDirection.west:
        return {'x': 0.2, 'y': 0.5}; // 左侧
      case WindDirection.northEast:
        return {'x': 0.75, 'y': 0.25}; // 右上
      case WindDirection.northWest:
        return {'x': 0.25, 'y': 0.25}; // 左上
      case WindDirection.southEast:
        return {'x': 0.75, 'y': 0.75}; // 右下
      case WindDirection.southWest:
        return {'x': 0.25, 'y': 0.75}; // 左下
      default:
        return {'x': 0.5, 'y': 0.5}; // 中间
    }
  }

  /// 获取背风区位置
  Map<String, double> _getDownwindPosition(WindDirection windDir) {
    // 背风区是迎风区的反方向
    final upwind = _getUpwindPosition(windDir);
    return {
      'x': 1.0 - upwind['x']!,
      'y': 1.0 - upwind['y']!,
    };
  }

  /// 生成带标注的图片
  Future<String> _generateAnnotatedImage(
    String originalPath,
    img.Image image,
    List<FishingPoint> points, {
    WindDirection windDir = WindDirection.unknown,
    FishingZoneType recommendedZone = FishingZoneType.upwind,
  }) async {
    // 在图片上绘制标注点
    final annotatedImage = img.copyResize(image, width: 800);
    final width = annotatedImage.width;
    final height = annotatedImage.height;

    // 绘制风向指示（右上角）
    if (windDir != WindDirection.unknown) {
      _drawWindIndicator(annotatedImage, windDir);
    }

    // 绘制推荐区域高亮（半透明遮罩）
    _drawRecommendedZone(annotatedImage, windDir, recommendedZone);

    // 绘制各个钓点标注
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = (point.x * width).toInt();
      final y = (point.y * height).toInt();
      final radius = i == 0 ? 25 : 18; // 主推荐点更大

      // 根据评分选择颜色
      img.Color color;
      if (point.score >= 0.8) {
        color = img.ColorRgba8(255, 87, 51, 200); // 红色 - 强烈推荐
      } else if (point.score >= 0.6) {
        color = img.ColorRgba8(255, 193, 7, 200); // 黄色 - 推荐
      } else {
        color = img.ColorRgba8(33, 150, 243, 200); // 蓝色 - 一般
      }

      // 绘制圆圈标注
      img.drawCircle(
        annotatedImage,
        x: x,
        y: y,
        radius: radius,
        color: color,
      );

      // 绘制中心点
      img.fillCircle(
        annotatedImage,
        x: x,
        y: y,
        radius: i == 0 ? 8 : 5,
        color: img.ColorRgba8(255, 255, 255, 255),
      );

      // 主推荐点添加外圈
      if (i == 0) {
        img.drawCircle(
          annotatedImage,
          x: x,
          y: y,
          radius: radius + 5,
          color: img.ColorRgba8(255, 255, 255, 150),
        );
      }
    }

    // 保存结果图片
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'analysis_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final outputPath = '${directory.path}/$fileName';

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(img.encodeJpg(annotatedImage, quality: 90));

    return outputPath;
  }

  /// 绘制风向指示器
  void _drawWindIndicator(img.Image image, WindDirection windDir) {
    final centerX = image.width - 50;
    final centerY = 50;
    final radius = 30;

    // 绘制圆形背景
    img.fillCircle(
      image,
      x: centerX,
      y: centerY,
      radius: radius,
      color: img.ColorRgba8(0, 0, 0, 100),
    );

    // 绘制风向箭头
    final angle = windDir.angle * 3.14159 / 180;
    final arrowLength = 20;

    // 箭头指向风来的方向
    final endX = centerX + (arrowLength * sin(angle)).toInt();
    final endY = centerY - (arrowLength * cos(angle)).toInt();
    final startX = centerX - (arrowLength * sin(angle)).toInt();
    final startY = centerY + (arrowLength * cos(angle)).toInt();

    img.drawLine(
      image,
      x1: startX,
      y1: startY,
      x2: endX,
      y2: endY,
      color: img.ColorRgba8(255, 255, 255, 255),
      thickness: 3,
    );

    // 绘制箭头头部
    final headLength = 8;
    final headAngle1 = angle + 2.5;
    final headAngle2 = angle - 2.5;

    img.drawLine(
      image,
      x1: endX,
      y1: endY,
      x2: endX - (headLength * sin(headAngle1)).toInt(),
      y2: endY + (headLength * cos(headAngle1)).toInt(),
      color: img.ColorRgba8(255, 255, 255, 255),
      thickness: 2,
    );

    img.drawLine(
      image,
      x1: endX,
      y1: endY,
      x2: endX - (headLength * sin(headAngle2)).toInt(),
      y2: endY + (headLength * cos(headAngle2)).toInt(),
      color: img.ColorRgba8(255, 255, 255, 255),
      thickness: 2,
    );
  }

  /// 绘制推荐区域高亮
  void _drawRecommendedZone(
    img.Image image,
    WindDirection windDir,
    FishingZoneType zone,
  ) {
    final width = image.width;
    final height = image.height;

    // 根据风向和推荐区域类型确定高亮区域
    int startX, startY, endX, endY;

    switch (zone) {
      case FishingZoneType.upwind:
        final pos = _getUpwindPosition(windDir);
        startX = ((pos['x']! - 0.2) * width).toInt().clamp(0, width);
        startY = ((pos['y']! - 0.2) * height).toInt().clamp(0, height);
        endX = ((pos['x']! + 0.2) * width).toInt().clamp(0, width);
        endY = ((pos['y']! + 0.2) * height).toInt().clamp(0, height);
        break;
      case FishingZoneType.downwind:
        final pos = _getDownwindPosition(windDir);
        startX = ((pos['x']! - 0.2) * width).toInt().clamp(0, width);
        startY = ((pos['y']! - 0.2) * height).toInt().clamp(0, height);
        endX = ((pos['x']! + 0.2) * width).toInt().clamp(0, width);
        endY = ((pos['y']! + 0.2) * height).toInt().clamp(0, height);
        break;
      case FishingZoneType.crosswind:
        // 侧风区域：中间带状区域
        startX = (width * 0.3).toInt();
        startY = (height * 0.3).toInt();
        endX = (width * 0.7).toInt();
        endY = (height * 0.7).toInt();
        break;
    }

    // 绘制半透明绿色区域表示推荐区
    for (int x = startX; x < endX; x++) {
      for (int y = startY; y < endY; y++) {
        if (x >= 0 && x < width && y >= 0 && y < height) {
          final pixel = image.getPixel(x, y);
          // 叠加半透明绿色
          final newR = ((pixel.r * 0.85) + (76 * 0.15)).toInt();
          final newG = ((pixel.g * 0.85) + (175 * 0.15)).toInt();
          final newB = ((pixel.b * 0.85) + (80 * 0.15)).toInt();
          image.setPixelRgba(x, y, newR, newG, newB, pixel.a.toInt());
        }
      }
    }

    // 绘制区域边框
    img.drawRect(
      image,
      x1: startX,
      y1: startY,
      x2: endX,
      y2: endY,
      color: img.ColorRgba8(76, 175, 80, 200),
      thickness: 3,
    );
  }

  /// 释放资源
  void dispose() {
    // _interpreter?.close();
  }
}
