import 'package:flutter_test/flutter_test.dart';
import 'package:romanillos/backend/ids.dart';

List<int> bytes(String uuid) {
  final hex = uuid.replaceAll('-', '');
  return [
    for (var i = 0; i < 32; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
}

void main() {
  // The vectors of the server's tests (`crates/common/src/prefixed_id.rs`),
  // made with Python's shortuuid.
  const fromPython = {
    '00000000-0000-0000-0000-000000000000': '2222222222222222222222',
    '00000000-0000-0000-0000-000000000001': '2222222222222222222223',
    '01901234-5678-7fff-bfff-ffffffffffff': '2HrQ9WaW2S6iTBo7PNA8o9',
    '0190f5a0-0000-7000-8000-000000000000': '2HtQUwPKVvfDfZquL3oTVM',
    '3b1f8b40-222c-4a6e-b77e-779d5a94e21c': 'CXc85b4rqinB7s5J52TRYb',
    'ffffffff-ffff-ffff-ffff-ffffffffffff': 'oZEq7ovRbLq6UnGMPwc8B5',
  };

  test('a UUID is written as Python shortuuid writes it', () {
    for (final MapEntry(:key, :value) in fromPython.entries) {
      expect(shortUuid(bytes(key)), value, reason: key);
    }
  });

  test('a UUID v7 starts with its milliseconds', () {
    final uuid = uuidV7(
      now: DateTime.fromMillisecondsSinceEpoch(0x0190f5a01234),
    );
    expect(uuid.sublist(0, 6), [0x01, 0x90, 0xf5, 0xa0, 0x12, 0x34]);
    expect(uuid[6] >> 4, 7);
    expect(uuid[8] >> 6, 2);
  });

  test('a comment id is new each time and fits the contract', () {
    final ids = {for (var i = 0; i < 100; i++) newCommentId()};
    expect(ids, hasLength(100));
    for (final id in ids) {
      expect(id, matches(RegExp(r'^cmt_[2-9A-HJ-NP-Za-km-z]{22}$')));
    }
  });
}
