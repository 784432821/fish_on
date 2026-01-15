import 'dart:convert';
import 'dart:typed_data';
import 'package:ed25519_edwards/ed25519_edwards.dart' as ed;

/// 和风天气JWT认证工具类
///
/// 官方文档: https://dev.qweather.com/docs/authentication/jwt/
///
/// JWT格式:
/// - Header: {"alg": "EdDSA", "kid": "凭据ID"}
/// - Payload: {"sub": "项目ID", "iat": 签发时间, "exp": 过期时间}
/// - Signature: Ed25519签名
class QWeatherAuth {
  /// 生成JWT Token
  ///
  /// [credentialId] 凭据ID (kid)，在控制台创建JWT凭据时生成
  /// [projectId] 项目ID (sub)
  /// [privateKeyBase64] Base64编码的Ed25519私钥（PKCS8格式）
  /// [expireSeconds] Token有效期，默认900秒（15分钟），最大86400秒（24小时）
  static String generateJwt(
    String credentialId,
    String projectId,
    String privateKeyBase64, {
    int expireSeconds = 900,
  }) {
    // JWT Header (包含kid)
    final headerMap = {
      'alg': 'EdDSA',
      'kid': credentialId,
    };
    final header = _base64UrlEncode(json.encode(headerMap));

    // JWT Payload
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final payloadMap = {
      'sub': projectId,
      'iat': now - 30, // 提前30秒，避免时钟偏差
      'exp': now + expireSeconds,
    };
    final payload = _base64UrlEncode(json.encode(payloadMap));

    // 签名
    final signatureInput = '$header.$payload';
    final messageBytes = Uint8List.fromList(utf8.encode(signatureInput));

    // 解析私钥并签名
    final privateKey = _parsePrivateKey(privateKeyBase64);
    final signatureBytes = ed.sign(privateKey, messageBytes);

    // ed25519签名是64字节
    final signature = signatureBytes.length > 64
        ? signatureBytes.sublist(0, 64)
        : signatureBytes;
    final signatureBase64 = _base64UrlEncodeBytes(signature);

    final token = '$header.$payload.$signatureBase64';
    print('JWT生成成功 - kid: $credentialId, sub: $projectId');
    return token;
  }

  /// 解析PKCS8格式的Ed25519私钥
  static ed.PrivateKey _parsePrivateKey(String base64Key) {
    final keyBytes = base64.decode(base64Key);

    // PKCS8格式的Ed25519私钥结构 (48字节):
    // 30 2e          - SEQUENCE, 46 bytes
    //   02 01 00     - INTEGER 0 (version)
    //   30 05        - SEQUENCE, 5 bytes
    //     06 03 2b 65 70  - OID 1.3.101.112 (Ed25519)
    //   04 22        - OCTET STRING, 34 bytes
    //     04 20      - OCTET STRING, 32 bytes
    //       [32 bytes seed]

    if (keyBytes.length == 48) {
      // 标准PKCS8格式
      final seed = Uint8List.fromList(keyBytes.sublist(16, 48));
      return ed.newKeyFromSeed(seed);
    } else if (keyBytes.length == 32) {
      // 纯私钥种子
      return ed.newKeyFromSeed(Uint8List.fromList(keyBytes));
    } else if (keyBytes.length == 64) {
      // 完整私钥（种子+公钥）
      final seed = Uint8List.fromList(keyBytes.sublist(0, 32));
      return ed.newKeyFromSeed(seed);
    }

    throw ArgumentError('无效的Ed25519私钥格式，长度: ${keyBytes.length}');
  }

  /// Base64Url编码字符串 (不带padding)
  static String _base64UrlEncode(String input) {
    return _base64UrlEncodeBytes(utf8.encode(input));
  }

  /// Base64Url编码字节 (不带padding)
  static String _base64UrlEncodeBytes(List<int> bytes) {
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
