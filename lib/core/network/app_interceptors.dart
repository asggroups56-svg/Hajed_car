import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/network/cert_setup.dart';
import 'package:car/core/network/contants.dart';
import 'package:car/core/network/end_points.dart';
import 'package:car/core/routes/app_routers_import.dart';
import 'package:car/core/routes/routes_name.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class AppInterceptors extends Interceptor {
  AppInterceptors();
  static bool isInternet = true;
  // Prevents infinite loop if the refresh request itself returns 401
  bool _isRefreshing = false;
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    isInternet = true;
    if (options.extra['allowUnauthorized'] == true) {
      options.validateStatus = (status) => status != null && (status < 400 || status == 401);
    }
    if (options.data is FormData) {
      options.contentType = Headers.multipartFormDataContentType;
      options.headers.remove(Headers.contentTypeHeader);
      options.headers.remove('Content-Type');
      options.headers.remove('content-type');
    } else {
      options.headers['Content-Type'] = 'application/x-www-form-urlencoded';
    }
    final lang = HiveMethods.getLang();
    options.headers['lang'] = lang == 'en' ? 'en-GB' : lang;
    final token = HiveMethods.getToken();
    if (token != null && options.extra['skipAuth'] != true) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    super.onRequest(options, handler);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // ===== Debug logging: shows the real underlying error =====
    debugPrint('🌐 URL: ${err.requestOptions.uri}');
    debugPrint('🌐 type: ${err.type}');
    debugPrint('🌐 error: ${err.error}');
    debugPrint('🌐 error runtimeType: ${err.error.runtimeType}');
    debugPrint('🌐 message: ${err.message}');
    // ==========================================================

    final statusCode = err.response?.statusCode;

    // Only handle 401 (Unauthorized / token expired)
    // Skip if already refreshing or if the failed request itself is the login/token endpoint
    final isTokenRequest = err.requestOptions.path.contains(EndPoints.login);
    if (statusCode == 401 && !_isRefreshing && !isTokenRequest) {
      final refreshToken = HiveMethods.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        debugPrint(
          '⚠️ [TokenRefresh] 401 received but NO refresh_token is saved in Hive. User needs to login again.',
        );
        _forceLogout();
        return super.onError(err, handler);
      }

      _isRefreshing = true;
      debugPrint(
        '🔄 [TokenRefresh] 401 received. Attempting to refresh token using stored refresh_token...',
      );

      try {
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: err.requestOptions.baseUrl.isNotEmpty
                ? err.requestOptions.baseUrl
                : Constants.baseUrl,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          ),
        );

        await setupCert(refreshDio);

        final refreshResponse = await refreshDio.post(
          EndPoints.refreshToken,
          data: {
            'grant_type': 'refresh_token',
            'refresh_token': refreshToken,
            'client_type': 'mobile',
          },
          options: Options(contentType: 'application/x-www-form-urlencoded'),
        );

        debugPrint(
          '✅ [TokenRefresh] Refresh API response: ${refreshResponse.statusCode} - ${refreshResponse.data}',
        );

        final newAccessToken = refreshResponse.data['access_token']?.toString() ?? '';
        final newRefreshToken = refreshResponse.data['refresh_token']?.toString() ?? '';

        if (newAccessToken.isNotEmpty) {
          // Update tokens in Hive
          HiveMethods.updateToken(newAccessToken);
          if (newRefreshToken.isNotEmpty) {
            HiveMethods.updateRefreshToken(newRefreshToken);
          }
          debugPrint('🔑 [TokenRefresh] Tokens updated successfully in Hive.');

          // Retry the original request with the new access token
          final retryOptions = err.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';

          final retryResponse = await refreshDio.fetch(retryOptions);
          _isRefreshing = false;
          debugPrint('🚀 [TokenRefresh] Original request retried and resolved successfully.');
          return handler.resolve(retryResponse);
        } else {
          debugPrint('❌ [TokenRefresh] Failed: access_token was empty in refresh response.');
          _forceLogout();
        }
      } catch (refreshError) {
        debugPrint('❌ [TokenRefresh] Exception during refresh token: $refreshError');
        _forceLogout();
      } finally {
        _isRefreshing = false;
      }
    }

    super.onError(err, handler);
  }

  void _forceLogout() {
    HiveMethods.deleteToken();
    HiveMethods.deleteRefreshToken();
    if (HiveMethods.isGuest()) {
      return;
    }
    AppRouters.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      RoutesName.loginScreen,
      (route) => false,
    );
  }
}
