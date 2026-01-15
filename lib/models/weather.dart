/// 风向枚举
enum WindDirection {
  north('北风', 0),
  northEast('东北风', 45),
  east('东风', 90),
  southEast('东南风', 135),
  south('南风', 180),
  southWest('西南风', 225),
  west('西风', 270),
  northWest('西北风', 315),
  unknown('未知', 0);

  final String name;
  final double angle; // 风向角度 (0-360, 0为正北)

  const WindDirection(this.name, this.angle);

  /// 从中文风向名称解析
  static WindDirection fromName(String name) {
    // 处理各种格式
    final normalized = name.replaceAll('风', '');
    switch (normalized) {
      case '北':
        return WindDirection.north;
      case '东北':
        return WindDirection.northEast;
      case '东':
        return WindDirection.east;
      case '东南':
        return WindDirection.southEast;
      case '南':
        return WindDirection.south;
      case '西南':
        return WindDirection.southWest;
      case '西':
        return WindDirection.west;
      case '西北':
        return WindDirection.northWest;
      default:
        return WindDirection.unknown;
    }
  }

  /// 获取相反方向（用于判断背风区）
  WindDirection get opposite {
    switch (this) {
      case WindDirection.north:
        return WindDirection.south;
      case WindDirection.south:
        return WindDirection.north;
      case WindDirection.east:
        return WindDirection.west;
      case WindDirection.west:
        return WindDirection.east;
      case WindDirection.northEast:
        return WindDirection.southWest;
      case WindDirection.southWest:
        return WindDirection.northEast;
      case WindDirection.northWest:
        return WindDirection.southEast;
      case WindDirection.southEast:
        return WindDirection.northWest;
      default:
        return WindDirection.unknown;
    }
  }
}

/// 季节枚举
enum Season {
  spring('春季'),
  summer('夏季'),
  autumn('秋季'),
  winter('冬季');

  final String name;
  const Season(this.name);

  /// 根据月份获取季节
  static Season fromMonth(int month) {
    if (month >= 3 && month <= 5) return Season.spring;
    if (month >= 6 && month <= 8) return Season.summer;
    if (month >= 9 && month <= 11) return Season.autumn;
    return Season.winter;
  }

  /// 获取当前季节
  static Season get current => fromMonth(DateTime.now().month);
}

/// 天气数据模型
class Weather {
  final String condition;      // 天气状况
  final String icon;           // 天气图标代码
  final double temperature;    // 温度 (摄氏度)
  final double feelsLike;      // 体感温度
  final int humidity;          // 湿度 (%)
  final double pressure;       // 气压 (hPa)
  final String windDirection;  // 风向文字
  final double windSpeed;      // 风速 (m/s)
  final int windScale;         // 风力等级 (1-12级)
  final int visibility;        // 能见度 (km)
  final double precip;         // 当前小时累计降水量 (mm)
  final double dew;            // 露点温度 (摄氏度)
  final int cloud;             // 云量 (%)
  final DateTime updateTime;   // 更新时间

  Weather({
    required this.condition,
    this.icon = '',
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.pressure,
    required this.windDirection,
    required this.windSpeed,
    this.windScale = 0,
    required this.visibility,
    this.precip = 0,
    this.dew = 0,
    this.cloud = 0,
    required this.updateTime,
  });

  /// 解析后的风向
  WindDirection get windDirectionEnum => WindDirection.fromName(windDirection);

  /// 获取风力等级描述
  String get windScaleDesc {
    if (windScale <= 0) {
      // 根据风速估算风力等级
      if (windSpeed < 0.3) return '无风';
      if (windSpeed < 1.6) return '1级';
      if (windSpeed < 3.4) return '2级';
      if (windSpeed < 5.5) return '3级';
      if (windSpeed < 8.0) return '4级';
      if (windSpeed < 10.8) return '5级';
      if (windSpeed < 13.9) return '6级';
      if (windSpeed < 17.2) return '7级';
      return '7级以上';
    }
    return '$windScale级';
  }

  /// 当前季节
  Season get season => Season.current;

  factory Weather.fromQWeatherJson(Map<String, dynamic> json) {
    final now = json['now'];
    return Weather(
      condition: now['text'] ?? '未知',
      icon: now['icon'] ?? '',
      temperature: double.tryParse(now['temp'] ?? '0') ?? 0,
      feelsLike: double.tryParse(now['feelsLike'] ?? '0') ?? 0,
      humidity: int.tryParse(now['humidity'] ?? '0') ?? 0,
      pressure: double.tryParse(now['pressure'] ?? '0') ?? 0,
      windDirection: now['windDir'] ?? '未知',
      windSpeed: double.tryParse(now['windSpeed'] ?? '0') ?? 0,
      windScale: int.tryParse(now['windScale'] ?? '0') ?? 0,
      visibility: int.tryParse(now['vis'] ?? '0') ?? 0,
      precip: double.tryParse(now['precip'] ?? '0') ?? 0,
      dew: double.tryParse(now['dew'] ?? '0') ?? 0,
      cloud: int.tryParse(now['cloud'] ?? '0') ?? 0,
      updateTime: DateTime.now(),
    );
  }

  /// 计算钓鱼指数 (0-100)
  int get fishingIndex {
    double score = 50;

    // 气压影响 (1000-1030 hPa 最佳)
    if (pressure >= 1010 && pressure <= 1020) {
      score += 20;
    } else if (pressure >= 1000 && pressure <= 1030) {
      score += 10;
    } else {
      score -= 10;
    }

    // 温度影响 (15-28度最佳)
    if (temperature >= 18 && temperature <= 25) {
      score += 15;
    } else if (temperature >= 15 && temperature <= 28) {
      score += 8;
    } else if (temperature < 5 || temperature > 35) {
      score -= 20;
    }

    // 风速影响 (微风最佳)
    if (windSpeed <= 3) {
      score += 10;
    } else if (windSpeed <= 5) {
      score += 5;
    } else if (windSpeed > 8) {
      score -= 15;
    }

    // 天气状况影响
    if (condition.contains('晴') || condition.contains('多云')) {
      score += 10;
    } else if (condition.contains('雨') || condition.contains('雪')) {
      score -= 10;
    }

    return score.clamp(0, 100).toInt();
  }

  String get fishingAdvice {
    final index = fishingIndex;
    if (index >= 80) return '极佳天气，强烈建议出钓！';
    if (index >= 60) return '天气不错，适合钓鱼';
    if (index >= 40) return '天气一般，注意调整钓法';
    if (index >= 20) return '天气较差，建议谨慎出钓';
    return '天气恶劣，不建议钓鱼';
  }
}

/// 天气预报
class WeatherForecast {
  final DateTime date;
  final String conditionDay;
  final String conditionNight;
  final double tempMax;
  final double tempMin;
  final String windDirection;
  final double windSpeed;

  WeatherForecast({
    required this.date,
    required this.conditionDay,
    required this.conditionNight,
    required this.tempMax,
    required this.tempMin,
    required this.windDirection,
    required this.windSpeed,
  });

  factory WeatherForecast.fromQWeatherJson(Map<String, dynamic> json) {
    return WeatherForecast(
      date: DateTime.parse(json['fxDate']),
      conditionDay: json['textDay'] ?? '未知',
      conditionNight: json['textNight'] ?? '未知',
      tempMax: double.tryParse(json['tempMax'] ?? '0') ?? 0,
      tempMin: double.tryParse(json['tempMin'] ?? '0') ?? 0,
      windDirection: json['windDirDay'] ?? '未知',
      windSpeed: double.tryParse(json['windSpeedDay'] ?? '0') ?? 0,
    );
  }
}
