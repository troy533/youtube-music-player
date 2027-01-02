#!/usr/bin/env python3
"""Draw the app icon (1024x1024 PNG, no alpha) for YouTube Music Player.

White background with a red disc, a white ring and a white play triangle.
"""
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 4  # supersampling factor for smooth edges
W = SIZE * SS

WHITE = (255, 255, 255)
RED = (248, 8, 48)


def main(out_path):
    img = Image.new("RGB", (W, W), WHITE)
    d = ImageDraw.Draw(img)
    cx = cy = W / 2.0

    # --- Red disc ---
    r = 0.340 * W
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=RED)

    # --- White ring ---
    ring_outer = 0.188 * W
    ring_width = 0.021 * W
    d.ellipse(
        [cx - ring_outer, cy - ring_outer, cx + ring_outer, cy + ring_outer],
        fill=WHITE,
    )
    ring_inner = ring_outer - ring_width
    d.ellipse(
        [cx - ring_inner, cy - ring_inner, cx + ring_inner, cy + ring_inner],
        fill=RED,
    )

    # --- Play triangle (slightly rounded corners), optically centered ---
    tri_cx = cx + 0.028 * W
    tw = 0.175 * W
    th = 0.172 * W
    pts = [
        (tri_cx - tw / 2.0, cy - th / 2.0),
        (tri_cx - tw / 2.0, cy + th / 2.0),
        (tri_cx + tw / 2.0, cy),
    ]
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    corner = 0.005 * W
    mask = mask.filter(ImageFilter.GaussianBlur(corner))
    mask = mask.point(lambda v: 255 if v >= 128 else 0)
    mask = mask.filter(ImageFilter.GaussianBlur(SS))
    img.paste(WHITE, (0, 0), mask)

    # smooth down to final size
    out = img.resize((SIZE, SIZE), Image.LANCZOS)
    out.save(out_path, "PNG", optimize=True)
    print("Saved", out_path)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    main(target)
