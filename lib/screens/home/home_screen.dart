import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/location_service.dart';
import '../../services/weather_service.dart';
import '../../services/storage_service.dart';
import '../../services/tide_service.dart';
import '../../models/weather.dart';
import '../../models/spot.dart';
import '../../models/tide.dart';
import '../../widgets/tide_card.dart';
import '../../widgets/tide_station_picker.dart';
import '../analysis/analysis_screen.dart';
import '../tide/tide_detail_screen.dart';

/// 首页
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final TideService _tideService = TideService();
  Weather? _weather;
  Position? _position;
  TideData? _tideData;
  List<Spot> _recentSpots = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // 使用 addPostFrameCallback 延迟到第一帧后执行，避免在 initState 中使用 context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    // 获取位置
    final locationService = context.read<LocationService>();
    _position = await locationService.getCurrentPosition();

    // 获取天气
    if (_position != null) {
      final weatherService = context.read<WeatherService>();
      _weather = await weatherService.getCurrentWeather(
        _position!.latitude,
        _position!.longitude,
      );

      // 获取潮汐数据
      _tideData = await _tideService.getTideData(
        _position!.latitude,
        _position!.longitude,
      );
    }

    // 获取最近钓点
    final storageService = context.read<StorageService>();
    final spots = await storageService.getAllSpots();
    _recentSpots = spots.take(5).toList();

    setState(() => _isLoading = false);
  }

  /// 打开站点选择器
  Future<void> _openStationPicker() async {
    if (_position == null) return;

    final station = await TideStationPicker.show(
      context,
      latitude: _position!.latitude,
      longitude: _position!.longitude,
      tideService: _tideService,
      currentStation: _tideService.selectedStation,
    );

    if (station != null) {
      _tideService.setSelectedStation(station);
      // 重新加载潮汐数据
      setState(() => _isLoading = true);
      _tideData = await _tideService.getTideData(
        _position!.latitude,
        _position!.longitude,
      );
      setState(() => _isLoading = false);
    }
  }

  Future<void> _takePhoto() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (image != null) {
      _navigateToAnalysis(image.path);
    }
  }

  Future<void> _pickFromGallery() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (image != null) {
      _navigateToAnalysis(image.path);
    }
  }

  void _navigateToAnalysis(String imagePath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnalysisScreen(
          imagePath: imagePath,
          position: _position,
          weather: _weather, // 传递天气信息用于风向分析
        ),
      ),
    ).then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('钓鱼助手'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 天气卡片
                    _buildWeatherCard(),
                    const SizedBox(height: 16),

                    // 潮汐卡片
                    if (_tideData != null) ...[
                      TideCard(
                        tideData: _tideData!,
                        latitude: _position?.latitude,
                        longitude: _position?.longitude,
                        onTap: _openTideDetail,
                        onStationTap: _openStationPicker,
                      ),
                      const SizedBox(height: 16),
                    ] else if (_position != null) ...[
                      _buildNoTideDataCard(),
                      const SizedBox(height: 16),
                    ],

                    // 快速操作
                    _buildQuickActions(),
                    const SizedBox(height: 20),

                    // 最近钓点
                    if (_recentSpots.isNotEmpty) ...[
                      Text(
                        '最近分析',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 12),
                      _buildRecentSpots(),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildWeatherCard() {
    if (_weather == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.location_off, size: 40, color: Colors.grey),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '无法获取位置',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Text('请开启定位权限'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final fishingIndex = _weather!.fishingIndex;
    Color indexColor;
    if (fishingIndex >= 80) {
      indexColor = Colors.green;
    } else if (fishingIndex >= 60) {
      indexColor = Colors.lightGreen;
    } else if (fishingIndex >= 40) {
      indexColor = Colors.orange;
    } else {
      indexColor = Colors.red;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 顶部：温度和钓鱼指数
            Row(
              children: [
                // 天气图标和温度
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _getWeatherIcon(_weather!.condition),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_weather!.temperature.toInt()}°',
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            _weather!.condition,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '体感 ${_weather!.feelsLike.toInt()}°',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // 钓鱼指数
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: indexColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$fishingIndex',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: indexColor,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        '钓鱼指数',
                        style: TextStyle(color: indexColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            // 详细天气信息网格
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.1,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                _buildWeatherItem(
                  Icons.air,
                  '${_weather!.windDirection} ${_weather!.windScaleDesc}',
                  '风力风向',
                  Colors.blue,
                ),
                _buildWeatherItem(
                  Icons.water_drop,
                  '${_weather!.humidity}%',
                  '相对湿度',
                  Colors.cyan,
                ),
                _buildWeatherItem(
                  Icons.speed,
                  '${_weather!.pressure.toInt()}',
                  '气压hPa',
                  Colors.purple,
                ),
                _buildWeatherItem(
                  Icons.umbrella,
                  '${_weather!.precip}mm',
                  '降水量',
                  Colors.indigo,
                ),
                _buildWeatherItem(
                  Icons.visibility,
                  '${_weather!.visibility}km',
                  '能见度',
                  Colors.teal,
                ),
                _buildWeatherItem(
                  Icons.thermostat,
                  '${_weather!.dew.toInt()}°',
                  '露点温度',
                  Colors.orange,
                ),
                _buildWeatherItem(
                  Icons.cloud,
                  '${_weather!.cloud}%',
                  '云量',
                  Colors.blueGrey,
                ),
                _buildWeatherItem(
                  Icons.speed_outlined,
                  '${_weather!.windSpeed}m/s',
                  '风速',
                  Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 钓鱼建议
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: indexColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _weather!.fishingAdvice,
                style: TextStyle(color: indexColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建天气详情项
  Widget _buildWeatherItem(IconData icon, String value, String label, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// 根据天气状况获取图标
  Widget _getWeatherIcon(String condition) {
    IconData icon;
    Color color;

    if (condition.contains('晴')) {
      icon = Icons.wb_sunny;
      color = Colors.orange;
    } else if (condition.contains('云')) {
      icon = Icons.cloud;
      color = Colors.grey;
    } else if (condition.contains('阴')) {
      icon = Icons.cloud;
      color = Colors.blueGrey;
    } else if (condition.contains('雨')) {
      icon = Icons.water_drop;
      color = Colors.blue;
    } else if (condition.contains('雪')) {
      icon = Icons.ac_unit;
      color = Colors.lightBlue;
    } else if (condition.contains('雾') || condition.contains('霾')) {
      icon = Icons.foggy;
      color = Colors.grey;
    } else {
      icon = Icons.wb_cloudy;
      color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 36, color: color),
    );
  }

  /// 无潮汐数据时显示的卡片
  Widget _buildNoTideDataCard() {
    return Card(
      child: InkWell(
        onTap: _openStationPicker,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.waves, color: Colors.blue, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '选择潮汐站点',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '未能自动获取潮汐数据，点击手动选择站点',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: Icons.camera_alt,
            label: '拍照分析',
            color: Theme.of(context).colorScheme.primary,
            onTap: _takePhoto,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ActionButton(
            icon: Icons.photo_library,
            label: '相册选择',
            color: Theme.of(context).colorScheme.secondary,
            onTap: _pickFromGallery,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentSpots() {
    return Column(
      children: _recentSpots.map((spot) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(spot.imagePath),
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[300],
                  child: const Icon(Icons.image),
                ),
              ),
            ),
            title: Text(spot.name),
            subtitle: Text(
              '评分: ${spot.score?.toStringAsFixed(0) ?? '-'}分',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: 导航到钓点详情
            },
          ),
        );
      }).toList(),
    );
  }

  void _openTideDetail() {
    if (_tideData == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TideDetailScreen(
          tideData: _tideData!,
          latitude: _position?.latitude,
          longitude: _position?.longitude,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
