import 'package:flutter/material.dart';
import '../models/tide.dart';

/// 潮汐信息卡片（用于首页和分析结果页面）
class TideCard extends StatelessWidget {
  final TideData tideData;
  final double? latitude;
  final double? longitude;
  final bool showDetailButton;
  final VoidCallback? onTap;
  final VoidCallback? onStationTap;

  const TideCard({
    super.key,
    required this.tideData,
    this.latitude,
    this.longitude,
    this.showDetailButton = true,
    this.onTap,
    this.onStationTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = tideData.getCurrentStatus();
    final currentHeight = tideData.getCurrentHeight();
    final statusInfo = _getStatusInfo(status);

    return Card(
      child: InkWell(
        onTap: showDetailButton ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.waves, size: 20, color: statusInfo.color),
                  const SizedBox(width: 8),
                  Text(
                    '潮汐',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(width: 8),
                  // 站点名称（可点击切换）
                  if (onStationTap != null)
                    InkWell(
                      onTap: onStationTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tideData.stationName,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.edit_location_alt, size: 14, color: Colors.grey[600]),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      tideData.stationName,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const Spacer(),
                  if (showDetailButton)
                    Icon(Icons.chevron_right, color: Colors.grey[400]),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  // 当前状态
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusInfo.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusInfo.icon, size: 16, color: statusInfo.color),
                        const SizedBox(width: 4),
                        Text(
                          status.name,
                          style: TextStyle(
                            color: statusInfo.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // 当前潮位
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${currentHeight.toStringAsFixed(2)}米',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          tideData.getTimeToNextTide(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // 今日高低潮时刻
              Wrap(
                spacing: 8,
                children: tideData.tidePoints.take(4).map((point) {
                  final isPast = point.time.isBefore(DateTime.now());
                  return Text(
                    '${point.type.name}${point.formattedTime}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isPast ? Colors.grey : statusInfo.color,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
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

/// 简洁版潮汐状态显示（用于分析条件卡片）
class TideStatusChip extends StatelessWidget {
  final TideData tideData;

  const TideStatusChip({super.key, required this.tideData});

  @override
  Widget build(BuildContext context) {
    final status = tideData.getCurrentStatus();
    final statusInfo = _getStatusInfo(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusInfo.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusInfo.icon, size: 14, color: statusInfo.color),
          const SizedBox(width: 4),
          Text(
            status.name,
            style: TextStyle(
              fontSize: 12,
              color: statusInfo.color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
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
