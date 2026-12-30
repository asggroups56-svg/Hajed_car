import 'dart:convert';

import 'package:car/core/cache/hive/hive_methods.dart';
import 'package:car/core/network/cert_setup.dart';
import 'package:car/core/network/contants.dart';
import 'package:car/core/network/end_points.dart';
import 'package:car/core/routes/app_routers_import.dart';
import 'package:car/core/routes/routes_name.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class AppInterceptors extends Interceptor {
  AppInterceptors();
  static bool isInternet = true;
  // Prevents infinite loop if the refresh request itself returns 401
  bool _isRefreshing = false;
  static bool _isSuspendedDialogShowing = false;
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

    // Detect closed/suspended user on any authenticated API response.
    if (!isTokenRequest && !HiveMethods.isGuest()) {
      final suspendedMsg = _extractSuspendedMessage(err.response?.data);
      if (suspendedMsg != null) {
        showSuspendedDialogAndLogout(suspendedMsg);
        return super.onError(err, handler);
      }
    }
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
        final suspendedMsg = refreshError is DioException
            ? _extractSuspendedMessage(refreshError.response?.data)
            : null;
        if (suspendedMsg != null) {
          showSuspendedDialogAndLogout(suspendedMsg);
        } else {
          _forceLogout();
        }
      } finally {
        _isRefreshing = false;
      }
    }

    super.onError(err, handler);
  }

  void _forceLogout() {
    HiveMethods.deleteToken();
    HiveMethods.deleteRefreshToken();
    HiveMethods.clearSavedCredentials();
    if (HiveMethods.isGuest()) {
      return;
    }
    AppRouters.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      RoutesName.loginScreen,
      (route) => false,
    );
  }

  String? _extractSuspendedMessage(dynamic rawData) {
    if (rawData == null) return null;
    dynamic data = rawData;
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        return null;
      }
    }
    if (data is! Map) return null;

    final error = (data['error'] ?? data['Code'] ?? data['code'])
            ?.toString()
            .trim()
            .toLowerCase() ??
        '';
    final description = (data['error_description'] ??
            data['Message'] ??
            data['message'])
            ?.toString()
            .trim() ??
        '';
    final lowerDesc = description.toLowerCase();

    final isSuspended =
        error == 'erroruser' ||
        error == 'account_locked' ||
        error == 'user_locked' ||
        error == 'account_suspended' ||
        error == 'blocked' ||
        lowerDesc.contains('مغلق') ||
        lowerDesc.contains('إغلاق') ||
        lowerDesc.contains('معلق') ||
        lowerDesc.contains('إيقاف') ||
        lowerDesc.contains('suspended') ||
        lowerDesc.contains('locked') ||
        lowerDesc.contains('blocked');

    if (!isSuspended) return null;
    return description.isNotEmpty
        ? description
        : 'تم إيقاف أو تعليق حسابك، يرجى التواصل مع الإدارة.';
  }

  static void showSuspendedDialogAndLogout(String message) {
    if (HiveMethods.isGuest() || _isSuspendedDialogShowing) return;
    final ctx = AppRouters.navigatorKey.currentContext;
    if (ctx == null) {
      HiveMethods.deleteToken();
      HiveMethods.deleteRefreshToken();
      HiveMethods.clearSavedCredentials();
      AppRouters.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        RoutesName.loginScreen,
        (route) => false,
      );
      return;
    }

    _isSuspendedDialogShowing = true;
    HiveMethods.deleteToken();
    HiveMethods.deleteRefreshToken();
    HiveMethods.clearSavedCredentials();

    final isAr = HiveMethods.getLang() != 'en';
    showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.block_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'تم إغلاق الحساب' : 'Account Locked',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
        ),
      ),
    ).whenComplete(() => _isSuspendedDialogShowing = false);

    Future.delayed(const Duration(seconds: 3), () {
      _isSuspendedDialogShowing = false;
      final nav = AppRouters.navigatorKey.currentState;
      if (nav == null) return;
      if (nav.canPop()) {
        nav.pop();
      }
      nav.pushNamedAndRemoveUntil(
        RoutesName.loginScreen,
        (route) => false,
      );
    });
  }
}
