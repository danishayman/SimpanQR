import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr/qr.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:zxing_lib/common.dart';
import 'package:image/image.dart' as im;

BitMatrix sample(Object data) {
  final qr = QrImage(
    data is Uint8List
        ? QrCode.fromUint8List(
          data: data,
          errorCorrectLevel: QrErrorCorrectLevel.M,
        )
        : QrCode.fromData(
          data: data as String,
          errorCorrectLevel: QrErrorCorrectLevel.M,
        ),
  );
  final grid = BitMatrix(qr.moduleCount);
  for (var y = 0; y < grid.width; y++) {
    for (var x = 0; x < grid.width; x++) {
      if (qr.isDark(y, x)) grid.set(x, y);
    }
  }
  return grid;
}

void main() {
  test('one-bit and grayscale PNG exports from other apps', () {
    final grid = sample('SimpanQR offline fixture');
    final rgb = readImage(renderGrid(grid));
    for (final format in [im.Format.uint1, im.Format.uint8]) {
      final image = rgb.convert(format: format, numChannels: 1);
      final result = scan(im.encodePng(image));
      expect(result, hasLength(1), reason: format.name);
      expect(result.single.words, decodeGrid(grid).$1);
    }
  });

  test('binary, mixed Unicode, NUL, percent escapes and CRLF survive', () {
    for (final value in [
      Uint8List.fromList([0, 255, 128, 13, 10, 0, 27]),
      'A\u0000你好🌱%2F \r\n',
      'BEGIN:VCARD\r\nFN:Test\r\nEND:VCARD',
    ]) {
      final grid = sample(value);
      final original = decodeGrid(grid).$1;
      final result = scan(renderGrid(grid));
      expect(
        result,
        hasLength(1),
        reason: 'Fixture type ${value.runtimeType}, width ${grid.width}',
      );
      expect(result.single.words, original);
    }
  });
  test('malformed or oversized input is rejected', () {
    for (final data in [
      Uint8List(0),
      Uint8List.fromList([137, 1, 2]),
      Uint8List(21000000),
    ]) {
      expect(() => scan(data), throwsA(anything));
    }
  });
  test('two symbols survive extraction with their original data codewords', () {
    final a = sample('  WIFI:T:WPA;S:abc;P:xyz;;\r\n');
    final b = sample('https://example.org/?x=%00&a=1');
    final sheet = im.Image(width: 1600, height: 850);
    im.fill(sheet, color: im.ColorRgb8(255, 255, 255));
    im.compositeImage(sheet, readImage(renderGrid(a)), dstX: 30, dstY: 20);
    im.compositeImage(sheet, readImage(renderGrid(b)), dstX: 830, dstY: 20);
    final found = scan(im.encodePng(sheet));
    expect(
      found.map((s) => s.words),
      unorderedEquals([decodeGrid(a).$1, decodeGrid(b).$1]),
    );
    for (final s in found) {
      verify(s);
    }
    expect(
      () => verify(SymbolData(found.first.png, 'wrong', '')),
      throwsFormatException,
    );
  });

  /// The grid with a white square and some specks over the middle, like a logo.
  BitMatrix branded(BitMatrix grid) {
    final out = grid.clone();
    final half = grid.width ~/ 2, reach = grid.width ~/ 9;
    for (var y = half - reach; y <= half + reach; y++) {
      for (var x = half - reach; x <= half + reach; x++) {
        if (out.get(x, y) != ((x * y) % 7 == 0)) out.flip(x, y);
      }
    }
    return out;
  }

  test('a logo in the middle is replaced by the modules it hid', () {
    for (final text in ['short', 'SimpanQR fixture ' * 12]) {
      final grid = sample(text);
      final marked = branded(grid);
      expect(marked == grid, isFalse);
      final found = scan(renderGrid(marked)).single;
      expect(found.text, text);
      expect(found.words, decodeGrid(grid).$1);
      expect(found.png, renderGrid(grid));

      // Cards saved by older versions get the same picture.
      final old = SymbolData(renderGrid(marked), found.words, text);
      expect(mended(old).png, renderGrid(grid));
      final fine = SymbolData(renderGrid(grid), found.words, text);
      expect(mended(fine), same(fine));
      final wrong = SymbolData(renderGrid(marked), 'wrong', text);
      expect(mended(wrong), same(wrong));
    }
  });

  test('saved cards are mended once, at the first start', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    final folder = Directory.systemTemp.createTempSync('simpanqr-test-');
    final bus =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(bridge, (_) async => folder.path);
    addTearDown(() {
      bus.setMockMethodCallHandler(bridge, null);
      folder.deleteSync(recursive: true);
    });
    final grid = sample('SimpanQR fixture ' * 12);
    final card = CardData(
      SymbolData(renderGrid(branded(grid)), decodeGrid(grid).$1, 'text'),
      'Shop',
      '',
      0,
      favorite: true,
    );
    await Vault.save([card]);
    final loaded = (await Vault.load()).single;
    expect(loaded.code.png, renderGrid(grid));
    expect((loaded.id, loaded.label, loaded.favorite), (card.id, 'Shop', true));
    expect(loaded.code.words, card.code.words);
    expect(await Vault.storage.read(key: 'mended'), 'yes');
    expect((await Vault.load()).single.code.png, renderGrid(grid));
  });
}
