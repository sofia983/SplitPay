import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gastofacil/services/connectivity_service.dart';

class FakeConnectivityPlatform extends ConnectivityPlatform {
  List<ConnectivityResult> currentResults;

  final StreamController<List<ConnectivityResult>> _controller =
      StreamController<List<ConnectivityResult>>.broadcast(sync: true);

  FakeConnectivityPlatform({
    this.currentResults = const [ConnectivityResult.none],
  });

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return currentResults;
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged {
    return _controller.stream;
  }

  void emit(List<ConnectivityResult> results) {
    currentResults = results;
    _controller.add(results);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  late ConnectivityService service;
  late FakeConnectivityPlatform fakePlatform;
  late ConnectivityPlatform originalPlatform;

  setUp(() {
    originalPlatform = ConnectivityPlatform.instance;

    fakePlatform = FakeConnectivityPlatform();

    ConnectivityPlatform.instance = fakePlatform;

    service = ConnectivityService();
  });

  tearDown(() async {
    ConnectivityPlatform.instance = originalPlatform;
    await fakePlatform.dispose();
  });

  group('ConnectivityService', () {
    test('hasConnection devuelve true cuando hay conexión Wi-Fi', () async {
      fakePlatform.currentResults = [ConnectivityResult.wifi];

      final result = await service.hasConnection();

      expect(result, isTrue);
    });

    test('hasConnection devuelve false cuando no hay conexión', () async {
      fakePlatform.currentResults = [ConnectivityResult.none];

      final result = await service.hasConnection();

      expect(result, isFalse);
    });

    test('connectionChanges notifica correctamente los cambios', () async {
      final expectation = expectLater(
        service.connectionChanges,
        emitsInOrder([true, false]),
      );

      fakePlatform.emit([ConnectivityResult.wifi]);
      fakePlatform.emit([ConnectivityResult.none]);

      await expectation;
    });

    test('hasConnection devuelve true cuando hay conexión móvil', () async {
      fakePlatform.currentResults = [ConnectivityResult.mobile];

      final result = await service.hasConnection();

      expect(result, isTrue);
    });
  });
}
