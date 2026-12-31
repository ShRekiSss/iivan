import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iivan/core/constants/app_constants.dart';
import 'package:iivan/core/utils/memory_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AppConstants.memoryChannel);
  late Directory tempDir;
  int totalRam = 2000000000;
  int availableRam = 1500000000;
  bool lowMemory = false;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('iivan_ram_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getMemoryInfo') {
        return {
          'totalRamBytes': totalRam,
          'availableRamBytes': availableRam,
          'lowMemory': lowMemory,
        };
      }
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('безопасная модель проходит проверку', () async {
    final model = File('${tempDir.path}/small.gguf')..writeAsBytesSync(Uint8List(1024));
    final result = await MemoryGuard().checkBeforeModelLoad(
      modelPath: model.path,
      nCtx: 1024,
    );
    expect(result.isSafe, isTrue);
    expect(result.warningMessage, isNull);
    expect(result.memoryInfo.totalRamBytes, totalRam);
  });

  test('модель выше порога 65% RAM отклоняется с предупреждением', () async {
    totalRam = 1000000;
    availableRam = 800000;
    final model = File('${tempDir.path}/big.gguf')
      ..writeAsBytesSync(Uint8List(700000));
    final result = await MemoryGuard().checkBeforeModelLoad(
      modelPath: model.path,
      nCtx: 1024,
    );
    expect(result.isSafe, isFalse);
    expect(result.warningMessage, contains('65%'));
  });
}
