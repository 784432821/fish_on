import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/tide.dart';
import '../constants/app_constants.dart';
import '../utils/qweather_auth.dart';

/// 潮汐站点信息
class TideStation {
  final String id;
  final String name;
  final double longitude;
  final double latitude;
  final double distance; // 距离用户的距离（公里）
  final String? city; // 所属城市

  TideStation({
    required this.id,
    required this.name,
    required this.longitude,
    required this.latitude,
    required this.distance,
    this.city,
  });
}

/// 潮汐数据服务 (使用和风天气API - JWT认证)
class TideService {
  final String _projectId = AppConstants.qweatherProjectId;
  final String _credentialId = AppConstants.qweatherCredentialId;
  final String _privateKey = AppConstants.qweatherPrivateKey;
  final String _baseUrl = AppConstants.tideBaseUrl;
  final String _geoBaseUrl = AppConstants.geoBaseUrl;

  // 缓存站点信息
  TideStation? _cachedStation;
  // 用户手动选择的站点
  TideStation? _selectedStation;
  // 所有站点列表缓存
  List<TideStation>? _allStationsCache;

  /// 沿海城市列表（用于查询潮汐站点）
  static const List<String> _coastalCities = [
    '青岛', '上海', '深圳', '厦门', '大连', '天津', '宁波', '广州',
    '福州', '烟台', '威海', '日照', '连云港', '温州', '汕头', '珠海',
    '北海', '三亚', '海口', '湛江', '秦皇岛', '营口', '丹东', '南通',
    '舟山', '台州', '泉州', '漳州', '惠州', '东莞', '中山', '江门',
  ];

  /// 获取认证Header
  Map<String, String> _getAuthHeaders() {
    final token = QWeatherAuth.generateJwt(_credentialId, _projectId, _privateKey);
    return {
      'Authorization': 'Bearer $token',
    };
  }

  /// 检查凭据是否已配置
  bool get _isConfigured =>
      _projectId.isNotEmpty && _credentialId.isNotEmpty && _privateKey.isNotEmpty;

  /// 使用Haversine公式计算两点之间的距离（单位：公里）
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371; // 地球半径（公里）

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * pi / 180;
  }

  /// 通过坐标获取用户所在城市（逆地理编码）
  Future<Map<String, dynamic>?> _getCityFromLocation(
    double latitude,
    double longitude,
  ) async {
    try {
      // 和风天气GEO API支持通过坐标查询城市
      final location = '$longitude,$latitude';
      final url = Uri.parse('$_geoBaseUrl/city/lookup?location=$location');

      print('逆地理编码查询: $url');
      final response = await http.get(url, headers: _getAuthHeaders());

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '200' && data['location'] != null) {
          final locations = data['location'] as List;
          if (locations.isNotEmpty) {
            final cityInfo = locations[0];
            print('用户所在城市: ${cityInfo['name']}');
            return {
              'name': cityInfo['name'],
              'lat': double.tryParse(cityInfo['lat'] ?? '0') ?? 0,
              'lon': double.tryParse(cityInfo['lon'] ?? '0') ?? 0,
            };
          }
        }
      }
    } catch (e) {
      print('逆地理编码失败: $e');
    }
    return null;
  }

  /// 通过POI API查询附近的潮汐站点
  Future<TideStation?> _findNearbyTideStation(
    double latitude,
    double longitude,
  ) async {
    // 如果缓存有效，直接返回
    if (_cachedStation != null) {
      return _cachedStation;
    }

    try {
      // 和风天气POI API
      // 使用 /poi/lookup 端点，type=TSTA 查询潮汐站点
      final location = '$longitude,$latitude';
      final url = Uri.parse(
          '$_geoBaseUrl/poi/lookup?location=$location&type=TSTA&number=20');

      print('查询附近潮汐站点: $url');
      print('用户位置: 纬度=$latitude, 经度=$longitude');
      final response = await http.get(url, headers: _getAuthHeaders());

      print('POI响应: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '200' && data['poi'] != null) {
          final poiList = data['poi'] as List;
          if (poiList.isNotEmpty) {
            // 找到距离最近的站点
            TideStation? nearest;
            double minDistance = double.infinity;

            for (final poi in poiList) {
              final poiLat = double.tryParse(poi['lat'] ?? '0') ?? 0;
              final poiLon = double.tryParse(poi['lon'] ?? '0') ?? 0;
              final distance = _calculateDistance(latitude, longitude, poiLat, poiLon);

              if (distance < minDistance) {
                minDistance = distance;
                nearest = TideStation(
                  id: poi['id'],
                  name: poi['name'],
                  longitude: poiLon,
                  latitude: poiLat,
                  distance: distance,
                );
              }
            }

            if (nearest != null) {
              _cachedStation = nearest;
              print('找到潮汐站点: ${nearest.name} (${nearest.id}), 距离: ${nearest.distance.toStringAsFixed(1)}km');
              return nearest;
            }
          }
        }
      }

      // 如果直接查询没找到，尝试通过城市查询
      print('直接查询未找到潮汐站点，尝试通过城市查询...');
      return await _findTideStationByCity(latitude, longitude);
    } catch (e) {
      print('查询潮汐站点异常: $e');
      return null;
    }
  }

  /// 通过用户所在城市查询潮汐站点（优化版：先获取用户城市，只查询该城市附近站点）
  Future<TideStation?> _findTideStationByCity(
    double latitude,
    double longitude,
  ) async {
    // 1. 通过逆地理编码获取用户所在城市
    final cityInfo = await _getCityFromLocation(latitude, longitude);

    if (cityInfo != null) {
      final cityName = cityInfo['name'] as String;

      try {
        // 2. 使用城市名查询该城市的潮汐站点
        // 使用 /poi/lookup 端点，type=TSTA，city 参数限定城市范围
        final poiUrl = Uri.parse(
            '$_geoBaseUrl/poi/lookup?location=$cityName&type=TSTA&number=20');
        print('查询城市[$cityName]潮汐站点: $poiUrl');
        final poiResponse = await http.get(poiUrl, headers: _getAuthHeaders());

        print('城市POI响应: ${poiResponse.statusCode}, ${poiResponse.body}');

        if (poiResponse.statusCode == 200) {
          final poiData = json.decode(poiResponse.body);
          if (poiData['code'] == '200' && poiData['poi'] != null) {
            final poiList = poiData['poi'] as List;
            if (poiList.isNotEmpty) {
              // 3. 找到距离用户位置最近的站点
              TideStation? nearest;
              double minDistance = double.infinity;

              for (final poi in poiList) {
                final poiLat = double.tryParse(poi['lat'] ?? '0') ?? 0;
                final poiLon = double.tryParse(poi['lon'] ?? '0') ?? 0;
                final distance = _calculateDistance(latitude, longitude, poiLat, poiLon);

                if (distance < minDistance) {
                  minDistance = distance;
                  nearest = TideStation(
                    id: poi['id'],
                    name: poi['name'],
                    longitude: poiLon,
                    latitude: poiLat,
                    distance: distance,
                    city: cityName,
                  );
                }
              }

              if (nearest != null) {
                _cachedStation = nearest;
                print('通过城市[$cityName]找到最近潮汐站点: ${nearest.name} (${nearest.id}), 距离: ${nearest.distance.toStringAsFixed(1)}km');
                return nearest;
              }
            }
          }
        }
      } catch (e) {
        print('查询城市[$cityName]潮汐站点失败: $e');
      }
    }

    print('未能通过用户所在城市找到潮汐站点');
    return null;
  }

  /// 清除缓存的站点（当用户位置显著变化时调用）
  void clearStationCache() {
    _cachedStation = null;
    _allStationsCache = null;
  }

  /// 设置用户手动选择的站点
  void setSelectedStation(TideStation station) {
    _selectedStation = station;
    _cachedStation = station;
    print('用户选择站点: ${station.name} (${station.id})');
  }

  /// 清除用户选择的站点
  void clearSelectedStation() {
    _selectedStation = null;
  }

  /// 获取用户选择的站点
  TideStation? get selectedStation => _selectedStation;

  /// 获取所有可用的潮汐站点（按距离排序）
  /// [latitude] 用户纬度
  /// [longitude] 用户经度
  /// [onProgress] 进度回调（当前城市索引，总城市数）
  Future<List<TideStation>> getAllTideStations(
    double latitude,
    double longitude, {
    void Function(int current, int total)? onProgress,
  }) async {
    // 如果有缓存，直接返回（重新计算距离）
    if (_allStationsCache != null && _allStationsCache!.isNotEmpty) {
      return _sortStationsByDistance(_allStationsCache!, latitude, longitude);
    }

    final Map<String, TideStation> stationsMap = {};
    final totalCities = _coastalCities.length;

    for (int i = 0; i < totalCities; i++) {
      final city = _coastalCities[i];
      onProgress?.call(i + 1, totalCities);

      try {
        // 直接使用城市名查询潮汐站点
        // 使用 /poi/lookup 端点，type=TSTA
        final poiUrl = Uri.parse(
            '$_geoBaseUrl/poi/lookup?location=$city&type=TSTA&number=20');
        final poiResponse = await http.get(poiUrl, headers: _getAuthHeaders());

        if (poiResponse.statusCode == 200) {
          final poiData = json.decode(poiResponse.body);
          if (poiData['code'] == '200' && poiData['poi'] != null) {
            final poiList = poiData['poi'] as List;
            for (final poi in poiList) {
              final id = poi['id'] as String;
              if (!stationsMap.containsKey(id)) {
                final poiLat = double.tryParse(poi['lat'] ?? '0') ?? 0;
                final poiLon = double.tryParse(poi['lon'] ?? '0') ?? 0;
                final distance = _calculateDistance(latitude, longitude, poiLat, poiLon);

                stationsMap[id] = TideStation(
                  id: id,
                  name: poi['name'],
                  longitude: poiLon,
                  latitude: poiLat,
                  distance: distance,
                  city: city,
                );
              }
            }
          }
        }
      } catch (e) {
        print('查询城市[$city]潮汐站点失败: $e');
      }
    }

    final stations = stationsMap.values.toList();
    _allStationsCache = stations;

    // 按距离排序
    return _sortStationsByDistance(stations, latitude, longitude);
  }

  /// 按距离重新排序站点列表
  List<TideStation> _sortStationsByDistance(
    List<TideStation> stations,
    double latitude,
    double longitude,
  ) {
    // 重新计算距离并排序
    final sorted = stations.map((s) {
      final distance = _calculateDistance(latitude, longitude, s.latitude, s.longitude);
      return TideStation(
        id: s.id,
        name: s.name,
        longitude: s.longitude,
        latitude: s.latitude,
        distance: distance,
        city: s.city,
      );
    }).toList();

    sorted.sort((a, b) => a.distance.compareTo(b.distance));
    return sorted;
  }

  /// 获取潮汐数据
  Future<TideData?> getTideData(
    double latitude,
    double longitude, {
    DateTime? date,
  }) async {
    date ??= DateTime.now();

    if (!_isConfigured) {
      print('和风天气凭据未配置');
      return null;
    }

    try {
      // 优先使用用户选择的站点，否则自动查找
      TideStation? station = _selectedStation ?? _cachedStation;
      if (station == null) {
        station = await _findNearbyTideStation(latitude, longitude);
      }

      if (station == null) {
        print('未找到潮汐站点');
        return null;
      }

      // 使用站点ID查询潮汐数据
      final dateStr =
          '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
      final url = Uri.parse(
          '$_baseUrl/ocean/tide?location=${station.id}&date=$dateStr');

      print('查询潮汐数据: $url');
      final response = await http.get(url, headers: _getAuthHeaders());

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('潮汐API响应: $data');
        if (data['code'] == '200') {
          return _parseTideData(data, date, station);
        }
        print('潮汐API返回错误码: ${data['code']}, ${response.body}');
      } else {
        print('获取潮汐数据失败: ${response.statusCode}, 响应: ${response.body}');
      }

      return null;
    } catch (e) {
      print('潮汐请求异常: $e');
      return null;
    }
  }

  /// 获取多日潮汐数据
  Future<List<TideData>> getTideForecast(
    double latitude,
    double longitude, {
    int days = 3,
  }) async {
    final List<TideData> forecast = [];
    final now = DateTime.now();

    for (int i = 0; i < days; i++) {
      final date = now.add(Duration(days: i));
      final data = await getTideData(latitude, longitude, date: date);
      if (data != null) {
        forecast.add(data);
      }
    }

    return forecast;
  }

  /// 解析和风天气API返回的潮汐数据
  TideData _parseTideData(
    Map<String, dynamic> json,
    DateTime date,
    TideStation station,
  ) {
    final tideTable = json['tideTable'] as List? ?? [];
    final tideHourly = json['tideHourly'] as List? ?? [];

    final List<TidePoint> tidePoints = [];
    for (final item in tideTable) {
      // 和风API返回的字段是 fxTime，不是 time
      final timeStr = item['fxTime'];
      if (timeStr == null || timeStr.toString().isEmpty) continue;

      try {
        // 时间格式: 2026-01-13T01:47+08:00
        final time = DateTime.parse(timeStr);

        tidePoints.add(TidePoint(
          time: time,
          height: double.tryParse(item['height']?.toString() ?? '0') ?? 0,
          type: item['type'] == 'H' ? TideType.high : TideType.low,
        ));
      } catch (e) {
        print('解析潮汐点时间失败: $timeStr, 错误: $e');
      }
    }

    final List<TideHourData> hourlyData = [];
    for (final item in tideHourly) {
      // 和风API返回的字段是 fxTime
      final timeStr = item['fxTime'];
      if (timeStr == null || timeStr.toString().isEmpty) continue;

      try {
        hourlyData.add(TideHourData(
          time: DateTime.parse(timeStr),
          height: double.tryParse(item['height']?.toString() ?? '0') ?? 0,
        ));
      } catch (e) {
        print('解析小时潮汐数据失败: $timeStr, 错误: $e');
      }
    }

    double maxHeight = 0;
    double minHeight = double.infinity;
    for (final point in tidePoints) {
      if (point.height > maxHeight) maxHeight = point.height;
      if (point.height < minHeight) minHeight = point.height;
    }

    print('解析完成: ${tidePoints.length}个潮汐点, ${hourlyData.length}个小时数据');

    return TideData(
      date: date,
      stationName: station.name,
      stationId: station.id,
      tidePoints: tidePoints,
      hourlyData: hourlyData,
      maxHeight: maxHeight,
      minHeight: minHeight == double.infinity ? 0 : minHeight,
      updateTime: DateTime.now(),
    );
  }

  /// 获取缓存的站点信息
  TideStation? get cachedStation => _cachedStation;

  /// 分析潮汐对钓鱼的影响
  TideFishingAnalysis analyzeTideForFishing(TideData tideData) {
    final status = tideData.getCurrentStatus();
    int score;
    String recommendation;
    List<String> tips = [];

    switch (status) {
      case TideStatus.rising:
        score = 90;
        recommendation = '涨潮期间是钓鱼的最佳时机，鱼类随潮水觅食活跃';
        tips.addAll([
          '鱼类随涨潮进入近岸觅食',
          '建议钓近岸浅水区域',
          '可选用较轻的铅坠',
          '饵料可适当增大',
        ]);
        break;

      case TideStatus.highTide:
        score = 70;
        recommendation = '满潮期间鱼类分散，可尝试不同水层';
        tips.addAll([
          '鱼类可能分散在各水层',
          '尝试钓浮或钓半水',
          '关注水草边缘区域',
        ]);
        break;

      case TideStatus.falling:
        score = 75;
        recommendation = '落潮初期仍是较好的钓鱼时机';
        tips.addAll([
          '落潮带走食物，鱼类会追逐觅食',
          '建议向深水区移动',
          '关注流水汇聚的区域',
        ]);
        break;

      case TideStatus.lowTide:
        score = 50;
        recommendation = '干潮期间建议选择深水区域或等待涨潮';
        tips.addAll([
          '鱼类退至深水区',
          '可提前做好下一次涨潮的准备',
          '适合休息或更换钓位',
        ]);
        break;

      case TideStatus.slack:
        score = 65;
        recommendation = '潮水转换期，鱼类活动减少，可耐心等待';
        tips.addAll([
          '潮水转换期鱼口较慢',
          '可利用此时调整装备',
          '准备迎接下一波潮汐',
        ]);
        break;
    }

    // 根据潮差调整评分
    final tideRange = tideData.maxHeight - tideData.minHeight;
    if (tideRange > 3.0) {
      score = (score * 1.1).clamp(0, 100).toInt();
      tips.add('今日大潮，潮差大，钓获机会更多');
    } else if (tideRange < 1.5) {
      score = (score * 0.9).toInt();
      tips.add('今日小潮，潮差小，需耐心等待');
    }

    return TideFishingAnalysis(
      status: status,
      score: score,
      recommendation: recommendation,
      tips: tips,
    );
  }
}
