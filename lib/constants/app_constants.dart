/// 应用常量配置
class AppConstants {
  // 应用名称
  static const String appName = '钓鱼助手';

  // 版本号
  static const String version = '1.0.0';

  // 和风天气API配置 (JWT认证方式)
  // 在控制台 -> 项目管理 -> 凭据管理 中获取以下信息
  static const String qweatherProjectId = '3K85Y3MJKW'; // 项目ID
  static const String qweatherCredentialId = 'C9GYAF3DF8'; // 凭据ID (kid)，创建JWT凭据时生成
  static const String qweatherPrivateKey = 'MC4CAQAwBQYDK2VwBCIEIKXjtBloUTODCUfn3AwzxVMOnx96rkcGJSggX3z71aXR'; // 私钥
  static const String weatherBaseUrl = 'https://pd6yvym2bp.re.qweatherapi.com/v7';
  static const String geoBaseUrl = 'https://pd6yvym2bp.re.qweatherapi.com/geo/v2'; // GEO API

  // 潮汐API配置（与天气API共用凭据）
  static const String tideBaseUrl = 'https://pd6yvym2bp.re.qweatherapi.com/v7';

  // 数据库配置
  static const String dbName = 'fish_on.db';
  static const int dbVersion = 1;

  // AI模型配置
  static const String segmentationModelPath = 'assets/models/deeplabv3.tflite';

  // 图片配置
  static const int maxImageWidth = 1024;
  static const int maxImageHeight = 1024;
  static const int imageQuality = 85;
}

/// 钓点分析规则权重
class AnalysisWeights {
  static const double grassEdge = 0.9;      // 水草边缘
  static const double deepShallowBoundary = 0.85; // 深浅水交界
  static const double obstacleNearby = 0.7; // 障碍物附近
  static const double shadedArea = 0.6;     // 阴凉区域
  static const double slowWaterArea = 0.8;  // 缓流区
}

/// 路由名称
class Routes {
  static const String home = '/';
  static const String camera = '/camera';
  static const String analysis = '/analysis';
  static const String spots = '/spots';
  static const String spotDetail = '/spot-detail';
  static const String settings = '/settings';
  static const String tideDetail = '/tide-detail';
}
