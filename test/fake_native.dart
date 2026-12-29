import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offsave/services/native_bridge.dart';

/// Stands in for the Kotlin layer. It checks Dart behaviour only, not Android's.
class FakeNative {
  FakeNative() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      NativeBridge.channel,
      _handle,
    );
  }

  bool setupDone = true;
  String activeSource = 'personal';
  final statuses = <String, List<Map<String, Object>>>{'personal': [], 'business': []};
  final listErrors = <String, String>{};
  final saveErrors = <String, String>{};
  final saved = <Map<String, Object>>[];
  String? pickError;
  final calls = <String>[];

  static Map<String, Object> file(String name, {int size = 1000, int modified = 0}) => {
    'uri': 'content://test/$name',
    'name': name,
    'mimeType': name.endsWith('.mp4') ? 'video/mp4' : 'image/jpeg',
    'size': size,
    'modified': modified,
  };

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call.method);
    final args = (call.arguments as Map?) ?? const {};
    final source = args['source'] as String?;
    switch (call.method) {
      case 'getSettings':
        return {'activeSource': activeSource, 'setupDone': setupDone};
      case 'appVersion':
        return '1.0.0';
      case 'setSetupDone':
        setupDone = true;
        return null;
      case 'setActiveSource':
        activeSource = source!;
        return null;
      case 'sourceInfo':
        final ok = !listErrors.containsKey(source);
        return {'installed': true, 'configured': ok, 'permitted': ok, 'folder': null};
      case 'pickFolder':
        if (pickError case final code?) throw PlatformException(code: code);
        listErrors.remove(source);
        return true;
      case 'listStatuses':
        if (listErrors[source] case final code?) throw PlatformException(code: code);
        return statuses[source];
      case 'listSaved':
        return saved;
      case 'storageInfo':
        return {'free': 500, 'total': 1000};
      case 'saveMedia':
        final name = args['name'] as String;
        if (saveErrors[name] case final code?) throw PlatformException(code: code);
        if (saved.any((f) => f['name'] == name)) return {'uri': 'x', 'duplicate': true};
        saved.add({...file(name), 'uri': 'content://saved/$name'});
        return {'uri': 'content://saved/$name', 'duplicate': false};
      case 'deleteSaved':
        final before = saved.length;
        saved.removeWhere((f) => f['uri'] == args['uri']);
        return saved.length < before;
      case 'readMetadata':
        return {'width': 10, 'height': 20, 'durationMs': 65000};
      case 'readImage':
        return _pixel;
    }
    return null;
  }

  static final Uint8List _pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}
