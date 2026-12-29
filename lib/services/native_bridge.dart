import 'package:flutter/services.dart';

/// A failure reported by the Kotlin layer. [code] is one of the codes in OffsaveException.kt.
class NativeFailure implements Exception {
  const NativeFailure(this.code, [this.detail]);
  final String code;
  final String? detail;

  @override
  String toString() => 'NativeFailure($code, $detail)';
}

/// Thin wrapper over the MethodChannel; the only place that knows its name.
class NativeBridge {
  const NativeBridge();

  static const channel = MethodChannel('com.offsave/native');

  Future<T?> call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      throw NativeFailure(e.code, e.message);
    }
  }

  Future<Map<Object?, Object?>> map(String method, [Map<String, Object?>? arguments]) async =>
      await call<Map<Object?, Object?>>(method, arguments) ?? const {};

  Future<List<Map<Object?, Object?>>> maps(String method, [Map<String, Object?>? arguments]) async =>
      (await call<List<Object?>>(method, arguments) ?? const []).cast<Map<Object?, Object?>>();
}
