import 'dart:math';

/// 潮汐状态枚举
enum TideStatus {
  rising('涨潮', '水位上升中'),
  falling('落潮', '水位下降中'),
  highTide('满潮', '潮位最高点'),
  lowTide('干潮', '潮位最低点'),
  slack('平潮', '潮水转换期');

  final String name;
  final String description;
  const TideStatus(this.name, this.description);
}

/// 潮汐类型
enum TideType {
  high('高潮'),
  low('低潮');

  final String name;
  const TideType(this.name);
}

/// 单个潮汐点数据
class TidePoint {
  final DateTime time;
  final double height;
  final TideType type;

  TidePoint({
    required this.time,
    required this.height,
    required this.type,
  });

  factory TidePoint.fromJson(Map<String, dynamic> json) {
    return TidePoint(
      time: DateTime.parse(json['time']),
      height: (json['height'] as num).toDouble(),
      type: json['type'] == 'high' ? TideType.high : TideType.low,
    );
  }

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'height': height,
        'type': type == TideType.high ? 'high' : 'low',
      };

  /// 格式化时间显示
  String get formattedTime {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

/// 潮汐小时数据（用于绘制曲线）
class TideHourData {
  final DateTime time;
  final double height;

  TideHourData({
    required this.time,
    required this.height,
  });

  factory TideHourData.fromJson(Map<String, dynamic> json) {
    return TideHourData(
      time: DateTime.parse(json['time']),
      height: (json['height'] as num).toDouble(),
    );
  }
}

/// 当日潮汐数据
class TideData {
  final DateTime date;
  final String stationName;
  final String stationId;
  final List<TidePoint> tidePoints;
  final List<TideHourData> hourlyData;
  final double maxHeight;
  final double minHeight;
  final DateTime? updateTime;

  TideData({
    required this.date,
    required this.stationName,
    required this.stationId,
    required this.tidePoints,
    required this.hourlyData,
    required this.maxHeight,
    required this.minHeight,
    this.updateTime,
  });

  /// 获取当前潮汐状态
  TideStatus getCurrentStatus() {
    final now = DateTime.now();

    // 找到当前时间前后最近的潮汐点
    TidePoint? prevPoint;
    TidePoint? nextPoint;

    for (int i = 0; i < tidePoints.length; i++) {
      if (tidePoints[i].time.isAfter(now)) {
        nextPoint = tidePoints[i];
        if (i > 0) {
          prevPoint = tidePoints[i - 1];
        }
        break;
      }
      prevPoint = tidePoints[i];
    }

    // 判断是否接近高低潮时间（前后30分钟内）
    if (nextPoint != null) {
      final toNext = nextPoint.time.difference(now).inMinutes;
      if (toNext <= 30 && toNext >= 0) {
        return nextPoint.type == TideType.high
            ? TideStatus.highTide
            : TideStatus.lowTide;
      }
    }

    if (prevPoint != null) {
      final fromPrev = now.difference(prevPoint.time).inMinutes;
      if (fromPrev <= 30 && fromPrev >= 0) {
        return prevPoint.type == TideType.high
            ? TideStatus.highTide
            : TideStatus.lowTide;
      }
    }

    // 判断潮水转换期（前后1小时内）
    if (prevPoint != null && nextPoint != null) {
      final fromPrev = now.difference(prevPoint.time).inMinutes;
      final toNext = nextPoint.time.difference(now).inMinutes;
      if (fromPrev <= 60 || toNext <= 60) {
        // 检查是否真的处于转换期（高潮后或低潮前）
        if (fromPrev <= 60 &&
            (prevPoint.type == TideType.high ||
                prevPoint.type == TideType.low)) {
          return TideStatus.slack;
        }
      }
    }

    // 根据前后潮汐类型判断涨落
    if (prevPoint != null && prevPoint.type == TideType.low) {
      return TideStatus.rising;
    } else if (prevPoint != null && prevPoint.type == TideType.high) {
      return TideStatus.falling;
    }

    // 默认根据小时数据判断
    return _getStatusFromHourlyData(now);
  }

  /// 从小时数据判断潮汐状态
  TideStatus _getStatusFromHourlyData(DateTime now) {
    if (hourlyData.length < 2) return TideStatus.slack;

    for (int i = 0; i < hourlyData.length - 1; i++) {
      if (hourlyData[i].time.isBefore(now) &&
          (i + 1 >= hourlyData.length || hourlyData[i + 1].time.isAfter(now))) {
        if (hourlyData[i + 1].height > hourlyData[i].height) {
          return TideStatus.rising;
        } else {
          return TideStatus.falling;
        }
      }
    }
    return TideStatus.slack;
  }

  /// 获取当前潮位（通过小时数据插值）
  double getCurrentHeight() {
    final now = DateTime.now();

    if (hourlyData.isEmpty) {
      return (maxHeight + minHeight) / 2;
    }

    // 找到当前时间前后的小时数据进行插值
    for (int i = 0; i < hourlyData.length - 1; i++) {
      if (hourlyData[i].time.isBefore(now) &&
          hourlyData[i + 1].time.isAfter(now)) {
        final totalMinutes =
            hourlyData[i + 1].time.difference(hourlyData[i].time).inMinutes;
        final elapsedMinutes = now.difference(hourlyData[i].time).inMinutes;
        final t = totalMinutes > 0 ? elapsedMinutes / totalMinutes : 0.0;
        return hourlyData[i].height +
            (hourlyData[i + 1].height - hourlyData[i].height) * t;
      }
    }

    return hourlyData.isNotEmpty ? hourlyData.last.height : (maxHeight + minHeight) / 2;
  }

  /// 获取下一个潮汐时间
  TidePoint? getNextTidePoint() {
    final now = DateTime.now();
    for (final point in tidePoints) {
      if (point.time.isAfter(now)) {
        return point;
      }
    }
    return null;
  }

  /// 距离下一个潮汐的时间描述
  String getTimeToNextTide() {
    final next = getNextTidePoint();
    if (next == null) return '暂无数据';

    final diff = next.time.difference(DateTime.now());
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;

    if (hours > 0) {
      return '${hours}小时${minutes}分钟后${next.type.name}';
    }
    return '${minutes}分钟后${next.type.name}';
  }

  /// 获取潮差
  double get tideRange => maxHeight - minHeight;

  /// 判断是否为大潮
  bool get isSpringTide => tideRange > 3.0;

  /// 判断是否为小潮
  bool get isNeapTide => tideRange < 1.5;

  factory TideData.fromJson(Map<String, dynamic> json) {
    return TideData(
      date: DateTime.parse(json['date']),
      stationName: json['station_name'] ?? '',
      stationId: json['station_id'] ?? '',
      tidePoints:
          (json['tide_points'] as List).map((e) => TidePoint.fromJson(e)).toList(),
      hourlyData: (json['hourly_data'] as List?)
              ?.map((e) => TideHourData.fromJson(e))
              .toList() ??
          [],
      maxHeight: (json['max_height'] as num?)?.toDouble() ?? 0,
      minHeight: (json['min_height'] as num?)?.toDouble() ?? 0,
      updateTime:
          json['update_time'] != null ? DateTime.parse(json['update_time']) : null,
    );
  }
}

/// 潮汐对钓鱼的影响分析结果
class TideFishingAnalysis {
  final TideStatus status;
  final int score;
  final String recommendation;
  final List<String> tips;

  TideFishingAnalysis({
    required this.status,
    required this.score,
    required this.recommendation,
    required this.tips,
  });
}
