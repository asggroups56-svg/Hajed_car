import 'package:car/core/config/app_config.dart';

class Constants {
  static String get baseUrl => AppConfig.baseUrl;
  static String get baseImage => AppConfig.baseImage;

  static const String _liveKey =
      'pk_live_gKW7TJ2jPnmNaZ95myyKb5icw1vSjRgCUWGxa2KP';

  static const String moyasarPublishableKey = String.fromEnvironment(
    'MOYASAR_PUBLISHABLE_KEY',
    defaultValue: _liveKey,
  );

  static bool get isLiveKey => moyasarPublishableKey.startsWith('pk_live_');

  static const bool _backendVerificationEnabled = bool.fromEnvironment(
    'MOYASAR_BACKEND_VERIFIED',
    defaultValue: true,
  );

  static bool get isPaymentReady => isLiveKey
      ? _backendVerificationEnabled
      : !const bool.fromEnvironment('dart.vm.product');

  static const String applePayMerchantId = 'merchant.com.Hajed.car';
}
