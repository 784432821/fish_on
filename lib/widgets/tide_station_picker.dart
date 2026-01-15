import 'package:flutter/material.dart';
import '../services/tide_service.dart';

/// 潮汐站点选择器
/// 显示所有可用的潮汐站点，按距离排序，支持搜索
class TideStationPicker extends StatefulWidget {
  final double latitude;
  final double longitude;
  final TideService tideService;
  final TideStation? currentStation;

  const TideStationPicker({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.tideService,
    this.currentStation,
  });

  /// 显示站点选择对话框
  static Future<TideStation?> show(
    BuildContext context, {
    required double latitude,
    required double longitude,
    required TideService tideService,
    TideStation? currentStation,
  }) {
    return showModalBottomSheet<TideStation>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TideStationPicker(
        latitude: latitude,
        longitude: longitude,
        tideService: tideService,
        currentStation: currentStation,
      ),
    );
  }

  @override
  State<TideStationPicker> createState() => _TideStationPickerState();
}

class _TideStationPickerState extends State<TideStationPicker> {
  List<TideStation> _stations = [];
  List<TideStation> _filteredStations = [];
  bool _isLoading = true;
  String _searchQuery = '';
  int _loadProgress = 0;
  int _loadTotal = 0;
  String? _error;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStations() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final stations = await widget.tideService.getAllTideStations(
        widget.latitude,
        widget.longitude,
        onProgress: (current, total) {
          if (mounted) {
            setState(() {
              _loadProgress = current;
              _loadTotal = total;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _stations = stations;
          _filteredStations = stations;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '加载站点失败: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _filterStations(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredStations = _stations;
      } else {
        _filteredStations = _stations.where((station) {
          return station.name.contains(query) ||
              (station.city?.contains(query) ?? false);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _buildHeader(),
          _buildSearchBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.waves, color: Colors.blue),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '选择潮汐站点',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: '搜索站点名称或城市...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _filterStations('');
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onChanged: _filterStations,
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return _buildLoadingView();
    }

    if (_error != null) {
      return _buildErrorView();
    }

    if (_filteredStations.isEmpty) {
      return _buildEmptyView();
    }

    return _buildStationList();
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            '正在搜索潮汐站点...',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          if (_loadTotal > 0) ...[
            const SizedBox(height: 8),
            Text(
              '($_loadProgress/$_loadTotal)',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                value: _loadProgress / _loadTotal,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadStations,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? '暂无可用的潮汐站点' : '未找到匹配的站点',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildStationList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _filteredStations.length,
      itemBuilder: (context, index) {
        final station = _filteredStations[index];
        final isSelected = widget.currentStation?.id == station.id;

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isSelected ? Colors.blue : Colors.blue.shade50,
            child: Icon(
              Icons.location_on,
              color: isSelected ? Colors.white : Colors.blue,
            ),
          ),
          title: Text(
            station.name,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          subtitle: Text(
            '${station.city ?? "未知"} · 距离 ${station.distance.toStringAsFixed(1)} km',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          trailing: isSelected
              ? const Icon(Icons.check_circle, color: Colors.blue)
              : const Icon(Icons.chevron_right),
          selected: isSelected,
          onTap: () {
            Navigator.pop(context, station);
          },
        );
      },
    );
  }
}
