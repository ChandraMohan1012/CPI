// Run with: dart tool/generate_icon.dart
// Generates a simple 1024x1024 PNG icon at assets/icon/icon.png
// Replace it with your actual logo afterwards.

import 'dart:io';
import 'dart:typed_data';

void main() {
  final size = 1024;
  final png = _generatePng(size);
  final file = File('assets/icon/icon.png');
  file.writeAsBytesSync(png);
  print('✓ Written ${file.path} (${png.length} bytes)');
  print('  Now run:');
  print('    dart run flutter_launcher_icons');
  print('    dart run flutter_native_splash:create');
}

// ── Minimal PNG encoder ───────────────────────────────────────────────────────
Uint8List _generatePng(int size) {
  // Each pixel: RGBA
  final pixels = Uint8List(size * size * 4);

  final cx = size / 2;
  final cy = size / 2;
  final r = size / 2;

  // Background: SUZHI blue #0D47A1
  const bgR = 0x0D, bgG = 0x47, bgB = 0xA1;
  // Text colour: white
  const fgR = 0xFF, fgG = 0xFF, fgB = 0xFF;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final idx = (y * size + x) * 4;
      final dx = x - cx;
      final dy = y - cy;
      final dist = (dx * dx + dy * dy);
      if (dist <= r * r) {
        // Inside circle — blue background
        pixels[idx] = bgR;
        pixels[idx + 1] = bgG;
        pixels[idx + 2] = bgB;
        pixels[idx + 3] = 255;
      } else {
        // Transparent outside
        pixels[idx] = 0;
        pixels[idx + 1] = 0;
        pixels[idx + 2] = 0;
        pixels[idx + 3] = 0;
      }
    }
  }

  // Draw a swirl / spiral representing "சுழி" (Suzhi = vortex / spiral)
  _drawSwirl(pixels, size, cx.toInt(), cy.toInt(), (size * 0.38).toInt(),
      fgR, fgG, fgB);

  return _encodePng(pixels, size, size);
}

/// Draws a multi-arm Archimedean spiral as thick strokes to represent சுழி.
void _drawSwirl(Uint8List pixels, int imgSize, int cx, int cy, int maxRadius,
    int r, int g, int b) {
  final strokeW = (maxRadius * 0.13).toInt().clamp(12, 90);
  const turns = 2.8; // how many full rotations
  const steps = 4000;

  for (var i = 0; i <= steps; i++) {
    final t = i / steps; // 0..1
    final angle = t * turns * 2 * 3.141592653589793;
    final radius = t * maxRadius;
    final px = cx + (radius * _cos(angle)).round();
    final py = cy + (radius * _sin(angle)).round();
    _fillCircle(pixels, imgSize, px, py, strokeW ~/ 2, r, g, b);
  }
}

double _cos(double rad) {
  // Taylor series cos(x) — sufficient for spiral rendering
  var x = rad % (2 * 3.141592653589793);
  return 1 -
      x * x / 2 +
      x * x * x * x / 24 -
      x * x * x * x * x * x / 720;
}

double _sin(double rad) {
  var x = rad % (2 * 3.141592653589793);
  return x -
      x * x * x / 6 +
      x * x * x * x * x / 120 -
      x * x * x * x * x * x * x / 5040;
}

void _fillCircle(Uint8List pixels, int imgSize, int cx, int cy, int radius,
    int r, int g, int b) {
  for (var dy = -radius; dy <= radius; dy++) {
    for (var dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy <= radius * radius) {
        final px = cx + dx;
        final py = cy + dy;
        if (px < 0 || py < 0 || px >= imgSize || py >= imgSize) continue;
        final idx = (py * imgSize + px) * 4;
        pixels[idx] = r;
        pixels[idx + 1] = g;
        pixels[idx + 2] = b;
        pixels[idx + 3] = 255;
      }
    }
  }
}

void _fillRect(Uint8List pixels, int imgSize, int x, int y, int w, int h,
    int r, int g, int b) {
  for (var row = y; row < y + h; row++) {
    for (var col = x; col < x + w; col++) {
      if (row < 0 || col < 0 || row >= imgSize || col >= imgSize) continue;
      final idx = (row * imgSize + col) * 4;
      pixels[idx] = r;
      pixels[idx + 1] = g;
      pixels[idx + 2] = b;
      pixels[idx + 3] = 255;
    }
  }
}

// ── Minimal PNG encoder (no dependencies) ────────────────────────────────────
Uint8List _encodePng(Uint8List rgba, int width, int height) {
  final raw = BytesBuilder();

  // PNG signature
  raw.add([137, 80, 78, 71, 13, 10, 26, 10]);

  // IHDR
  final ihdr = ByteData(13);
  ihdr.setUint32(0, width);
  ihdr.setUint32(4, height);
  ihdr.setUint8(8, 8); // bit depth
  ihdr.setUint8(9, 6); // RGBA
  ihdr.setUint8(10, 0);
  ihdr.setUint8(11, 0);
  ihdr.setUint8(12, 0);
  raw.add(_chunk('IHDR', ihdr.buffer.asUint8List()));

  // IDAT — raw scanlines with filter byte 0
  final scanlines = BytesBuilder();
  for (var y = 0; y < height; y++) {
    scanlines.addByte(0); // filter none
    scanlines
        .add(rgba.sublist(y * width * 4, (y + 1) * width * 4));
  }
  final compressed = _zlibDeflate(scanlines.toBytes());
  raw.add(_chunk('IDAT', compressed));

  // IEND
  raw.add(_chunk('IEND', Uint8List(0)));

  return raw.toBytes();
}

Uint8List _chunk(String type, Uint8List data) {
  final out = BytesBuilder();
  final lenBytes = ByteData(4)..setUint32(0, data.length);
  out.add(lenBytes.buffer.asUint8List());
  final typeBytes = type.codeUnits;
  out.add(typeBytes);
  out.add(data);
  final crc = _crc32([...typeBytes, ...data]);
  final crcBytes = ByteData(4)..setUint32(0, crc);
  out.add(crcBytes.buffer.asUint8List());
  return out.toBytes();
}

int _crc32(List<int> data) {
  final table = List<int>.generate(256, (i) {
    var c = i;
    for (var j = 0; j < 8; j++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  });
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc = table[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

// Simple zlib deflate using stored (uncompressed) blocks
Uint8List _zlibDeflate(Uint8List data) {
  final out = BytesBuilder();
  // zlib header: CM=8 CINFO=7 → 0x78, FCHECK=0x9C (no dict, default)
  out.addByte(0x78);
  out.addByte(0x9C);

  // Deflate stored blocks (BTYPE=00)
  const blockSize = 65535;
  var offset = 0;
  while (offset < data.length) {
    final end = (offset + blockSize).clamp(0, data.length);
    final bfinal = end == data.length ? 1 : 0;
    final len = end - offset;
    final nlen = (~len) & 0xFFFF;

    out.addByte(bfinal); // BFINAL | BTYPE=00
    out.addByte(len & 0xFF);
    out.addByte((len >> 8) & 0xFF);
    out.addByte(nlen & 0xFF);
    out.addByte((nlen >> 8) & 0xFF);
    out.add(data.sublist(offset, end));
    offset = end;
  }

  // Adler-32 checksum
  var s1 = 1, s2 = 0;
  for (final b in data) {
    s1 = (s1 + b) % 65521;
    s2 = (s2 + s1) % 65521;
  }
  final adler = (s2 << 16) | s1;
  final adlerBytes = ByteData(4)..setUint32(0, adler);
  out.add(adlerBytes.buffer.asUint8List());

  return out.toBytes();
}
