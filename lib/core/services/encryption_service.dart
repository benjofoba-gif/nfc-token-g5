import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thrown when an NFC/QR payload cannot be decrypted or its signature fails,
/// indicating the token was not created by this app or was tampered with.
class TokenDecryptionException implements Exception {
  /// User-facing message.
  final String message;
  const TokenDecryptionException(this.message);
  @override
  String toString() => message;
}

/// Handles AES-256-CBC encryption of token payloads plus HMAC-SHA256 integrity
/// signing. Keys are generated once and stored in [FlutterSecureStorage].
class EncryptionService {
  EncryptionService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _aesKeyKey = 'token_aes_key';
  static const String _hmacKeyKey = 'token_hmac_key';

  enc.Encrypter? _encrypter;
  enc.Key? _aesKey;
  List<int>? _hmacKey;

  /// Ensures AES + HMAC keys exist (generating them on first launch) and
  /// caches the configured [enc.Encrypter] in memory.
  Future<void> init() async {
    _aesKey = enc.Key.fromBase64(await _getOrCreateKey(_aesKeyKey, 32));
    _hmacKey = base64Decode(await _getOrCreateKey(_hmacKeyKey, 32));
    _encrypter = enc.Encrypter(
      enc.AES(_aesKey!, mode: enc.AESMode.cbc, padding: 'PKCS7'),
    );
  }

  Future<String> _getOrCreateKey(String storageKey, int bytes) async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null) return existing;
    final key = enc.Key.fromSecureRandom(bytes).base64;
    await _storage.write(key: storageKey, value: key);
    return key;
  }

  /// Encrypts an arbitrary JSON-serialisable [payload] map.
  ///
  /// The output is a Base64 string of `{iv, data, sig}` where `sig` is an
  /// HMAC-SHA256 over `iv:data` so the receiver can detect tampering.
  String encryptPayload(Map<String, dynamic> payload) {
    _assertInit();
    final iv = enc.IV.fromSecureRandom(16);
    final plaintext = jsonEncode(payload);
    final encrypted = _encrypter!.encrypt(plaintext, iv: iv);

    final ivB64 = iv.base64;
    final dataB64 = encrypted.base64;
    final signature = _sign('$ivB64:$dataB64');

    final envelope = <String, String>{
      'v': '1',
      'iv': ivB64,
      'data': dataB64,
      'sig': signature,
    };
    return base64Encode(utf8.encode(jsonEncode(envelope)));
  }

  /// Reverses [encryptPayload], verifying the HMAC signature first.
  ///
  /// Throws [TokenDecryptionException] when the envelope is malformed, the
  /// signature is invalid, or AES decryption fails.
  Map<String, dynamic> decryptPayload(String base64Envelope) {
    _assertInit();
    Map<String, dynamic> envelope;
    try {
      envelope = jsonDecode(utf8.decode(base64Decode(base64Envelope)))
          as Map<String, dynamic>;
    } catch (_) {
      throw const TokenDecryptionException(
          'This token was not created by NFC Token App');
    }

    final ivB64 = envelope['iv'] as String?;
    final dataB64 = envelope['data'] as String?;
    final sig = envelope['sig'] as String?;
    if (ivB64 == null || dataB64 == null || sig == null) {
      throw const TokenDecryptionException(
          'This token was not created by NFC Token App');
    }

    if (!_verify('$ivB64:$dataB64', sig)) {
      throw const TokenDecryptionException(
          'Token integrity check failed — it may have been tampered with');
    }

    try {
      final decrypted = _encrypter!.decrypt(
        enc.Encrypted.fromBase64(dataB64),
        iv: enc.IV.fromBase64(ivB64),
      );
      return jsonDecode(decrypted) as Map<String, dynamic>;
    } catch (_) {
      throw const TokenDecryptionException(
          'This token was not created by NFC Token App');
    }
  }

  /// Computes a SHA-256 hash of [input] (used for PIN hashing).
  static String sha256Hash(String input) =>
      sha256.convert(utf8.encode(input)).toString();

  String _sign(String input) {
    final hmac = Hmac(sha256, _hmacKey!);
    return hmac.convert(utf8.encode(input)).toString();
  }

  bool _verify(String input, String signature) {
    final expected = _sign(input);
    if (expected.length != signature.length) return false;
    // Constant-time comparison.
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ signature.codeUnitAt(i);
    }
    return diff == 0;
  }

  void _assertInit() {
    if (_encrypter == null) {
      throw StateError('EncryptionService.init() must be called first');
    }
  }
}
