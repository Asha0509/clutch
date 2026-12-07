import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Encrypts a backup: PBKDF2-HMAC-SHA256 (100k rounds) → AES-256-GCM.
/// Text form: `clutch-backup-1:` + base64(salt 16 | nonce 12 | ciphertext | mac 16).
const _prefix = 'clutch-backup-1:';
final _aes = AesGcm.with256bits();

Future<SecretKey> _key(String passphrase, List<int> salt) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: 100000,
  bits: 256,
).deriveKeyFromPassword(password: passphrase, nonce: salt);

Future<String> encryptBackup(String json, String passphrase) async {
  // A backup file can be attacked offline, so a short passphrase is no lock.
  if (passphrase.length < 8) {
    throw ArgumentError('Passphrase needs at least 8 characters');
  }
  final rng = Random.secure();
  final salt = List<int>.generate(16, (_) => rng.nextInt(256));
  final box = await _aes.encrypt(
    utf8.encode(json),
    secretKey: await _key(passphrase, salt),
  );
  final bytes = BytesBuilder()
    ..add(salt)
    ..add(box.nonce)
    ..add(box.cipherText)
    ..add(box.mac.bytes);
  return '$_prefix${base64.encode(bytes.toBytes())}';
}

/// Throws [FormatException] on a wrong passphrase or damaged text.
Future<String> decryptBackup(String text, String passphrase) async {
  final t = text.trim();
  if (!t.startsWith(_prefix)) {
    throw const FormatException('Not a Clutch backup');
  }
  final Uint8List b;
  try {
    b = base64.decode(t.substring(_prefix.length));
  } on FormatException {
    throw const FormatException('Damaged backup');
  }
  if (b.length < 16 + 12 + 16) throw const FormatException('Damaged backup');
  final salt = b.sublist(0, 16);
  final box = SecretBox(
    b.sublist(28, b.length - 16),
    nonce: b.sublist(16, 28),
    mac: Mac(b.sublist(b.length - 16)),
  );
  try {
    final clear = await _aes.decrypt(
      box,
      secretKey: await _key(passphrase, salt),
    );
    return utf8.decode(clear);
  } on SecretBoxAuthenticationError {
    throw const FormatException('Wrong passphrase or damaged backup');
  }
}
