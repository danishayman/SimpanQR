"""Draws the app icon and writes every platform's files. Needs Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PINK, YELLOW, BLUE, WHITE = '#D60062', '#FFC800', '#0A4FB0', '#FFFFFF'
SCALE = .77  # Keeps the art inside the circle launchers may cut out.
# A drawing of a QR code, not a scannable one. The corner squares are added.
ROWS = '''
.............
......#......
.............
......#......
.............
.............
#.#.#.##.#.##
......#.##..#
.......##.#..
......#..##.#
.......#..##.
......##.#..#
.......##.#.#'''.split()
SIZE = len(ROWS)


def num(v):
    return f'{v:.2f}'.rstrip('0').rstrip('.')


def box(x, y, w, h, r):
    p = lambda *v: ','.join(map(num, v))
    c = lambda a, b: f'A{num(r)},{num(r)} 0 0 1 {p(a, b)}'
    return (f'M{p(x + r, y)}H{num(x + w - r)}{c(x + w, y + r)}V{num(y + h - r)}{c(x + w - r, y + h)}'
            f'H{num(x + r)}{c(x, y + h - r)}V{num(y + r)}{c(x + r, y)}Z')


def shapes():
    """(kind, geometry, color) from back to front."""
    out = [('box', (29, 18, 50, 60, 7), WHITE)]
    x, y, u = 34.5, 23.5, 39 / SIZE
    for a, b in ((0, 0), (SIZE - 5, 0), (0, SIZE - 5)):
        at = lambda inset, size, r: (x + (a + inset) * u, y + (b + inset) * u, size * u, size * u, r * u)
        out += [('box', at(0, 5, .9), PINK), ('box', at(1, 3, .35), WHITE), ('box', at(1.5, 2, .3), PINK)]
    for j, row in enumerate(ROWS):
        i = 0
        while i < SIZE:
            k = i
            while k < SIZE and row[k] == '#':
                k += 1
            if k > i:
                out.append(('box', (x + i * u, y + j * u, (k - i) * u, u, 0), PINK))
            i = max(k, i + 1)
    return out


POCKET = ('M20,66A2.5,2.5 0 0 1 22.5,63.5H39C42,63.5 43.6,65 45,67.2C47.300,70.800 50,72.500 54,72.500'
          'S60.700,70.800 63,67.200C64.400,65 66,63.500 69,63.500H85.500A2.500,2.500 0 0 1 88,66V79'
          'A12,12 0 0 1 76,91H32A12,12 0 0 1 20,79Z')


def path(kind, g):
    if g[4]:
        return box(*g)
    x, y, w, h, _ = g
    return f'M{num(x)},{num(y)}H{num(x + w)}V{num(y + h)}H{num(x)}Z'


def vector(items, single=None):
    move = 54 - 54 * SCALE
    body = '\n'.join(f'<path android:fillColor="{single or c}" android:pathData="{d}"{e}/>' for d, c, e in items)
    return ('<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" '
            'android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">\n'
            f'<group android:scaleX="{SCALE}" android:scaleY="{SCALE}" android:translateX="{num(move)}" '
            f'android:translateY="{num(move - .4)}">\n{body}\n</group>\n</vector>\n')


def preview(wide):
    """The widget picker's picture: a sample card with two more behind it."""
    w, h = (220, 110) if wide else (200, 210)
    out = [(box(20, 2, w - 40, h - 20, 12), PINK), (box(11, 10, w - 22, h - 26, 13), YELLOW),
           (box(2, 18, w - 4, h - 20, 14), BLUE)]
    size = h - 36 if wide else h - 62
    x, y = (12, 26) if wide else ((w - size) / 2, 30)
    out += [(box(x, y, size, size, 6), PINK), (box(x + 4, y + 4, size - 8, size - 8, 4), WHITE)]
    f = (size - 20) / 39
    out += [(path('box', (x + 10 + (a - 34.5) * f, y + 10 + (b - 23.5) * f, i * f, j * f, r * f)), c)
            for _, (a, b, i, j, r), c in shapes()[1:]]
    if wide:
        out += [(box(106, 48, 92, 12, 6), WHITE), (box(106, 70, 60, 9, 4.5), YELLOW)]
    else:
        out += [(box(w / 2 - 40, h - 22, 80, 9, 4.5), YELLOW)]
    body = '\n'.join(f'<path android:fillColor="{c}" android:pathData="{d}"/>' for d, c in out)
    return ('<vector xmlns:android="http://schemas.android.com/apk/res/android" '
            f'android:width="{w}dp" android:height="{h}dp" android:viewportWidth="{w}" android:viewportHeight="{h}">\n'
            f'{body}\n</vector>\n')


def bezier(p, q, r, s, n=40):
    return [tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d
                  for a, b, c, d in zip(p, q, r, s)) for t in (i / n for i in range(n + 1))]


def raster(size, crop=80):
    """A flat square with `crop` of the 108 units visible."""
    over = 4
    px = max(size, 256) * over
    im = Image.new('RGB', (px, px), BLUE)
    d = ImageDraw.Draw(im)
    f = px / crop
    X = lambda v: ((v - 54) * SCALE + crop / 2) * f
    Y = lambda v: ((v - 54.5) * SCALE + crop / 2) * f
    for _, (x, y, w, h, r), c in shapes():
        d.rounded_rectangle((X(x), Y(y), X(x + w) - 1, Y(y + h) - 1), r * SCALE * f, fill=c)
    d.rounded_rectangle((X(20), Y(63.5), X(88), Y(91)), 2.5 * SCALE * f, fill=YELLOW, corners=(True, True, False, False))
    # Round the bottom corners by repainting them.
    for side in (20, 88):
        s = 1 if side == 20 else -1
        d.rectangle(sorted_box(X(side), Y(79), X(side + 12 * s), Y(91) + 2), fill=BLUE)
        d.ellipse(sorted_box(X(side), Y(67), X(side + 24 * s), Y(91)), fill=YELLOW)
    left = bezier((39, 63.5), (42, 63.5), (43.6, 65), (45, 67.2)) + bezier((45, 67.2), (47.3, 70.8), (50, 72.5), (54, 72.5))
    notch = left + [(108 - x, y) for x, y in reversed(left)]
    d.polygon([(X(x), Y(y)) for x, y in [(39, 63)] + notch + [(69, 63)]], fill=WHITE)
    return im.resize((size, size), Image.LANCZOS)


def sorted_box(a, b, c, d):
    return min(a, c), min(b, d), max(a, c), max(b, d)


def main():
    res = ROOT / 'android/app/src/main/res'
    colored = [(path(k, g), c, '') for k, g, c in shapes()] + [(POCKET, YELLOW, '')]
    write = lambda p, s: (p.parent.mkdir(parents=True, exist_ok=True), p.write_text(s, encoding='utf8', newline='\n'))
    write(res / 'drawable/icon_front.xml', vector(colored))
    # Themed icons use one color, so the card is an outline around the code.
    eyes = [g for k, g, c in shapes() if c != WHITE and g[4]]
    u = 39 / SIZE
    mono = [(box(29, 18, 50, 52, 7) + box(31.5, 20.5, 45, 49, 4.5), '', ' android:fillType="evenOdd"')]
    for i in range(0, len(eyes), 2):
        a, b, w, h, r = eyes[i]
        mono.append((box(a, b, w, h, r) + box(a + u, b + u, 3 * u, 3 * u, .35 * u), '', ' android:fillType="evenOdd"'))
        mono.append((box(*eyes[i + 1]), '', ''))
    mono += [(path(k, g), '', '') for k, g, c in shapes() if c == PINK and not g[4]] + [(POCKET, '', '')]
    write(res / 'drawable/icon_mono.xml', vector(mono, '#FFFFFF'))
    for name in ('wide', 'large'):
        write(res / f'drawable/preview_{name}.xml', preview(name == 'wide'))
    write(res / 'values/icon.xml', f'<resources><color name="icon_back">{BLUE}</color></resources>\n')
    write(res / 'mipmap-anydpi-v26/ic_launcher.xml',
          '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
          '<background android:drawable="@color/icon_back"/>\n<foreground android:drawable="@drawable/icon_front"/>\n'
          '<monochrome android:drawable="@drawable/icon_mono"/>\n</adaptive-icon>\n')
    for name, size in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
        im = raster(size * 4).convert('RGBA')
        mask = Image.new('L', im.size)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), size * .9, fill=255)
        im.putalpha(mask)
        folder = res / f'mipmap-{name}'
        folder.mkdir(exist_ok=True)
        im.resize((size, size), Image.LANCZOS).save(folder / 'ic_launcher.png', optimize=True)
    ios = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    ios.mkdir(parents=True, exist_ok=True)
    sizes = {'20x20': (1, 2, 3), '29x29': (1, 2, 3), '40x40': (1, 2, 3), '60x60': (2, 3),
             '76x76': (1, 2), '83.5x83.5': (2,), '1024x1024': (1,)}
    for name, scales in sizes.items():
        for s in scales:
            raster(round(float(name.split('x')[0]) * s)).save(ios / f'Icon-App-{name}@{s}x.png', optimize=True)


if __name__ == '__main__':
    main()
