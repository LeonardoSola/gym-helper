import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repouset/services/native_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('repouset/native'), (
          call,
        ) async {
          calls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('repouset/native'), null);
  });

  test('scheduleRestAlert forwards delay and copy to the native channel', () async {
    await NativeBridge.scheduleRestAlert(
      delay: const Duration(seconds: 25),
      title: 'Descanso acabou',
      body: 'Hora da série 3.',
      channelName: 'Fim do descanso',
    );

    expect(calls, hasLength(1));
    expect(calls.single.method, 'scheduleRestAlert');
    final args = calls.single.arguments as Map;
    expect(args['delayMs'], 25000);
    expect(args['title'], 'Descanso acabou');
    expect(args['body'], 'Hora da série 3.');
    expect(args['channelName'], 'Fim do descanso');
  });

  test('cancelRestAlert invokes the native cancel method', () async {
    await NativeBridge.cancelRestAlert();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'cancelRestAlert');
  });

  test('channel errors are swallowed so Dart callers stay best-effort', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('repouset/native'), (
          call,
        ) async {
          throw PlatformException(code: 'unavailable');
        });

    await expectLater(
      NativeBridge.scheduleRestAlert(
        delay: Duration.zero,
        title: 't',
        body: 'b',
        channelName: 'c',
      ),
      completes,
    );
    await expectLater(NativeBridge.cancelRestAlert(), completes);
  });
}
