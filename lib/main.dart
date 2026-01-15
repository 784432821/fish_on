import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'services/storage_service.dart';
import 'services/location_service.dart';
import 'services/weather_service.dart';
import 'services/tide_service.dart';
import 'services/ai_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化服务
  final storageService = StorageService();
  final locationService = LocationService();
  final weatherService = WeatherService();
  final tideService = TideService();
  final aiService = AIService();

  await aiService.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storageService),
        Provider<LocationService>.value(value: locationService),
        Provider<WeatherService>.value(value: weatherService),
        Provider<TideService>.value(value: tideService),
        Provider<AIService>.value(value: aiService),
      ],
      child: const FishOnApp(),
    ),
  );
}
