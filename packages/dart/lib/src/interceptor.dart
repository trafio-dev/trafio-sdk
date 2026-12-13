import 'package:dio/dio.dart';

import 'config.dart';
import 'rewrite.dart';
import 'transport.dart';

/// Dio interceptor: rewrites absolute http(s) URIs when the gateway is up.
///
/// A plain [Interceptor], not [QueuedInterceptor]: requests are independent,
/// and queueing them would serialise all app traffic behind the reachability
/// probe.
class TrafioInterceptor extends Interceptor {
  TrafioInterceptor({
    required this.config,
    required this.probe,
  });

  final TrafioConfig config;
  final GatewayProbe probe;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!config.enabled) {
      handler.next(options);
      return;
    }

    final original = options.uri.toString();
    if (!_shouldRewrite(original)) {
      handler.next(options);
      return;
    }

    final reachable = await probe.isReachable();
    if (!reachable) {
      if (config.failOpen) {
        handler.next(options);
        return;
      }
      handler.reject(
        DioException(
          requestOptions: options,
          error: 'Trafio gateway unreachable at ${config.host}:${config.port}',
          type: DioExceptionType.connectionError,
        ),
      );
      return;
    }

    final gatewayUrl = rewriteToGateway(
      original,
      host: config.host,
      port: config.port,
    );
    // Absolute URL replaces baseUrl in Dio.
    options.path = gatewayUrl;
    options.queryParameters.clear();

    _applyDeviceHeaders(options);
    handler.next(options);
  }

  bool _shouldRewrite(String url) {
    if (isGatewayUrl(url, host: config.host, port: config.port)) {
      return false;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return false;
    }
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  void _applyDeviceHeaders(RequestOptions options) {
    final device = config.device;
    if (device == null) return;
    if (device.deviceId != null) {
      options.headers['X-Trafio-Device-Id'] = device.deviceId;
    }
    if (device.deviceName != null) {
      options.headers['X-Trafio-Device-Name'] = device.deviceName;
    }
    if (device.os != null) {
      options.headers['X-Trafio-Os'] = device.os;
    }
    if (device.appVersion != null) {
      options.headers['X-Trafio-App-Version'] = device.appVersion;
    }
  }
}
