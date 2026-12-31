import 'dart:convert';
import 'dart:typed_data';

/// Собирает минимальный валидный заголовок GGUF v2/v3 для юнит-тестов.
Uint8List buildGgufHeader({
  int version = 3,
  Map<String, String> kv = const {},
  int tensorCount = 1,
}) {
  final encoded = kv.entries
      .map((e) => MapEntry(utf8.encode(e.key), utf8.encode(e.value)))
      .toList();
  final total = 24 +
      encoded.fold<int>(
        0,
        (sum, e) => sum + 8 + e.key.length + 4 + 8 + e.value.length,
      );

  final data = ByteData(total);
  var offset = 0;

  void u32(int value) {
    data.setUint32(offset, value, Endian.little);
    offset += 4;
  }

  void u64(int value) {
    data.setUint64(offset, value, Endian.little);
    offset += 8;
  }

  void bytes(List<int> value) {
    data.buffer.asUint8List(data.offsetInBytes + offset).setRange(0, value.length, value);
    offset += value.length;
  }

  u32(0x46554747); // "GGUF"
  u32(version);
  u64(tensorCount);
  u64(encoded.length);

  for (final e in encoded) {
    u64(e.key.length);
    bytes(e.key);
    u32(8); // GGUF_VALUE_TYPE_STRING
    u64(e.value.length);
    bytes(e.value);
  }

  return data.buffer.asUint8List();
}
