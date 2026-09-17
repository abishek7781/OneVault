import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// AES-256-GCM encryption for sensitive document fields and attached files.
///
/// Deliberately pure-Dart (no native SQLite/crypto library swap) so it
/// builds the same way on all five target platforms. See DECISIONS.md for
/// why this was chosen over full-database encryption (e.g. SQLCipher).
class CryptoService {
  CryptoService._();
  static final CryptoService instance = CryptoService._();

  static const _keyStorageKey = 'veyra.db_encryption_key';
  static const _secureStorage = FlutterSecureStorage();
  static final _algorithm = AesGcm.with256bits();

  SecretKey? _cachedKey;

  Future<SecretKey> _key() async {
    final cached = _cachedKey;
    if (cached != null) return cached;

    final stored = await _secureStorage.read(key: _keyStorageKey);
    if (stored != null) {
      final key = SecretKey(base64Decode(stored));
      _cachedKey = key;
      return key;
    }

    final newKey = await _algorithm.newSecretKey();
    final bytes = await newKey.extractBytes();
    await _secureStorage.write(key: _keyStorageKey, value: base64Encode(bytes));
    _cachedKey = newKey;
    return newKey;
  }

  /// Encrypts [plaintext], returning a base64 string safe to store as TEXT.
  Future<String> encryptText(String plaintext) async {
    final bytes = await _encryptBytes(utf8.encode(plaintext));
    return base64Encode(bytes);
  }

  /// Inverse of [encryptText].
  Future<String> decryptText(String encoded) async {
    final bytes = await _decryptBytes(base64Decode(encoded));
    return utf8.decode(bytes);
  }

  /// Encrypts the bytes of [source] and writes the ciphertext to [dest].
  Future<void> encryptFile(File source, File dest) async {
    final plainBytes = await source.readAsBytes();
    final cipherBytes = await _encryptBytes(plainBytes);
    await dest.writeAsBytes(cipherBytes);
  }

  /// Decrypts a file previously written by [encryptFile].
  Future<Uint8List> decryptFileBytes(File source) async {
    final cipherBytes = await source.readAsBytes();
    return _decryptBytes(cipherBytes);
  }

  /// The raw bytes of the data-encryption key currently in use. Only meant
  /// for wrapping into a backup (see [wrapKeyWithPassphrase]) — never
  /// export this unwrapped.
  Future<Uint8List> exportRawKeyBytes() async {
    return Uint8List.fromList(await (await _key()).extractBytes());
  }

  /// Overwrites the stored data-encryption key (used when restoring a
  /// backup, so previously-encrypted fields/files decrypt correctly again).
  Future<void> importRawKeyBytes(Uint8List bytes) async {
    await _secureStorage.write(key: _keyStorageKey, value: base64Encode(bytes));
    _cachedKey = SecretKey(bytes);
  }

  /// Encrypts [keyBytes] under a key derived from [passphrase], so it's
  /// safe to store alongside a backup. Returns a small JSON-serializable map.
  Future<Map<String, String>> wrapKeyWithPassphrase(
    Uint8List keyBytes,
    String passphrase,
  ) async {
    final salt = _randomBytes(16);
    final derivedKey = await _deriveKeyFromPassphrase(passphrase, salt);
    final box = await _algorithm.encrypt(keyBytes, secretKey: derivedKey);
    return {
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'ciphertext': base64Encode(box.cipherText),
    };
  }

  /// Inverse of [wrapKeyWithPassphrase]. Throws if [passphrase] is wrong.
  Future<Uint8List> unwrapKeyWithPassphrase(
    Map<String, dynamic> wrapped,
    String passphrase,
  ) async {
    final salt = base64Decode(wrapped['salt'] as String);
    final derivedKey = await _deriveKeyFromPassphrase(passphrase, salt);
    final box = SecretBox(
      base64Decode(wrapped['ciphertext'] as String),
      nonce: base64Decode(wrapped['nonce'] as String),
      mac: Mac(base64Decode(wrapped['mac'] as String)),
    );
    final bytes = await _algorithm.decrypt(box, secretKey: derivedKey);
    return Uint8List.fromList(bytes);
  }

  Future<SecretKey> _deriveKeyFromPassphrase(
    String passphrase,
    List<int> salt,
  ) {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 200000,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(password: passphrase, nonce: salt);
  }

  Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  Future<Uint8List> _encryptBytes(List<int> plainBytes) async {
    final key = await _key();
    final box = await _algorithm.encrypt(plainBytes, secretKey: key);
    // nonce + ciphertext + mac, concatenated so decryption only needs one blob.
    return Uint8List.fromList([
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  Future<Uint8List> _decryptBytes(Uint8List combined) async {
    final key = await _key();
    const nonceLength = 12;
    const macLength = 16;
    final nonce = combined.sublist(0, nonceLength);
    final mac = combined.sublist(combined.length - macLength);
    final cipherText = combined.sublist(
      nonceLength,
      combined.length - macLength,
    );

    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(mac));
    final plainBytes = await _algorithm.decrypt(box, secretKey: key);
    return Uint8List.fromList(plainBytes);
  }
}
