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
  for (final p in image) {
    gray[i++] =
        (255 * (1 - p.alphaNormalized) +
                255 *
                    p.alphaNormalized *
                    (p.rNormalized + 2 * p.gNormalized + p.bNormalized) /
                    4)
            .round();
  }
  return BinaryBitmap(
    HybridBinarizer(RGBLuminanceSource.orig(image.width, image.height, gray)),
  ).blackMatrix;
}

// Decode a clone because ZXing removes the mask from its input in place.
(String, String) decodeGrid(BitMatrix bits) {
  final decoded = qr.Decoder().decodeMatrix(bits.clone());
  return (base64Encode(decoded.rawBytes!), decoded.text);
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

void verify(SymbolData symbol) {
  final sampled = qr.Detector(threshold(readImage(symbol.png))).detect().bits;
  if (decodeGrid(sampled).$1 != symbol.words) throw const FormatException();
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
    for (final candidate in candidates.take(24)) {
      try {
        final (words, text) = decodeGrid(candidate.bits);
        if (results.any((s) => s.words == words)) continue;
        final code = SymbolData(renderGrid(candidate.bits), words, text);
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
