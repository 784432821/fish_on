# Fish On - 智能钓鱼助手

专为钓鱼人设计的智能手机APP，通过定位和环境图像分析，帮助您找到最佳钓点。

## 功能特性

- **天气信息获取**：根据用户位置获取当地天气、温度、风向、风力、气压、潮汐等气候信息
- **智能钓位分析**：结合气候信息和季节，分析应在迎风区、侧风区或背风区垂钓
- **图像标注**：通过拍摄真实环境图像（礁石堆、河道等），智能标注合适的坐钓区域

## 环境要求

- Flutter SDK: ^3.5.4
- Dart SDK: ^3.5.4
- Android Studio / Xcode（用于移动端开发）
- Android SDK（Android 开发）
- CocoaPods（iOS 开发）

## 开发环境配置

### 1. 安装 Flutter

```bash
# 下载 Flutter SDK
git clone https://github.com/flutter/flutter.git -b stable

# 添加到环境变量
export ANDROID_HOME="/home/admin/android-studio"
export PATH="$PATH:/home/admin/flutter/bin:/home/admin/android-studio/bin"

# 验证安装
flutter doctor
```

### 2. 克隆项目

```bash
git clone <repository-url>
cd fish_on
```

### 3. 安装依赖

```bash
flutter pub get
```

## 编译打包

### Android 打包

#### Debug 版本（调试）

```bash
flutter build apk --debug
```

输出路径：`build/app/outputs/flutter-apk/app-debug.apk`

#### Release 版本（发布）

```bash
flutter build apk --release
```

输出路径：`build/app/outputs/flutter-apk/app-release.apk`

#### 分架构打包（减小包体积）

```bash
flutter build apk --split-per-abi
```

输出路径：`build/app/outputs/flutter-apk/` 目录下会生成：
- `app-armeabi-v7a-release.apk`（32位 ARM）
- `app-arm64-v8a-release.apk`（64位 ARM）
- `app-x86_64-release.apk`（x86_64）

#### App Bundle（Google Play 推荐）

```bash
flutter build appbundle --release
```

输出路径：`build/app/outputs/bundle/release/app-release.aab`

### iOS 打包

#### 前置条件
- macOS 系统
- 安装 Xcode
- Apple 开发者账号（发布到 App Store）

#### 安装 iOS 依赖

```bash
cd ios
pod install
cd ..
```

#### Debug 版本

```bash
flutter build ios --debug
```

#### Release 版本

```bash
flutter build ios --release
```

#### 使用 Xcode 打包发布

1. 打开 `ios/Runner.xcworkspace`
2. 选择 `Product` > `Archive`
3. 在 Organizer 中选择 `Distribute App`

## 运行项目

### 运行在模拟器/真机

```bash
# 查看可用设备
flutter devices

# 运行项目
flutter run

# 指定设备运行
flutter run -d <device_id>
```

### 热重载

运行后按 `r` 键进行热重载，按 `R` 键进行热重启。

## 项目结构

```
fish_on/
├── lib/
│   ├── main.dart          # 应用入口
│   ├── app.dart           # 应用配置
│   ├── constants/         # 常量定义
│   ├── models/            # 数据模型
│   ├── screens/           # 页面
│   ├── services/          # 服务层（API、数据库等）
│   ├── utils/             # 工具类
│   └── widgets/           # 自定义组件
├── assets/
│   ├── images/            # 图片资源
│   └── models/            # AI 模型文件
├── android/               # Android 原生代码
├── ios/                   # iOS 原生代码
└── test/                  # 测试文件
```

## 常用命令

```bash
# 清理构建缓存
flutter clean

# 更新依赖
flutter pub get

# 检查项目问题
flutter analyze

# 运行测试
flutter test
```

## 注意事项

1. 首次运行 Android 版本需要配置 `android/local.properties` 文件
2. iOS 打包需要配置签名证书
3. 使用定位功能需要在真机上测试
4. AI 模型文件需要放置在 `assets/models/` 目录下

## License

MIT License
