/// عنوان السيرفر — بيتبدّل من غير ما نلمس الكود:
/// flutter build apk --dart-define=API_BASE_URL=https://example.com
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://57.129.204.139.sslip.io',
);

/// لينك تحميل التطبيق اللي بيتبعت في زرار الشير.
const String kApkUrl = String.fromEnvironment('APK_URL',
    defaultValue: 'https://57.129.204.139.sslip.io/get');
