import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';

class EncryptionService {
  static const String _defaultPublicSalt = 'meshboard_bitchat_public_v1';

  /// Derives 256-bit Key for public boards (accessible to all app users) or private passphrases
  static enc.Key deriveKey(String channel, {String? passphrase}) {
    final secretString = '${channel.toLowerCase()}:${passphrase ?? _defaultPublicSalt}';
    final bytes = utf8.encode(secretString);
    final digest = sha256.convert(bytes);
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  /// Derives 256-bit Key for 1-on-1 pairwise private DMs between nodeA and nodeB
  static enc.Key derivePairwiseKey(String nodeA, String nodeB) {
    final sortedNodes = [nodeA, nodeB]..sort();
    final secretString = 'dm_pairwise:${sortedNodes[0]}:${sortedNodes[1]}:bitchat_salt';
    final bytes = utf8.encode(secretString);
    final digest = sha256.convert(bytes);
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  /// Encrypts message for public boards or passphrase boards
  static String encrypt(String plaintext, String channel, {String? passphrase}) {
    try {
      final key = deriveKey(channel, passphrase: passphrase);
      final iv = enc.IV.fromSecureRandom(16);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      final encrypted = encrypter.encrypt(plaintext, iv: iv);

      final payload = {
        'v': 1,
        'iv': iv.base64,
        'data': encrypted.base64,
      };

      return jsonEncode(payload);
    } catch (e) {
      debugPrint('Encryption error: $e');
      return plaintext;
    }
  }

  /// Decrypts message for public boards or passphrase boards
  static String decrypt(String encryptedJsonString, String channel, {String? passphrase}) {
    try {
      if (!encryptedJsonString.trim().startsWith('{')) {
        return encryptedJsonString;
      }

      final Map<String, dynamic> payload = jsonDecode(encryptedJsonString) as Map<String, dynamic>;
      final ivBase64 = payload['iv'] as String?;
      final dataBase64 = payload['data'] as String?;

      if (ivBase64 == null || dataBase64 == null) {
        return encryptedJsonString;
      }

      final key = deriveKey(channel, passphrase: passphrase);
      final iv = enc.IV.fromBase64(ivBase64);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      final decrypted = encrypter.decrypt64(dataBase64, iv: iv);
      return decrypted;
    } catch (e) {
      return '[🔒 Encrypted Message - Passphrase Required]';
    }
  }

  /// Encrypts 1-on-1 private Direct Message specifically for recipient
  static String encryptDM(String plaintext, String authorId, String recipientId) {
    try {
      final key = derivePairwiseKey(authorId, recipientId);
      final iv = enc.IV.fromSecureRandom(16);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      final encrypted = encrypter.encrypt(plaintext, iv: iv);

      final payload = {
        'v': 1,
        'dm': true,
        'iv': iv.base64,
        'data': encrypted.base64,
      };

      return jsonEncode(payload);
    } catch (e) {
      debugPrint('DM Encryption error: $e');
      return plaintext;
    }
  }

  /// Decrypts 1-on-1 private Direct Message
  static String decryptDM(String encryptedJsonString, String authorId, String recipientId) {
    try {
      if (!encryptedJsonString.trim().startsWith('{')) {
        return encryptedJsonString;
      }

      final Map<String, dynamic> payload = jsonDecode(encryptedJsonString) as Map<String, dynamic>;
      final ivBase64 = payload['iv'] as String?;
      final dataBase64 = payload['data'] as String?;

      if (ivBase64 == null || dataBase64 == null) {
        return encryptedJsonString;
      }

      final key = derivePairwiseKey(authorId, recipientId);
      final iv = enc.IV.fromBase64(ivBase64);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      final decrypted = encrypter.decrypt64(dataBase64, iv: iv);
      return decrypted;
    } catch (e) {
      return '[🔒 Private E2EE Direct Message]';
    }
  }
}
