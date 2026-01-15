import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import '../models/weather.dart';
import '../utils/qweather_auth.dart';

/// 天气服务 (使用和风天气API - JWT认证)
class WeatherService {
  final String _projectId = AppConstants.qweatherProjectId;
  final String _credentialId = AppConstants.qweatherCredentialId;
  final String _privateKey = AppConstants.qweatherPrivateKey;
  final String _baseUrl = AppConstants.weatherBaseUrl;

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

  /// 获取实时天气
  Future<Weather?> getCurrentWeather(double latitude, double longitude) async {
    if (!_isConfigured) {
      print('和风天气凭据未配置');
      return _getMockWeather();
    }

    try {
      final location = '$longitude,$latitude';
      final url = Uri.parse('$_baseUrl/weather/now?location=$location');

      final response = await http.get(url, headers: _getAuthHeaders());

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '200') {
          return Weather.fromQWeatherJson(data);
        }
        print('天气API返回错误码: ${data['code']}');
      }

      print('获取天气失败: ${response.statusCode}, 响应: ${response.body}');
      return _getMockWeather();
    } catch (e) {
      print('天气请求异常: $e');
      return _getMockWeather();
    }
  }

  /// 获取天气预报 (3天)
  Future<List<WeatherForecast>> getForecast(
    double latitude,
    double longitude,
  ) async {
    if (!_isConfigured) {
      return _getMockForecast();
    }

    try {
      final location = '$longitude,$latitude';
      final url = Uri.parse('$_baseUrl/weather/3d?location=$location');

      final response = await http.get(url, headers: _getAuthHeaders());

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '200') {
          final List<dynamic> daily = data['daily'];
          return daily
              .map((item) => WeatherForecast.fromQWeatherJson(item))
              .toList();
        }
      }

      return _getMockForecast();
    } catch (e) {
      print('天气预报请求异常: $e');
      return _getMockForecast();
    }
  }

  /// 模拟天气数据 (API Key未配置时使用)
  Weather _getMockWeather() {
    return Weather(
      condition: '多云',
      icon: '101',
      temperature: 22,
      feelsLike: 21,
      humidity: 65,
      pressure: 1015,
      windDirection: '东南风',
      windSpeed: 3.5,
      windScale: 3,
      visibility: 10,
      precip: 0,
      dew: 15,
      cloud: 40,
      updateTime: DateTime.now(),
    );
  }

  List<WeatherForecast> _getMockForecast() {
    final now = DateTime.now();
    return [
      WeatherForecast(
        date: now,
        conditionDay: '多云',
        conditionNight: '晴',
        tempMax: 26,
        tempMin: 18,
        windDirection: '东南风',
        windSpeed: 3,
      ),
      WeatherForecast(
        date: now.add(const Duration(days: 1)),
        conditionDay: '晴',
        conditionNight: '晴',
        tempMax: 28,
        tempMin: 19,
        windDirection: '南风',
        windSpeed: 2,
      ),
      WeatherForecast(
        date: now.add(const Duration(days: 2)),
        conditionDay: '多云',
        conditionNight: '阴',
        tempMax: 25,
        tempMin: 17,
        windDirection: '东风',
        windSpeed: 4,
      ),
    ];
  }
}
