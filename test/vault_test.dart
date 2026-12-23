import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'scan_test.dart' show sample;

void main() {
  final grid = sample('test data');
  final decoded = decodeGrid(grid);
  final entry = CardData(
    SymbolData(renderGrid(grid), decoded.$1, decoded.$2),
    'Test',
    'Other',
    0,
  );
  test(
    'entries from 1.4 and earlier open, without their widget playlists',
    () async {
      final old =
          entry.toJson()
            ..remove('section')
            ..['lists'] = [0, 2];
      expect(CardData.read(old, false).section, Section.mine);
      final moved = entry.update(section: Section.others, star: true);
      expect(moved.id, entry.id);
      final key = SecretKey(randomBytes(32));
      final copy = (await openVault(await seal([moved], key), key)).single;
      expect(copy.section, Section.others);
      expect(copy.favorite, isTrue);
      expect(copy.code.words, entry.code.words);
    },
  );
  test('fresh nonces, wrong key and modified ciphertext', () async {
    final key = SecretKey(randomBytes(32));
    final bytes = await seal([entry], key);
    expect(bytes, isNot(orderedEquals(await seal([entry], key))));
    expect((await openVault(bytes, key)).single.label, 'Test');
    await expectLater(
      openVault(bytes, SecretKey(randomBytes(32))),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
    bytes[20] ^= 1;
    await expectLater(
      openVault(bytes, key),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
  test(
    'portable backup keeps card details and revalidates images',
    () async {
      const phrase = 'correct horse battery sample';
      final bytes = await backup((
        [
          entry.update(
            section: Section.others,
            bank: 'RHB',
            displayName: 'Sample Name',
          ),
        ],
        phrase,
      ));
      final copy = (await restore((bytes, phrase))).single;
      expect(copy.section, Section.others);
      expect(copy.bank, 'RHB');
      expect(copy.displayName, 'Sample Name');
      expect(copy.code.words, entry.code.words);
      await expectLater(
        restore((bytes, 'incorrect')),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
