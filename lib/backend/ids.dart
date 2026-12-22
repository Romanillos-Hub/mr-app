import 'dart:math';

/// The alphabet of the Python `shortuuid` package, which the API uses.
const _alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/// What 128 bits need in base 57.
const _length = 22;

/// The 16 bytes of a UUID as `shortuuid` writes them: most significant digit
/// first, padded on the left.
String shortUuid(List<int> bytes) {
  assert(bytes.length == 16);
  var number = bytes.fold(
    BigInt.zero,
    (number, byte) => (number << 8) | BigInt.from(byte),
  );
  final base = BigInt.from(_alphabet.length);
  final letters = List.filled(_length, _alphabet[0]);
  for (var i = _length - 1; i >= 0; i--) {
    letters[i] = _alphabet[(number % base).toInt()];
    number ~/= base;
  }
  return letters.join();
}

/// The bytes of a new UUID version 7: 48 bits of Unix milliseconds, then
/// random bits.
List<int> uuidV7({DateTime? now, Random? random}) {
  final source = random ?? Random.secure();
  var millis = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final bytes = List.generate(16, (_) => source.nextInt(256));
  // Divisions, not shifts: on the web, shifts cut the number to 32 bits.
  for (var i = 5; i >= 0; i--) {
    bytes[i] = millis % 256;
    millis ~/= 256;
  }
  bytes[6] = 0x70 | (bytes[6] & 0x0f);
  bytes[8] = 0x80 | (bytes[8] & 0x3f);
  return bytes;
}

/// The id of a new comment. The client chooses it, so that sending the same
/// one twice creates one comment.
String newCommentId() => 'cmt_${shortUuid(uuidV7())}';
