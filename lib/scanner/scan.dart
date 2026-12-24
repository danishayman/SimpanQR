import 'dart:convert';
import 'dart:typed_data';
import 'package:image/image.dart' as im;
import 'package:zxing_lib/common.dart';
import 'package:zxing_lib/multi.dart';
import 'package:zxing_lib/qrcode.dart' as qr;
import 'package:zxing_lib/zxing.dart';

class SymbolData {
  final Uint8List png;
  final String words;
  final String text;
  SymbolData(this.png, this.words, this.text);
}

im.Image readImage(Uint8List input) {
  if (input.isEmpty || input.length > 20 * 1024 * 1024)
    throw const FormatException();
  final im.Decoder reader;
  if (input[0] == 137) {
    reader = im.PngDecoder();
  } else if (input[0] == 255) {
    reader = im.JpegDecoder();
  } else {
    throw const FormatException();
  }
  final info = reader.startDecode(input);
  if (info == null ||
      info.width < 21 ||
      info.height < 21 ||
      info.width * info.height > 16000000 ||
      info.numFrames != 1)
    throw const FormatException();
  final frame = reader.decodeFrame(0);
  if (frame == null) throw const FormatException();
  return im.bakeOrientation(frame);
}

BitMatrix threshold(im.Image image) {
  final gray = Uint8List(image.width * image.height);
  var i = 0;
  // Bilevel and grayscale PNGs may have no alpha or green/blue samples.
  final channels = image.numChannels;
  final monochrome = !image.hasPalette && channels <= 2;
  final alpha = channels == 2 || channels == 4;
  for (final p in image) {
    final opacity = alpha ? p.aNormalized : 1.0;
    final value =
        monochrome
            ? p.rNormalized
            : (p.rNormalized + 2 * p.gNormalized + p.bNormalized) / 4;
    gray[i++] = (255 * (1 - opacity + opacity * value)).round().clamp(0, 255);
  }
  return BinaryBitmap(
    HybridBinarizer(RGBLuminanceSource.orig(image.width, image.height, gray)),
  ).blackMatrix;
}

// Decode a clone because ZXing removes the mask from its input in place.
(String, String) decodeGrid(BitMatrix bits) {
  try {
    final decoded = qr.Decoder().decodeMatrix(bits.clone());
    return (base64Encode(decoded.rawBytes!), decoded.text);
  } catch (_) {
    // Unlabelled binary segments can be invalid in the guessed text encoding.
    final binary = qr.Decoder().decodeMatrix(
      bits.clone(),
      const DecodeHint(characterSet: 'ISO-8859-1'),
    );
    return (base64Encode(binary.rawBytes!), '');
  }
}

/// Redraws a symbol from its corrected data. A logo over the middle, or dirt,
/// leaves wrong modules that only error correction makes up for. The data,
/// version, correction level and mask stay the same.
BitMatrix mend(BitMatrix bits, String words) {
  try {
    final parser = qr.BitMatrixParser(bits.clone());
    final version = parser.readVersion();
    final format = parser.readFormatInformation();
    final level = format.errorCorrectionLevel;
    final blocks = version.getECBlocksForLevel(level);
    final total = version.totalCodewords;
    final data = BitArray();
    for (final byte in base64Decode(words)) {
      data.appendBits(byte, 8);
    }
    final drawn = qr.ByteMatrix(bits.width, bits.height);
    qr.MatrixUtil.buildMatrix(
      qr.Encoder.interleaveWithECBytes(
        data,
        total,
        total - blocks.totalECCodewords,
        blocks.numBlocks,
      ),
      level,
      version,
      format.dataMask,
      drawn,
    );
    final clean = BitMatrix(bits.width);
    for (var y = 0; y < bits.height; y++) {
      for (var x = 0; x < bits.width; x++) {
        if (drawn.get(x, y) == 1) clean.set(x, y);
      }
    }
    if (decodeGrid(clean).$1 == words) return clean;
  } catch (_) {
    /* The symbol as it was read still works. */
  }
  return bits;
}

/// Mends a card saved before [scan] did, or gives it back unchanged.
SymbolData mended(SymbolData symbol) {
  try {
    final grid = squareGrid(threshold(readImage(symbol.png)));
    if (decodeGrid(grid).$1 != symbol.words) return symbol;
    final clean = mend(grid, symbol.words);
    if (clean == grid) return symbol;
    final code = SymbolData(renderGrid(clean), symbol.words, symbol.text);
    verify(code);
    return code;
  } catch (_) {
    return symbol;
  }
}

Uint8List renderGrid(BitMatrix bits) {
  final pitch = (800 ~/ (bits.width + 8)).clamp(4, 16);
  final side = (bits.width + 8) * pitch;
  final output = im.Image(width: side, height: side, numChannels: 3);
  im.fill(output, color: im.ColorRgb8(255, 255, 255));
  for (int y = 0; y < bits.height; y++) {
    for (int x = 0; x < bits.width; x++) {
      if (bits.get(x, y)) {
        im.fillRect(
          output,
          x1: (x + 4) * pitch,
          y1: (y + 4) * pitch,
          x2: (x + 5) * pitch - 1,
          y2: (y + 5) * pitch - 1,
          color: im.ColorRgb8(0, 0, 0),
        );
      }
    }
  }
  return im.encodePng(output);
}

// Axis-aligned symbols can be sampled even when finder clustering fails.
BitMatrix squareGrid(BitMatrix image) {
  final rect = image.getEnclosingRectangle();
  if (rect == null || rect[2] != rect[3]) throw const FormatException();
  final x = rect[0], y = rect[1], size = rect[2];
  int pitch = 0;
  while (pitch < size && image.get(x + pitch, y + pitch)) {
    pitch++;
  }
  if (pitch < 1) throw const FormatException();
  final width = (size / pitch).round();
  if (width < 21 || width > 177 || (width - 21) % 4 != 0)
    throw const FormatException();
  final grid = BitMatrix(width);
  for (int r = 0; r < width; r++) {
    for (int c = 0; c < width; c++) {
      if (image.get(
        x + ((c + .5) * size / width).floor(),
        y + ((r + .5) * size / width).floor(),
      ))
        grid.set(c, r);
    }
  }
  return grid;
}

void verify(SymbolData symbol) {
  final bitmap = threshold(readImage(symbol.png));
  try {
    final sampled = qr.Detector(bitmap).detect().bits;
    if (decodeGrid(sampled).$1 == symbol.words) return;
  } catch (_) {}
  if (decodeGrid(squareGrid(bitmap)).$1 != symbol.words)
    throw const FormatException();
}

List<SymbolData> scan(Uint8List input) {
  final matrix = threshold(readImage(input));
  final results = <SymbolData>[];
  for (var pass = 0; pass < 2; pass++) {
    final candidates = <DetectorResult>[];
    try {
      candidates.addAll(MultiDetector(matrix).detectMulti(null));
    } catch (_) {}
    try {
      candidates.add(qr.Detector(matrix).detect());
    } catch (_) {}
    try {
      candidates.add(DetectorResult(squareGrid(matrix), []));
    } catch (_) {}
    for (final candidate in candidates.take(24)) {
      try {
        final (words, text) = decodeGrid(candidate.bits);
        if (results.any((s) => s.words == words)) continue;
        final code = SymbolData(
          renderGrid(mend(candidate.bits, words)),
          words,
          text,
        );
        verify(code);
        results.add(code);
      } catch (_) {
        /* Ignore invalid finder patterns without logging payloads. */
      }
    }
    if (results.isNotEmpty) break;
    matrix.flip();
  }
  return results;
}
