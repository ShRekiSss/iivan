import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _expectedLibs = [
  'libmtmd.so',
  'libllama.so',
  'libggml.so',
  'libggml-base.so',
  'libggml-cpu.so',
  'libggml-opencl.so',
  'libOpenCL.so',
  'libomp.so',
  'libc++_shared.so',
];

void main() {
  test('в APK упакованы все нативные библиотеки llama.cpp для arm64 и x86_64', () {
    for (final abi in ['arm64-v8a', 'x86_64']) {
      for (final lib in _expectedLibs) {
        final file = File('android/app/src/main/jniLibs/$abi/$lib');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Отсутствует $abi/$lib — загрузка модели упадёт с dlopen failed',
        );
        expect(file.lengthSync(), greaterThan(0));
      }
    }
  });

  test('манифест объявляет ForegroundService типа dataSync', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:name=".DownloadForegroundService"'));
    expect(manifest, contains('android:foregroundServiceType="dataSync"'));
    expect(manifest, contains('android.permission.FOREGROUND_SERVICE_DATA_SYNC'));
  });

  test('Gradle не вырезает нативные библиотеки', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('"arm64-v8a"'));
    expect(gradle, contains('"x86_64"'));
    expect(gradle, contains('useLegacyPackaging = true'));
    expect(gradle, contains('**/libc++_shared.so'));
  });
}
