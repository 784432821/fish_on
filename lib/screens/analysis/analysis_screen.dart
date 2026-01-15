import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../services/ai_service.dart';
import '../../services/storage_service.dart';
import '../../services/location_service.dart';
import '../../services/weather_service.dart';
import '../../services/tide_service.dart';
import '../../services/wind_analysis_service.dart';
import '../../models/analysis_result.dart';
import '../../models/spot.dart';
import '../../models/weather.dart';
import '../../models/tide.dart';
import '../../widgets/tide_card.dart';
import '../tide/tide_detail_screen.dart';

/// 分析结果页面
class AnalysisScreen extends StatefulWidget {
  final String imagePath;
  final Position? position;
  final Weather? weather; // 天气信息

  const AnalysisScreen({
    super.key,
    required this.imagePath,
    this.position,
    this.weather,
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  AnalysisResult? _result;
  bool _isAnalyzing = true;
  String? _error;
  String? _address;
  Weather? _weather;
  TideData? _tideData;

  @override
  void initState() {
    super.initState();
    _weather = widget.weather;
    // 使用 addPostFrameCallback 延迟到第一帧后执行，避免在 initState 中使用 context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _analyze();
    });
  }

  Future<void> _analyze() async {
    try {
      // 获取地址
      if (widget.position != null) {
        final locationService = context.read<LocationService>();
        _address = await locationService.getAddressFromCoordinates(
          widget.position!.latitude,
          widget.position!.longitude,
        );
      }

      // 如果没有传入天气信息，尝试获取
      if (_weather == null && widget.position != null) {
        final weatherService = context.read<WeatherService>();
        _weather = await weatherService.getCurrentWeather(
          widget.position!.latitude,
          widget.position!.longitude,
        );
      }

      // 获取潮汐数据
      if (widget.position != null) {
        final tideService = TideService();
        _tideData = await tideService.getTideData(
          widget.position!.latitude,
          widget.position!.longitude,
        );
      }

      // AI分析（结合天气、风向和潮汐）
      final aiService = context.read<AIService>();
      final result = await aiService.analyzeImage(
        widget.imagePath,
        weather: _weather,
        latitude: widget.position?.latitude,
        tideData: _tideData,
      );

      setState(() {
        _result = result;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _saveSpot() async {
    if (_result == null) return;

    final nameController = TextEditingController(
      text: _address ?? '钓点 ${DateTime.now().toString().substring(0, 10)}',
    );
    final notesController = TextEditingController();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('保存钓点'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '钓点名称',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (shouldSave != true) return;

    final spot = Spot(
      id: const Uuid().v4(),
      name: nameController.text,
      latitude: widget.position?.latitude ?? 0,
      longitude: widget.position?.longitude ?? 0,
      imagePath: widget.imagePath,
      analysisImagePath: _result!.processedImagePath,
      notes: notesController.text.isEmpty ? null : notesController.text,
      score: _result!.overallScore,
      recommendations: _result!.recommendations,
      createdAt: DateTime.now(),
    );

    final storageService = context.read<StorageService>();
    await storageService.insertSpot(spot);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('钓点已保存')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('分析结果'),
        actions: [
          if (_result != null)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveSpot,
              tooltip: '保存钓点',
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isAnalyzing) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              '正在分析钓点...',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text('AI正在识别水域特征'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('分析失败', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                setState(() {
                  _isAnalyzing = true;
                  _error = null;
                });
                _analyze();
              },
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 分析后的图片
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.file(
              File(_result!.processedImagePath),
              fit: BoxFit.cover,
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 总分
                _buildScoreCard(),
                const SizedBox(height: 16),

                // 分析条件展示卡片
                _buildAnalysisConditionsCard(),
                const SizedBox(height: 16),

                // 风向分析卡片
                if (_result!.windAnalysis != null) ...[
                  _buildWindAnalysisCard(),
                  const SizedBox(height: 16),
                ],

                // 潮汐信息卡片
                if (_tideData != null) ...[
                  TideCard(
                    tideData: _tideData!,
                    latitude: widget.position?.latitude,
                    longitude: widget.position?.longitude,
                    onTap: _openTideDetail,
                  ),
                  const SizedBox(height: 16),
                ],

                // 天气信息卡片
                if (_weather != null) ...[
                  _buildWeatherInfoCard(),
                  const SizedBox(height: 16),
                ],

                // 推荐钓位
                Text(
                  '推荐钓位',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                ..._result!.fishingPoints.map(_buildPointCard),

                const SizedBox(height: 16),

                // 建议
                Text(
                  '钓鱼建议',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                ..._result!.recommendations.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle,
                            size: 20, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(child: Text(r)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 风向分析卡片
  Widget _buildWindAnalysisCard() {
    final windAnalysis = _result!.windAnalysis!;
    final zone = windAnalysis.recommendedZone;

    Color zoneColor;
    IconData zoneIcon;
    switch (zone) {
      case FishingZoneType.upwind:
        zoneColor = Colors.blue;
        zoneIcon = Icons.air;
        break;
      case FishingZoneType.downwind:
        zoneColor = Colors.green;
        zoneIcon = Icons.shield;
        break;
      case FishingZoneType.crosswind:
        zoneColor = Colors.orange;
        zoneIcon = Icons.swap_horiz;
        break;
    }

    return Card(
      color: zoneColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(zoneIcon, color: zoneColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '推荐${zone.name}垂钓',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: zoneColor,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        '置信度 ${windAnalysis.confidence}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                // 风向指示
                if (_weather != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.navigation,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          _weather!.windDirection,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              windAnalysis.reason,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            // 区域评分对比
            _buildZoneScoreBar(windAnalysis.zoneScores),
          ],
        ),
      ),
    );
  }

  /// 区域评分条
  Widget _buildZoneScoreBar(Map<FishingZoneType, int> scores) {
    return Row(
      children: [
        _buildScoreChip('迎风', scores[FishingZoneType.upwind] ?? 0, Colors.blue),
        const SizedBox(width: 8),
        _buildScoreChip('侧风', scores[FishingZoneType.crosswind] ?? 0, Colors.orange),
        const SizedBox(width: 8),
        _buildScoreChip('背风', scores[FishingZoneType.downwind] ?? 0, Colors.green),
      ],
    );
  }

  Widget _buildScoreChip(String label, int score, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: color),
            ),
            Text(
              '$score',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 天气信息卡片
  Widget _buildWeatherInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildWeatherItem(
              Icons.thermostat,
              '${_weather!.temperature.toInt()}°C',
              '温度',
            ),
            _buildWeatherItem(
              Icons.air,
              '${_weather!.windSpeed}m/s',
              _weather!.windScaleDesc,
            ),
            _buildWeatherItem(
              Icons.speed,
              '${_weather!.pressure.toInt()}',
              '气压hPa',
            ),
            _buildWeatherItem(
              Icons.water_drop,
              '${_weather!.humidity}%',
              '湿度',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  /// 分析条件展示卡片
  Widget _buildAnalysisConditionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '分析条件',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                // 季节
                _buildConditionItem(
                  icon: Icons.calendar_today,
                  label: '季节',
                  value: _weather?.season.name ?? '未知',
                  color: Colors.green,
                ),
                // 风向
                _buildConditionItem(
                  icon: Icons.navigation,
                  label: '风向',
                  value: _weather?.windDirection ?? '未知',
                  color: Colors.blue,
                ),
                // 风力
                _buildConditionItem(
                  icon: Icons.air,
                  label: '风力',
                  value: _weather?.windScaleDesc ?? '未知',
                  color: Colors.cyan,
                ),
                // 气压
                _buildConditionItem(
                  icon: Icons.speed,
                  label: '气压',
                  value: '${_weather?.pressure.toInt() ?? 0}hPa',
                  color: Colors.purple,
                ),
                // 温度
                _buildConditionItem(
                  icon: Icons.thermostat,
                  label: '温度',
                  value: '${_weather?.temperature.toInt() ?? 0}°C',
                  color: Colors.orange,
                ),
                // 潮汐状态
                if (_tideData != null)
                  _buildConditionItem(
                    icon: Icons.waves,
                    label: '潮汐',
                    value: _tideData!.getCurrentStatus().name,
                    color: Colors.teal,
                    onTap: _openTideDetail,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  void _openTideDetail() {
    if (_tideData == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TideDetailScreen(
          tideData: _tideData!,
          latitude: widget.position?.latitude,
          longitude: widget.position?.longitude,
        ),
      ),
    );
  }

  Widget _buildScoreCard() {
    final score = _result!.overallScore;
    Color scoreColor;
    String rating;

    if (score >= 80) {
      scoreColor = Colors.green;
      rating = '极佳钓点';
    } else if (score >= 60) {
      scoreColor = Colors.lightGreen;
      rating = '优质钓点';
    } else if (score >= 40) {
      scoreColor = Colors.orange;
      rating = '一般钓点';
    } else {
      scoreColor = Colors.red;
      rating = '不推荐';
    }

    return Card(
      color: scoreColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 8,
              backgroundColor: Colors.grey[300],
              color: scoreColor,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${score.toStringAsFixed(0)}分',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: scoreColor,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    rating,
                    style: TextStyle(color: scoreColor),
                  ),
                ],
              ),
            ),
            if (_address != null)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(Icons.location_on, size: 20),
                    Text(
                      _address!,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPointCard(FishingPoint point) {
    Color pointColor;
    if (point.score >= 0.8) {
      pointColor = Colors.red;
    } else if (point.score >= 0.6) {
      pointColor = Colors.orange;
    } else {
      pointColor = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: pointColor.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.place,
            color: pointColor,
          ),
        ),
        title: Text(point.type.displayName),
        subtitle: Text(point.reason),
        trailing: Text(
          '${(point.score * 100).toStringAsFixed(0)}%',
          style: TextStyle(
            color: pointColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
