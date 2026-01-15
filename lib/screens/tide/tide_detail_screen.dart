import 'dart:math';
import 'package:flutter/material.dart';
import '../../models/tide.dart';
import '../../services/tide_service.dart';
import '../../widgets/tide_station_picker.dart';

/// 潮汐详情页面
class TideDetailScreen extends StatefulWidget {
  final TideData tideData;
  final double? latitude;
  final double? longitude;

  const TideDetailScreen({
    super.key,
    required this.tideData,
    this.latitude,
    this.longitude,
  });

  @override
  State<TideDetailScreen> createState() => _TideDetailScreenState();
}

class _TideDetailScreenState extends State<TideDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TideService _tideService = TideService();
  late TideData _currentTideData;
  List<TideData> _forecast = [];
  bool _isLoadingForecast = false;
  bool _isLoadingTide = false;

  @override
  void initState() {
    super.initState();
    _currentTideData = widget.tideData;
    _tabController = TabController(length: 2, vsync: this);
    _loadForecast();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadForecast() async {
    if (widget.latitude == null || widget.longitude == null) return;

    setState(() => _isLoadingForecast = true);

    final forecast = await _tideService.getTideForecast(
      widget.latitude!,
      widget.longitude!,
      days: 3,
    );

    setState(() {
      _forecast = forecast;
      _isLoadingForecast = false;
    });
  }

  /// 打开站点选择器
  Future<void> _openStationPicker() async {
    if (widget.latitude == null || widget.longitude == null) return;

    final station = await TideStationPicker.show(
      context,
      latitude: widget.latitude!,
      longitude: widget.longitude!,
      tideService: _tideService,
      currentStation: _tideService.selectedStation,
    );

    if (station != null) {
      _tideService.setSelectedStation(station);
      // 重新加载潮汐数据
      setState(() => _isLoadingTide = true);
      final newTideData = await _tideService.getTideData(
        widget.latitude!,
        widget.longitude!,
      );
      if (newTideData != null && mounted) {
        setState(() {
          _currentTideData = newTideData;
          _isLoadingTide = false;
        });
        // 重新加载预报
        _loadForecast();
      } else {
        setState(() => _isLoadingTide = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('潮汐详情'),
            Text(
              _currentTideData.stationName,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          // 切换站点按钮
          if (widget.latitude != null && widget.longitude != null)
            IconButton(
              icon: const Icon(Icons.edit_location_alt),
              tooltip: '切换站点',
              onPressed: _isLoadingTide ? null : _openStationPicker,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '今日潮汐'),
            Tab(text: '潮汐预报'),
          ],
        ),
      ),
      body: _isLoadingTide
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTodayTab(),
                _buildForecastTab(),
              ],
            ),
    );
  }

  /// 今日潮汐Tab
  Widget _buildTodayTab() {
    final tideData = _currentTideData;
    final analysis = _tideService.analyzeTideForFishing(tideData);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 当前状态卡片
          _buildCurrentStatusCard(tideData, analysis),
          const SizedBox(height: 16),

          // 潮汐曲线图
          _buildTideCurveCard(tideData),
          const SizedBox(height: 16),

          // 高低潮时刻表
          _buildTideTableCard(tideData),
          const SizedBox(height: 16),

          // 钓鱼建议
          _buildFishingTipsCard(analysis),
        ],
      ),
    );
  }

  /// 当前潮汐状态卡片
  Widget _buildCurrentStatusCard(TideData tideData, TideFishingAnalysis analysis) {
    final status = tideData.getCurrentStatus();
    final currentHeight = tideData.getCurrentHeight();
    final statusInfo = _getStatusInfo(status);

    return Card(
      color: statusInfo.color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusInfo.color.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusInfo.icon, color: statusInfo.color, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '当前${status.name}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: statusInfo.color,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        status.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                // 钓鱼评分
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _getScoreColor(analysis.score),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${analysis.score}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        '钓鱼指数',
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoItem(
                  '当前潮位',
                  '${currentHeight.toStringAsFixed(2)}米',
                  Icons.height,
                ),
                _buildInfoItem(
                  '今日最高',
                  '${tideData.maxHeight.toStringAsFixed(2)}米',
                  Icons.arrow_upward,
                ),
                _buildInfoItem(
                  '今日最低',
                  '${tideData.minHeight.toStringAsFixed(2)}米',
                  Icons.arrow_downward,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tideData.getTimeToNextTide(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: statusInfo.color,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  /// 潮汐曲线图卡片
  Widget _buildTideCurveCard(TideData tideData) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '潮汐曲线',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: CustomPaint(
                size: const Size(double.infinity, 200),
                painter: TideCurvePainter(
                  hourlyData: tideData.hourlyData,
                  tidePoints: tideData.tidePoints,
                  maxHeight: tideData.maxHeight,
                  minHeight: tideData.minHeight,
                  currentTime: DateTime.now(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // 时间刻度
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(5, (i) {
                final hour = i * 6;
                return Text(
                  '${hour.toString().padLeft(2, '0')}:00',
                  style: Theme.of(context).textTheme.bodySmall,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// 高低潮时刻表卡片
  Widget _buildTideTableCard(TideData tideData) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '高低潮时刻表',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  tideData.stationName,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...tideData.tidePoints.map((point) => _buildTidePointRow(point)),
          ],
        ),
      ),
    );
  }

  Widget _buildTidePointRow(TidePoint point) {
    final isHigh = point.type == TideType.high;
    final isPast = point.time.isBefore(DateTime.now());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 60,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isHigh
                  ? Colors.blue.withOpacity(isPast ? 0.3 : 0.8)
                  : Colors.orange.withOpacity(isPast ? 0.3 : 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              point.type.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isPast ? Colors.grey : Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Icon(
            isHigh ? Icons.arrow_upward : Icons.arrow_downward,
            color: isPast ? Colors.grey : (isHigh ? Colors.blue : Colors.orange),
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            point.formattedTime,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isPast ? Colors.grey : null,
            ),
          ),
          const Spacer(),
          Text(
            '${point.height.toStringAsFixed(2)}米',
            style: TextStyle(
              fontSize: 16,
              color: isPast ? Colors.grey : null,
            ),
          ),
          if (isPast)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Text('已过', style: TextStyle(color: Colors.grey)),
            ),
        ],
      ),
    );
  }

  /// 钓鱼建议卡片
  Widget _buildFishingTipsCard(TideFishingAnalysis analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tips_and_updates, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  '钓鱼建议',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                analysis.recommendation,
                style: const TextStyle(fontSize: 15),
              ),
            ),
            const SizedBox(height: 12),
            ...analysis.tips.map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle, size: 18, color: Colors.green),
                      const SizedBox(width: 8),
                      Expanded(child: Text(tip)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  /// 潮汐预报Tab
  Widget _buildForecastTab() {
    if (_isLoadingForecast) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_forecast.isEmpty) {
      return const Center(child: Text('暂无预报数据'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _forecast.length,
      itemBuilder: (context, index) {
        final data = _forecast[index];
        return _buildForecastDayCard(data);
      },
    );
  }

  Widget _buildForecastDayCard(TideData data) {
    final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final weekday = weekdays[data.date.weekday - 1];
    final isToday = data.date.day == DateTime.now().day;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${data.date.month}月${data.date.day}日 $weekday',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (isToday)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      '今天',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: data.tidePoints.map((point) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: point.type == TideType.high
                        ? Colors.blue.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${point.type.name} ${point.formattedTime}',
                    style: TextStyle(
                      color: point.type == TideType.high ? Colors.blue : Colors.orange,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(
              '潮差: ${(data.maxHeight - data.minHeight).toStringAsFixed(2)}米',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.lightGreen;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  _StatusInfo _getStatusInfo(TideStatus status) {
    switch (status) {
      case TideStatus.rising:
        return _StatusInfo(Colors.blue, Icons.trending_up);
      case TideStatus.falling:
        return _StatusInfo(Colors.orange, Icons.trending_down);
      case TideStatus.highTide:
        return _StatusInfo(Colors.green, Icons.waves);
      case TideStatus.lowTide:
        return _StatusInfo(Colors.brown, Icons.water);
      case TideStatus.slack:
        return _StatusInfo(Colors.grey, Icons.horizontal_rule);
    }
  }
}

class _StatusInfo {
  final Color color;
  final IconData icon;

  _StatusInfo(this.color, this.icon);
}

/// 潮汐曲线绘制器
class TideCurvePainter extends CustomPainter {
  final List<TideHourData> hourlyData;
  final List<TidePoint> tidePoints;
  final double maxHeight;
  final double minHeight;
  final DateTime currentTime;

  TideCurvePainter({
    required this.hourlyData,
    required this.tidePoints,
    required this.maxHeight,
    required this.minHeight,
    required this.currentTime,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (hourlyData.isEmpty) return;

    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.blue.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final heightRange = maxHeight - minHeight;
    final padding = 20.0;
    final drawWidth = size.width - padding * 2;
    final drawHeight = size.height - padding * 2;

    // 绘制曲线
    for (int i = 0; i < hourlyData.length; i++) {
      final data = hourlyData[i];
      final x = padding + (data.time.hour / 24) * drawWidth;
      final y = padding + (1 - (data.height - minHeight) / heightRange) * drawHeight;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height - padding);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    // 填充区域
    fillPath.lineTo(size.width - padding, size.height - padding);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // 绘制曲线
    canvas.drawPath(path, paint);

    // 绘制高低潮点
    for (final point in tidePoints) {
      final x = padding + (point.time.hour + point.time.minute / 60) / 24 * drawWidth;
      final y = padding + (1 - (point.height - minHeight) / heightRange) * drawHeight;

      final pointPaint = Paint()
        ..color = point.type == TideType.high ? Colors.blue : Colors.orange
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x, y), 6, pointPaint);
      canvas.drawCircle(
          Offset(x, y),
          6,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }

    // 绘制当前时间线
    final currentX =
        padding + (currentTime.hour + currentTime.minute / 60) / 24 * drawWidth;
    final linePaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(currentX, padding),
      Offset(currentX, size.height - padding),
      linePaint,
    );

    // 当前时间标记
    final trianglePath = Path()
      ..moveTo(currentX - 6, padding - 5)
      ..lineTo(currentX + 6, padding - 5)
      ..lineTo(currentX, padding + 3)
      ..close();
    canvas.drawPath(trianglePath, Paint()..color = Colors.red);
  }

  @override
  bool shouldRepaint(covariant TideCurvePainter oldDelegate) {
    return oldDelegate.currentTime.minute != currentTime.minute;
  }
}
