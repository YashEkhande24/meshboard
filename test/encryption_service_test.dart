import 'package:flutter_test/flutter_test.dart';
import 'package:meshboard/services/encryption_service.dart';

void main() {
  group('EncryptionService E2EE Unit Tests', () {
    test('encrypt and decrypt public message with default channel key', () {
      const channel = '#board-a';
      const originalText = 'Public Mesh Message';

      final encrypted = EncryptionService.encrypt(originalText, channel);
      expect(encrypted, isNot(equals(originalText)));

      final decrypted = EncryptionService.decrypt(encrypted, channel);
      expect(decrypted, equals(originalText));
    });

    test('encrypt and decrypt 1-on-1 private Direct Message (DM)', () {
      const authorId = 'node-author-12345';
      const recipientId = 'node-recipient-67890';
      const secretDmText = 'Top Secret 1-on-1 BitChat DM';

      // Encrypt DM for recipient
      final encryptedDm = EncryptionService.encryptDM(secretDmText, authorId, recipientId);
      expect(encryptedDm, isNot(equals(secretDmText)));
      expect(encryptedDm.contains('dm'), isTrue);

      // Recipient decrypts DM successfully
      final decryptedByRecipient = EncryptionService.decryptDM(encryptedDm, recipientId, authorId);
      expect(decryptedByRecipient, equals(secretDmText));

      // Author decrypts DM successfully
      final decryptedByAuthor = EncryptionService.decryptDM(encryptedDm, authorId, recipientId);
      expect(decryptedByAuthor, equals(secretDmText));

      // Eavesdropper node trying to decrypt with wrong peer ID fails
      final decryptedByThirdParty = EncryptionService.decryptDM(encryptedDm, 'node-eavesdropper', recipientId);
      expect(decryptedByThirdParty, contains('[🔒 Private E2EE Direct Message]'));
    });

    test('encrypt and decrypt message with custom board passphrase', () {
      const channel = '#board-z';
      const originalText = 'Private Alpha-Node Transmission';
      const passphrase = 'SuperSecretKey99!';

      final encrypted = EncryptionService.encrypt(originalText, channel, passphrase: passphrase);

      final decrypted = EncryptionService.decrypt(encrypted, channel, passphrase: passphrase);
      expect(decrypted, equals(originalText));

      final wrongDecrypted = EncryptionService.decrypt(encrypted, channel, passphrase: 'WrongPassword');
      expect(wrongDecrypted, contains('[🔒 Encrypted Message - Passphrase Required]'));
    });
  });
}
