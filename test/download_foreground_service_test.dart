import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iivan/services/downloader/foreground_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.iivan.app/download_service');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    DownloadForegroundService.resetForTests();
    DownloadForegroundService.forceAndroidForTests = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() async {
    DownloadForegroundService.resetForTests();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('запускает сервис при первой загрузке и останавливает после последней', () async {
    await DownloadForegroundService.start('Загрузка model.gguf');
    expect(calls, hasLength(1));
    expect(calls.single.method, 'start');
    expect(calls.single.arguments, {'title': 'Загрузка model.gguf'});

    await DownloadForegroundService.stop();
    expect(calls.last.method, 'stop');
  });

  test('при двух параллельных загрузках сервис не останавливается раньше времени', () async {
    await DownloadForegroundService.start('A');
    await DownloadForegroundService.start('B');
    await DownloadForegroundService.stop();
    expect(calls.where((c) => c.method == 'stop'), isEmpty);

    await DownloadForegroundService.stop();
    expect(calls.where((c) => c.method == 'stop'), hasLength(1));
  });

  test('на не-Android платформе не вызывает нативный канал', () async {
    DownloadForegroundService.forceAndroidForTests = false;
    await DownloadForegroundService.start('A');
    await DownloadForegroundService.stop();
    expect(calls, isEmpty);
  });
}
