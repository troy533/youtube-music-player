#!/usr/bin/env python3
"""Draw the app icon (1024x1024 PNG, no alpha) for YouTube Music Player."""
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 4  # supersampling factor for smooth edges
W = SIZE * SS


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def radial_gradient(size, center, radius, inner, outer):
    img = Image.new("RGB", (size, size), outer)
    d = ImageDraw.Draw(img)
    cx, cy = center
    steps = max(1, int(radius))
    for i in range(steps, 0, -1):
        t = i / steps
        r = radius * t
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=lerp(inner, outer, t))
    return img


def linear_gradient(size, c1, c2):
    grad = Image.new("RGB", (1, size))
    px = grad.load()
    for i in range(size):
        px[0, i] = lerp(c1, c2, i / (size - 1))
    return grad.resize((size, size))


def rounded_triangle_mask(pts, radius):
    """L mask of a filled triangle with rounded corners (blur + threshold)."""
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(radius))
    m = m.point(lambda v: 255 if v >= 128 else 0)
    # soft anti-aliased edge
    m = m.filter(ImageFilter.GaussianBlur(radius * 0.08))
    return m


def main(out_path):
    # --- Background: deep purple radial glow ---
    img = radial_gradient(W, (W // 2, int(W * 0.45)), int(W * 0.80), (56, 20, 88), (11, 4, 22))

    cx, cy = W // 2, int(W * 0.50)
    r = int(W * 0.385)

    # --- Soft shadow under the circle ---
    shadow = Image.new("L", (W, W), 0)
    ImageDraw.Draw(shadow).ellipse(
        [cx - r, cy - r + int(W * 0.028), cx + r, cy + r + int(W * 0.028)], fill=170
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(W * 0.028)))
    img.paste((4, 0, 10), (0, 0), shadow)

    # --- Main circle: red -> magenta horizontal gradient ---
    grad = linear_gradient(W, (255, 62, 72), (255, 36, 160))
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    img.paste(grad, (0, 0), mask)

    # --- Glossy highlight at the top of the circle ---
    hl = Image.new("L", (W, W), 0)
    ImageDraw.Draw(hl).ellipse(
        [cx - int(r * 0.80), cy - int(r * 0.95), cx + int(r * 0.80), cy - int(r * 0.12)],
        fill=100,
    )
    hl = hl.filter(ImageFilter.GaussianBlur(int(W * 0.022)))
    hl = Image.composite(hl, Image.new("L", (W, W), 0), mask)
    img.paste((255, 238, 238), (0, 0), hl)

    white = (255, 255, 255)
    d = ImageDraw.Draw(img)

    # --- Play triangle (rounded corners), centered slightly right ---
    tri_cx, tri_cy = cx + int(W * 0.022), cy
    tw, th = int(W * 0.165), int(W * 0.205)
    pts = [
        (tri_cx - tw * 0.50, tri_cy - th * 0.50),
        (tri_cx - tw * 0.50, tri_cy + th * 0.50),
        (tri_cx + tw * 0.55, tri_cy),
    ]
    tri_mask = rounded_triangle_mask(pts, int(W * 0.014))
    img.paste(white, (0, 0), tri_mask)

    # --- Sound waves to the right of the play triangle ---
    d = ImageDraw.Draw(img)
    wave_cx = tri_cx + int(W * 0.155)
    wave_w = int(W * 0.021)
    # rounded caps: draw circles at arc ends
    for rad in (int(W * 0.050), int(W * 0.090), int(W * 0.130)):
        bbox = [wave_cx - rad, cy - rad, wave_cx + rad, cy + rad]
        d.arc(bbox, start=-40, end=40, fill=white, width=wave_w)
        for ang in (-40, 40):
            a = ang * 3.14159265 / 180.0
            ex = wave_cx + (rad - wave_w / 2.0) * __import__("math").cos(a)
            ey = cy + (rad - wave_w / 2.0) * __import__("math").sin(a)
            rr = wave_w / 2.0
            d.ellipse([ex - rr, ey - rr, ex + rr, ey + rr], fill=white)

    # --- Music note (beamed pair) to the left of the play triangle ---
    head_r = int(W * 0.033)
    h1 = (cx - int(W * 0.220), cy + int(W * 0.095))
    h2 = (cx - int(W * 0.128), cy + int(W * 0.055))
    stem_w = int(W * 0.020)
    stem_top1 = h1[1] - int(W * 0.120)
    stem_top2 = h2[1] - int(W * 0.120)
    # stems (from the right side of each head)
    s1r = h1[0] + head_r
    s2r = h2[0] + head_r
    d.rounded_rectangle(
        [s1r - stem_w, stem_top1, s1r, h1[1]],
        radius=stem_w // 2,
        fill=white,
    )
    d.rounded_rectangle(
        [s2r - stem_w, stem_top2, s2r, h2[1]],
        radius=stem_w // 2,
        fill=white,
    )
    # beam (thick slanted bar with rounded ends)
    beam_h = int(W * 0.038)
    bx1, by1 = s1r - stem_w / 2.0, stem_top1 + beam_h / 2.0
    bx2, by2 = s2r - stem_w / 2.0, stem_top2 + beam_h / 2.0
    d.line([(bx1, by1), (bx2, by2)], fill=white, width=beam_h)
    for bx, by in ((bx1, by1), (bx2, by2)):
        rr = beam_h / 2.0
        d.ellipse([bx - rr, by - rr, bx + rr, by + rr], fill=white)
    d.ellipse([h1[0] - head_r, h1[1] - head_r, h1[0] + head_r, h1[1] + head_r], fill=white)
    d.ellipse([h2[0] - head_r, h2[1] - head_r, h2[0] + head_r, h2[1] + head_r], fill=white)

    # smooth down to final size
    out = img.resize((SIZE, SIZE), Image.LANCZOS)
    out.save(out_path, "PNG", optimize=True)
    print("Saved", out_path)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    main(target)
