"""Kingside app icon: an original geometric king on emerald. Generates Android launcher assets.

    python tools/brand/gen_icons.py <android/app/src/main/res> [preview.png]
"""
import math, os, sys
import cairocffi as cairo

EMERALD = (0x0B / 255, 0x8F / 255, 0x63 / 255)
EMERALD_LIGHT = (0x10 / 255, 0xB9 / 255, 0x81 / 255)
WHITE = (0.98, 0.98, 0.96)
GOLD = (0xD4 / 255, 0xA8 / 255, 0x4B / 255)
GRAPHITE = (0x12 / 255, 0x13 / 255, 0x14 / 255)

def rrect(c, x, y, w, h, r):
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    c.close_path()

def king(c, cx, top, s):
    """Draw the king in a box of height s starting at `top`, centred on cx. Unit = s."""
    def X(u): return cx + (u - 0.5) * s
    def Y(v): return top + v * s
    c.set_source_rgb(*WHITE)
    # Cross
    rrect(c, X(0.465), Y(0.02), 0.07 * s, 0.20 * s, 0.02 * s); c.fill()
    rrect(c, X(0.40), Y(0.075), 0.20 * s, 0.07 * s, 0.02 * s); c.fill()
    # Crown: rounded, slightly flared bowl
    c.move_to(X(0.33), Y(0.26))
    c.curve_to(X(0.33), Y(0.19), X(0.67), Y(0.19), X(0.67), Y(0.26))
    c.curve_to(X(0.67), Y(0.33), X(0.62), Y(0.40), X(0.60), Y(0.43))
    c.line_to(X(0.40), Y(0.43))
    c.curve_to(X(0.38), Y(0.40), X(0.33), Y(0.33), X(0.33), Y(0.26))
    c.close_path(); c.fill()
    # Gold collar
    c.set_source_rgb(*GOLD)
    rrect(c, X(0.355), Y(0.445), 0.29 * s, 0.06 * s, 0.03 * s); c.fill()
    # Body: concave sides
    c.set_source_rgb(*WHITE)
    c.move_to(X(0.41), Y(0.52))
    c.line_to(X(0.59), Y(0.52))
    c.curve_to(X(0.59), Y(0.64), X(0.64), Y(0.72), X(0.68), Y(0.76))
    c.line_to(X(0.32), Y(0.76))
    c.curve_to(X(0.36), Y(0.72), X(0.41), Y(0.64), X(0.41), Y(0.52))
    c.close_path(); c.fill()
    # Base
    rrect(c, X(0.27), Y(0.775), 0.46 * s, 0.075 * s, 0.03 * s); c.fill()
    rrect(c, X(0.22), Y(0.865), 0.56 * s, 0.085 * s, 0.035 * s); c.fill()

def background(c, size, rounded):
    g = cairo.LinearGradient(0, 0, 0, size)  # very soft top light; reads as flat at icon size
    g.add_color_stop_rgb(0, *EMERALD_LIGHT); g.add_color_stop_rgb(1, *EMERALD)
    c.set_source(g)
    if rounded:
        rrect(c, 0, 0, size, size, size * 0.22); c.fill()
    else:
        c.rectangle(0, 0, size, size); c.fill()

def render(size, mode):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(surf)
    if mode == 'legacy':        # full icon, rounded square
        background(c, size, True); k = size * 0.74
    elif mode == 'store':       # Play Store 512: square, Play applies the mask
        background(c, size, False); k = size * 0.70
    elif mode == 'foreground':  # adaptive foreground: keep inside the 66/108 safe zone
        k = size * 0.56
    elif mode == 'splash':      # Android 12 splash icon (240dp box, 160dp circle visible)
        k = size * 0.55
    king(c, size / 2, (size - k) / 2, k)
    return surf

DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

def main(res, preview=None):
    for d, m in DENSITIES.items():
        os.makedirs(f'{res}/mipmap-{d}', exist_ok=True)
        render(int(48 * m), 'legacy').write_to_png(f'{res}/mipmap-{d}/ic_launcher.png')
        render(int(108 * m), 'foreground').write_to_png(f'{res}/mipmap-{d}/ic_launcher_foreground.png')
        os.makedirs(f'{res}/drawable-{d}', exist_ok=True)
        render(int(240 * m), 'splash').write_to_png(f'{res}/drawable-{d}/splash_icon.png')
    os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
    adaptive = ('<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@color/ic_launcher_background"/>\n'
                '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                '</adaptive-icon>\n')
    open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write(adaptive)
    os.makedirs(f'{res}/values', exist_ok=True)
    open(f'{res}/values/colors.xml', 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        '    <color name="ic_launcher_background">#0B8F63</color>\n'
        '    <color name="splash_background">#121314</color>\n</resources>\n')
    if preview:
        sheet = cairo.ImageSurface(cairo.FORMAT_ARGB32, 900, 330)
        c = cairo.Context(sheet); c.set_source_rgb(*GRAPHITE); c.paint()
        x = 30
        for size, mode in [(192, 'legacy'), (96, 'legacy'), (48, 'legacy')]:
            c.set_source_surface(render(size, mode), x, 40); c.paint(); x += size + 30
        # Adaptive previews: circle and squircle masks over background+foreground
        for shape in ['circle', 'squircle']:
            s = 192; img = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); ic = cairo.Context(img)
            background(ic, s, False); ic.set_source_surface(render(s, 'foreground'), 0, 0); ic.paint()
            c.save()
            if shape == 'circle': c.arc(x + s / 2, 40 + s / 2, s / 2, 0, 2 * math.pi)
            else: rrect(c, x, 40, s, s, s * 0.3)
            c.clip(); c.set_source_surface(img, x, 40); c.paint(); c.restore(); x += s + 30
        render(512, 'store').write_to_png(preview.replace('.png', '_store512.png'))
        sheet.write_to_png(preview)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
