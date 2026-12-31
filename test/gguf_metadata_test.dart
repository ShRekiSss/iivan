import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iivan/core/utils/gguf_metadata.dart';
import 'package:iivan/data/models/local_model.dart';

import 'helpers/gguf_header_builder.dart';

void main() {
  final reader = GgufMetadataReader();
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('iivan_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<GgufHeaderInfo> writeAndInspect(
    String name,
    Uint8List? content,
  ) async {
    final path = '${tempDir.path}${Platform.pathSeparator}$name';
    if (content != null) {
      await File(path).writeAsBytes(content);
    }
    return reader.inspectFile(path, fileName: name);
  }

  group('isBaseModelFileName', () {
    test('отсекает LoRA, mmproj, адаптеры и сплиты', () {
      expect(GgufMetadataReader.isBaseModelFileName('model-Q4_K_M.gguf'), isTrue);
      expect(GgufMetadataReader.isBaseModelFileName('Qwen4-LoRA.gguf'), isFalse);
      expect(GgufMetadataReader.isBaseModelFileName('model.mmproj.gguf'), isFalse);
      expect(GgufMetadataReader.isBaseModelFileName('adapter_model.gguf'), isFalse);
      expect(
        GgufMetadataReader.isBaseModelFileName('model-00001-of-00003.gguf'),
        isFalse,
      );
    });
  });

  group('GGUF header validation', () {
    test('полная модель qwen2 проходит валидацию и определяет chatml', () async {
      final info = await writeAndInspect(
        'qwen2.Q4_K_M.gguf',
        buildGgufHeader(
          kv: {
            'general.architecture': 'qwen2',
            'general.type': 'model',
            'tokenizer.chat_template': '{%- for message in messages %}',
          },
        ),
      );
      expect(info.isLoadableModel, isTrue);
      expect(info.validationError, isNull);
      expect(info.architecture, 'qwen2');
      expect(info.detectedTemplate, ChatTemplateType.chatml);
    });

    test('LoRA-адаптер отклоняется', () async {
      final info = await writeAndInspect(
        'Qwen4-35B-A3B-Uncensored-LoRA.gguf',
        buildGgufHeader(
          kv: {
            'general.architecture': 'qwen3moe',
            'general.type': 'adapter',
            'adapter.type': 'LORA',
          },
        ),
      );
      expect(info.isLoadableModel, isFalse);
      expect(info.validationError, contains('LoRA'));
    });

    test('mmproj / clip отклоняется', () async {
      final info = await writeAndInspect(
        'model-mmproj.gguf',
        buildGgufHeader(
          kv: {
            'general.architecture': 'clip',
            'general.type': 'mmproj',
          },
        ),
      );
      expect(info.isLoadableModel, isFalse);
      expect(info.validationError, contains('mmproj'));
    });

    test('неподдерживаемая архитектура отклоняется', () async {
      final info = await writeAndInspect(
        'unknown.gguf',
        buildGgufHeader(kv: {'general.architecture': 'totally_new_arch'}),
      );
      expect(info.isLoadableModel, isFalse);
      expect(info.validationError, contains('totally_new_arch'));
    });

    test('битый файл и отсутствующий файл не проходят', () async {
      final broken = await writeAndInspect('broken.gguf', Uint8List(4));
      expect(broken.isLoadableModel, isFalse);

      final missing = await writeAndInspect('missing.gguf', null);
      expect(missing.isLoadableModel, isFalse);
    });
  });
}
