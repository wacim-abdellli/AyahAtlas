#!/usr/bin/env python3
"""
Generates razor-sharp, 4x supersampled Kairouan Vellum brand icons for AyahAtlas
across Android (adaptive + monochrome + round + legacy + cold-start splash emblem),
iOS (all AppIcon.appiconset PNGs), and Web (192/512/maskable/favicon).

Zero depictions of Allah, prophets, angels, or living faces.
Matches lib/ui/core/widgets/ayah_atlas_emblem.dart 1:1.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

S = 4  # 4x supersampling factor for crisp anti-aliasing


def _hex(c: str, a: int = 255) -> tuple[int, int, int, int]:
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def _octagram_poly_points(cx: float, cy: float, r: float) -> tuple[list, list]:
    sq1, sq2 = [], []
    for i in range(4):
        a1 = math.radians(i * 90 + 45)
        a2 = math.radians(i * 90)
        sq1.append((cx + math.cos(a1) * r, cy + math.sin(a1) * r))
        sq2.append((cx + math.cos(a2) * r, cy + math.sin(a2) * r))
    return sq1, sq2


def _draw_octagram(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill=None, outline=None, width=0):
    sq1, sq2 = _octagram_poly_points(cx, cy, r)
    if fill is not None:
        draw.polygon(sq1, fill=fill)
        draw.polygon(sq2, fill=fill)
    if outline is not None and width > 0:
        # Trace the outer 16-vertex star perimeter cleanly (no internal cross lines!)
        r_inner = r * math.cos(math.radians(45)) / math.cos(math.radians(22.5))
        pts = []
        for i in range(16):
            ang = math.radians(i * 22.5)
            rad = r if i % 2 == 0 else r_inner
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        pts.append(pts[0])
        draw.line(pts, fill=outline, width=int(round(width)), joint="curve")


def _star_perimeter(cx: float, cy: float, r: float) -> list[tuple[float, float]]:
    r_inner = r * math.cos(math.radians(45)) / math.cos(math.radians(22.5))
    pts = []
    for i in range(16):
        ang = math.radians(i * 22.5)
        rad = r if i % 2 == 0 else r_inner
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    return pts


def _cubic_bezier(p0, p1, p2, p3, steps=48):
    out = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        out.append((x, y))
    return out


def _draw_thick_curve(draw: ImageDraw.ImageDraw, pts, color, width):
    """Draws a razor-smooth constant-width curve using dense overlapping discs (zero cracks/notches)."""
    if width <= 0 or not pts:
        return
    r = width / 2.0
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        dist = math.hypot(x1 - x0, y1 - y0)
        n = max(1, int(math.ceil(dist / max(1.0, r * 0.25))))
        for j in range(n + 1):
            t = j / n
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            draw.ellipse((x - r, y - r, x + r, y + r), fill=color)


def _draw_closed_stroke(draw: ImageDraw.ImageDraw, pts, color, width):
    """Draws a seamless closed polygon stroke with rounded joins (zero seam notch)."""
    _draw_thick_curve(draw, pts + [pts[0]], color, width)


def _render_cedar_bg(size: int) -> Image.Image:
    """Rich warm Kairouan espresso-cedar radial background with delicate filigree rings."""
    px = size * S
    img = Image.new("RGBA", (px, px), _hex("#4A2817"))
    # Build smooth radial gradient via small buffer scaled up smoothly
    gsize = 256
    grad = Image.new("RGBA", (gsize, gsize))
    gpix = grad.load()
    c_center = (146, 91, 47)   # warm antique cedar-amber heart (#925B2F)
    c_mid = (107, 62, 38)      # brand cedar (#6B3E26)
    c_edge = (58, 30, 17)      # deep espresso rim (#3A1E11)
    cx = cy = (gsize - 1) / 2.0
    maxd = math.hypot(cx, cy)
    for y in range(gsize):
        for x in range(gsize):
            t = min(1.0, math.hypot(x - cx, y - cy) / (maxd * 0.92))
            if t < 0.42:
                u = t / 0.42
                r = int(c_center[0] * (1 - u) + c_mid[0] * u)
                g = int(c_center[1] * (1 - u) + c_mid[1] * u)
                b = int(c_center[2] * (1 - u) + c_mid[2] * u)
            else:
                u = (t - 0.42) / 0.58
                r = int(c_mid[0] * (1 - u) + c_edge[0] * u)
                g = int(c_mid[1] * (1 - u) + c_edge[1] * u)
                b = int(c_mid[2] * (1 - u) + c_edge[2] * u)
            gpix[x, y] = (r, g, b, 255)
    img = grad.resize((px, px), Image.Resampling.BICUBIC)

    overlay = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    mid = px / 2.0
    # Subtle brass filigree compass rings around the emblem
    ring_col = _hex("#E6BC6E", 34)
    for frac, w_frac in ((0.44, 0.004), (0.39, 0.0025)):
        rr = px * frac
        d.ellipse((mid - rr, mid - rr, mid + rr, mid + rr), outline=ring_col, width=max(1, int(px * w_frac)))
    # Subtle corner ticks at 45° intervals
    tick_col = _hex("#E6BC6E", 42)
    for i in range(8):
        ang = math.radians(i * 45)
        r0, r1 = px * 0.415, px * 0.445
        d.line(
            (mid + math.cos(ang) * r0, mid + math.sin(ang) * r0,
             mid + math.cos(ang) * r1, mid + math.sin(ang) * r1),
            fill=tick_col,
            width=max(1, int(px * 0.003)),
        )
    img = Image.alpha_composite(img, overlay)
    return img.resize((size, size), Image.Resampling.LANCZOS)


def _render_emblem(
    size: int,
    *,
    scale_frac: float = 0.44,
    fill_color: str = "#3E2112",
    accent_color: str = "#E2B15B",
    trunk_color: str = "#FFF8EC",
    inner_ring_alpha: int = 58,
    add_shadow: bool = False,
    monochrome: bool = False,
) -> Image.Image:
    px = size * S
    canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    cx = cy = px / 2.0
    outer_r = px * scale_frac

    if add_shadow and not monochrome:
        sh = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        pts = _star_perimeter(cx, cy + px * 0.016, outer_r * 1.01)
        sd.polygon(pts, fill=(18, 9, 4, 125))
        sh = sh.filter(ImageFilter.GaussianBlur(radius=px * 0.03))
        canvas = Image.alpha_composite(canvas, sh)

    fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)

    star_pts = _star_perimeter(cx, cy, outer_r)
    stroke_w = outer_r * 0.072

    if monochrome:
        white = (255, 255, 255, 255)
        _draw_closed_stroke(d, star_pts, white, outer_r * 0.088)
        acc_col = white
        tr_col = white
    else:
        fill_col = _hex(fill_color)
        acc_col = _hex(accent_color)
        tr_col = _hex(trunk_color)
        d.polygon(star_pts, fill=fill_col)
        _draw_closed_stroke(d, star_pts, acc_col, stroke_w)

        # Soft inner filigree star composited on its own layer for true alpha blending
        inner_layer = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        idraw = ImageDraw.Draw(inner_layer)
        inner_pts = _star_perimeter(cx, cy, outer_r * 0.80)
        _draw_closed_stroke(idraw, inner_pts, _hex(trunk_color, inner_ring_alpha), max(2, outer_r * 0.024))
        fg = Image.alpha_composite(fg, inner_layer)
        d = ImageDraw.Draw(fg)

    # Graceful calligraphic memory tree inside star (mirrors AyahAtlasEmblem)
    u = outer_r / 0.44
    root_y = cy + u * 0.21
    fork_y = cy + u * 0.04
    top_y = cy - u * 0.145
    branch_w = u * 0.036

    _draw_thick_curve(d, [(cx, root_y - branch_w * 0.35), (cx, top_y)], tr_col, branch_w)

    left_pts = _cubic_bezier(
        (cx, fork_y),
        (cx, cy - u * 0.05),
        (cx - u * 0.14, cy - u * 0.04),
        (cx - u * 0.175, cy - u * 0.095),
        steps=72,
    )
    right_pts = _cubic_bezier(
        (cx, fork_y),
        (cx, cy - u * 0.05),
        (cx + u * 0.14, cy - u * 0.04),
        (cx + u * 0.175, cy - u * 0.095),
        steps=72,
    )
    _draw_thick_curve(d, left_pts, tr_col, branch_w)
    _draw_thick_curve(d, right_pts, tr_col, branch_w)

    # Grounding root bar (sits cleanly over the base of the trunk — zero peek below)
    _draw_thick_curve(
        d,
        [(cx - u * 0.092, root_y), (cx + u * 0.092, root_y)],
        acc_col,
        u * 0.030,
    )

    # Subtle secondary root ornament dot below bar
    dot_r = u * 0.016
    dot_y = root_y + u * 0.042
    d.ellipse((cx - dot_r, dot_y - dot_r, cx + dot_r, dot_y + dot_r), fill=acc_col)

    # Three refined blooming leaf nodes (graceful proportions, crisp silhouettes)
    top_r = u * 0.050
    top_cy = top_y - top_r * 0.65
    d.ellipse((cx - top_r, top_cy - top_r, cx + top_r, top_cy + top_r), fill=acc_col)
    if not monochrome:
        # Subtle inner ivory highlight jewel on top bloom
        jr = top_r * 0.34
        d.ellipse((cx - jr, top_cy - jr, cx + jr, top_cy + jr), fill=tr_col)
    side_r = u * 0.040
    for sx in (-1, 1):
        nx = cx + sx * u * 0.178
        ny = cy - u * 0.104
        d.ellipse((nx - side_r, ny - side_r, nx + side_r, ny + side_r), fill=tr_col)

    canvas = Image.alpha_composite(canvas, fg)
    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def _compose_full_bleed(size: int, *, emblem_scale: float = 0.34, rounded: bool = False, circle: bool = False) -> Image.Image:
    bg = _render_cedar_bg(size)
    fg = _render_emblem(size, scale_frac=emblem_scale, add_shadow=True)
    out = Image.alpha_composite(bg, fg)
    if circle or rounded:
        mask = Image.new("L", (size * S, size * S), 0)
        md = ImageDraw.Draw(mask)
        if circle:
            md.ellipse((0, 0, size * S - 1, size * S - 1), fill=255)
        else:
            r = int(size * S * 0.22)
            md.rounded_rectangle((0, 0, size * S - 1, size * S - 1), radius=r, fill=255)
        mask = mask.resize((size, size), Image.Resampling.LANCZOS)
        res = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        res.paste(out, (0, 0), mask)
        return res
    return out


def _save(img: Image.Image, path: str, rgb: bool = False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if rgb:
        flat = Image.new("RGB", img.size, (107, 62, 38))
        flat.paste(img, (0, 0), img if img.mode == "RGBA" else None)
        flat.save(path, "PNG", optimize=True)
    else:
        img.save(path, "PNG", optimize=True)


def main():
    # 1. Android Adaptive Icon layers (108dp canvas = 432px @ xxxhdpi)
    # Safe zone is inner 66/108 = 61% -> emblem radius ~0.275 of canvas fits safely in every mask!
    _save(_render_cedar_bg(432), "android/app/src/main/res/drawable-nodpi/ic_launcher_bg.png", rgb=True)
    _save(
        _render_emblem(432, scale_frac=0.275, fill_color="#3B1E11", accent_color="#E4B35C", trunk_color="#FFF9EE", add_shadow=True),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_fg.png",
    )
    _save(
        _render_emblem(432, scale_frac=0.265, monochrome=True),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_mono.png",
    )

    # 2. Android legacy & round mipmaps
    for bucket, sz in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        _save(_compose_full_bleed(sz, emblem_scale=0.355, rounded=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher.png")
        _save(_compose_full_bleed(sz, emblem_scale=0.33, circle=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher_round.png")

    # 3. Android cold-start native splash emblems (exact 120dp across all densities!)
    for bucket, sz in (("mdpi", 120), ("hdpi", 180), ("xhdpi", 240), ("xxhdpi", 360), ("xxxhdpi", 480)):
        _save(
            _render_emblem(sz, scale_frac=0.44, fill_color="#6B3E26", accent_color="#B58430", trunk_color="#FFFCF6", inner_ring_alpha=46),
            f"android/app/src/main/res/drawable-{bucket}/splash_emblem.png",
        )
        _save(
            _render_emblem(sz, scale_frac=0.44, fill_color="#D8A86C", accent_color="#C97A57", trunk_color="#1F1A16", inner_ring_alpha=44),
            f"android/app/src/main/res/drawable-night-{bucket}/splash_emblem.png",
        )

    # 4. iOS AppIcon.appiconset (RGB opaque required by App Store!)
    ios_dir = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    if os.path.isdir(ios_dir):
        ios_specs = [
            ("Icon-App-20x20@1x.png", 20),
            ("Icon-App-20x20@2x.png", 40),
            ("Icon-App-20x20@3x.png", 60),
            ("Icon-App-29x29@1x.png", 29),
            ("Icon-App-29x29@2x.png", 58),
            ("Icon-App-29x29@3x.png", 87),
            ("Icon-App-40x40@1x.png", 40),
            ("Icon-App-40x40@2x.png", 80),
            ("Icon-App-40x40@3x.png", 120),
            ("Icon-App-60x60@2x.png", 120),
            ("Icon-App-60x60@3x.png", 180),
            ("Icon-App-76x76@1x.png", 76),
            ("Icon-App-76x76@2x.png", 152),
            ("Icon-App-83.5x83.5@2x.png", 167),
            ("Icon-App-1024x1024@1x.png", 1024),
        ]
        for fname, sz in ios_specs:
            _save(_compose_full_bleed(sz, emblem_scale=0.35), os.path.join(ios_dir, fname), rgb=True)

    # 5. Web icons & favicon
    if os.path.isdir("web/icons"):
        _save(_compose_full_bleed(192, emblem_scale=0.35, rounded=True), "web/icons/Icon-192.png")
        _save(_compose_full_bleed(512, emblem_scale=0.35, rounded=True), "web/icons/Icon-512.png")
        _save(_compose_full_bleed(192, emblem_scale=0.29), "web/icons/Icon-maskable-192.png", rgb=True)
        _save(_compose_full_bleed(512, emblem_scale=0.29), "web/icons/Icon-maskable-512.png", rgb=True)
        _save(_compose_full_bleed(64, emblem_scale=0.36, rounded=True), "web/favicon.png")

    print("SUCCESS: Generated all AyahAtlas brand icons (Android adaptive+mono+round+splash, iOS, Web).")


if __name__ == "__main__":
    main()
