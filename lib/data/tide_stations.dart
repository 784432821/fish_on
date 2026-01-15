/// 中国沿海潮汐站点数据
/// 数据来源：和风天气POI数据 + 国家海洋信息中心
class TideStationData {
  /// 站点ID (和风天气POI ID)
  final String id;

  /// 站点名称
  final String name;

  /// 经度
  final double longitude;

  /// 纬度
  final double latitude;

  /// 所属省份/地区
  final String region;

  const TideStationData({
    required this.id,
    required this.name,
    required this.longitude,
    required this.latitude,
    required this.region,
  });
}

/// 中国沿海主要潮汐站点列表
/// 覆盖渤海、黄海、东海、南海主要港口
const List<TideStationData> chinaCoastalTideStations = [
  // 辽宁省
  TideStationData(id: 'P66981', name: '大连', longitude: 121.62, latitude: 38.92, region: '辽宁'),
  TideStationData(id: 'P66982', name: '营口', longitude: 122.23, latitude: 40.67, region: '辽宁'),
  TideStationData(id: 'P66983', name: '丹东', longitude: 124.38, latitude: 40.13, region: '辽宁'),
  TideStationData(id: 'P66984', name: '锦州', longitude: 121.13, latitude: 41.10, region: '辽宁'),
  TideStationData(id: 'P66985', name: '葫芦岛', longitude: 120.85, latitude: 40.72, region: '辽宁'),

  // 河北省
  TideStationData(id: 'P66986', name: '秦皇岛', longitude: 119.60, latitude: 39.93, region: '河北'),
  TideStationData(id: 'P66987', name: '唐山港', longitude: 118.50, latitude: 39.22, region: '河北'),
  TideStationData(id: 'P66988', name: '黄骅港', longitude: 117.85, latitude: 38.37, region: '河北'),

  // 天津
  TideStationData(id: 'P66989', name: '天津港', longitude: 117.72, latitude: 38.98, region: '天津'),

  // 山东省
  TideStationData(id: 'P2951', name: '青岛', longitude: 120.38, latitude: 36.07, region: '山东'),
  TideStationData(id: 'P66990', name: '烟台', longitude: 121.40, latitude: 37.53, region: '山东'),
  TideStationData(id: 'P66991', name: '威海', longitude: 122.12, latitude: 37.50, region: '山东'),
  TideStationData(id: 'P66992', name: '日照', longitude: 119.53, latitude: 35.42, region: '山东'),
  TideStationData(id: 'P66993', name: '潍坊港', longitude: 119.17, latitude: 37.07, region: '山东'),
  TideStationData(id: 'P66994', name: '东营港', longitude: 118.67, latitude: 37.45, region: '山东'),
  TideStationData(id: 'P66995', name: '龙口', longitude: 120.48, latitude: 37.65, region: '山东'),
  TideStationData(id: 'P66996', name: '蓬莱', longitude: 120.75, latitude: 37.82, region: '山东'),

  // 江苏省
  TideStationData(id: 'P66997', name: '连云港', longitude: 119.22, latitude: 34.60, region: '江苏'),
  TideStationData(id: 'P66998', name: '南通', longitude: 121.05, latitude: 32.08, region: '江苏'),
  TideStationData(id: 'P66999', name: '盐城', longitude: 120.15, latitude: 33.35, region: '江苏'),

  // 上海
  TideStationData(id: 'P67000', name: '上海吴淞', longitude: 121.50, latitude: 31.40, region: '上海'),
  TideStationData(id: 'P67001', name: '洋山港', longitude: 121.87, latitude: 30.63, region: '上海'),

  // 浙江省
  TideStationData(id: 'P67002', name: '宁波', longitude: 121.55, latitude: 29.87, region: '浙江'),
  TideStationData(id: 'P67003', name: '舟山', longitude: 122.10, latitude: 30.00, region: '浙江'),
  TideStationData(id: 'P67004', name: '温州', longitude: 120.65, latitude: 28.00, region: '浙江'),
  TideStationData(id: 'P67005', name: '台州', longitude: 121.43, latitude: 28.68, region: '浙江'),
  TideStationData(id: 'P67006', name: '嘉兴港', longitude: 121.02, latitude: 30.53, region: '浙江'),

  // 福建省
  TideStationData(id: 'P67007', name: '厦门', longitude: 118.08, latitude: 24.48, region: '福建'),
  TideStationData(id: 'P67008', name: '福州', longitude: 119.30, latitude: 26.08, region: '福建'),
  TideStationData(id: 'P67009', name: '泉州', longitude: 118.68, latitude: 24.90, region: '福建'),
  TideStationData(id: 'P67010', name: '漳州', longitude: 117.65, latitude: 24.52, region: '福建'),
  TideStationData(id: 'P67011', name: '宁德', longitude: 119.52, latitude: 26.67, region: '福建'),
  TideStationData(id: 'P67012', name: '莆田', longitude: 119.00, latitude: 25.43, region: '福建'),

  // 广东省
  TideStationData(id: 'P67013', name: '深圳', longitude: 114.27, latitude: 22.52, region: '广东'),
  TideStationData(id: 'P67014', name: '广州', longitude: 113.50, latitude: 23.10, region: '广东'),
  TideStationData(id: 'P67015', name: '珠海', longitude: 113.57, latitude: 22.27, region: '广东'),
  TideStationData(id: 'P67016', name: '汕头', longitude: 116.68, latitude: 23.35, region: '广东'),
  TideStationData(id: 'P67017', name: '湛江', longitude: 110.40, latitude: 21.27, region: '广东'),
  TideStationData(id: 'P67018', name: '惠州', longitude: 114.42, latitude: 22.80, region: '广东'),
  TideStationData(id: 'P67019', name: '东莞', longitude: 113.75, latitude: 23.05, region: '广东'),
  TideStationData(id: 'P67020', name: '中山', longitude: 113.38, latitude: 22.52, region: '广东'),
  TideStationData(id: 'P67021', name: '江门', longitude: 113.08, latitude: 22.58, region: '广东'),
  TideStationData(id: 'P67022', name: '茂名', longitude: 110.92, latitude: 21.67, region: '广东'),
  TideStationData(id: 'P67023', name: '阳江', longitude: 111.98, latitude: 21.87, region: '广东'),
  TideStationData(id: 'P67024', name: '潮州', longitude: 116.63, latitude: 23.67, region: '广东'),
  TideStationData(id: 'P67025', name: '揭阳', longitude: 116.37, latitude: 23.55, region: '广东'),

  // 广西
  TideStationData(id: 'P67026', name: '北海', longitude: 109.12, latitude: 21.48, region: '广西'),
  TideStationData(id: 'P67027', name: '防城港', longitude: 108.35, latitude: 21.77, region: '广西'),
  TideStationData(id: 'P67028', name: '钦州', longitude: 108.62, latitude: 21.97, region: '广西'),

  // 海南省
  TideStationData(id: 'P67029', name: '海口', longitude: 110.33, latitude: 20.05, region: '海南'),
  TideStationData(id: 'P67030', name: '三亚', longitude: 109.50, latitude: 18.25, region: '海南'),
  TideStationData(id: 'P67031', name: '文昌', longitude: 110.80, latitude: 19.55, region: '海南'),
  TideStationData(id: 'P67032', name: '琼海', longitude: 110.47, latitude: 19.25, region: '海南'),
  TideStationData(id: 'P67033', name: '儋州', longitude: 109.58, latitude: 19.52, region: '海南'),

  // 香港、澳门
  TideStationData(id: 'P67034', name: '香港', longitude: 114.17, latitude: 22.28, region: '香港'),
  TideStationData(id: 'P67035', name: '澳门', longitude: 113.55, latitude: 22.20, region: '澳门'),

  // 台湾
  TideStationData(id: 'P67036', name: '基隆', longitude: 121.73, latitude: 25.13, region: '台湾'),
  TideStationData(id: 'P67037', name: '高雄', longitude: 120.30, latitude: 22.62, region: '台湾'),
  TideStationData(id: 'P67038', name: '台中', longitude: 120.52, latitude: 24.27, region: '台湾'),
  TideStationData(id: 'P67039', name: '花莲', longitude: 121.60, latitude: 23.98, region: '台湾'),
];
