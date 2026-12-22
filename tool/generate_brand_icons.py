#!/usr/bin/env python3
"""
Generates razor-sharp, 4x supersampled Kairouan Mihrab Arch brand icons for AyahAtlas
across Android (adaptive + monochrome + round + legacy + cold-start splash emblem),
iOS (all AppIcon.appiconset PNGs), and Web (192/512/maskable/favicon).

Zero pointed-star polygons; matches lib/ui/core/widgets/ayah_atlas_emblem.dart 1:1.
Light: walnut brown (#6B3E26) + antique brass (#B58430).
Dark splash: warm burnished walnut brown (#4B3121) + cinnamon bronze (#A07452).
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

S = 4  # 4x supersampling factor


def _hex(c: str, a: int = 255) -> tuple[int, int, int, int]:
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def _cubic_bezier(p0, p1, p2, p3, steps=48):
    out = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        out.append((x, y))
    return out


def _quad_bezier(p0, p1, p2, steps=24):
    out = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt**2 * p0[0] + 2 * mt * t * p1[0] + t**2 * p2[0]
        y = mt**2 * p0[1] + 2 * mt * t * p1[1] + t**2 * p2[1]
        out.append((x, y))
    return out


def _mihrab_perimeter(cx: float, cy: float, w: float, h: float) -> list[tuple[float, float]]:
    """Smooth Kairouan rounded mihrab arch medallion (1:1 with AyahAtlasEmblem)."""
    hw = w * 0.46
    top_y = cy - h * 0.46
    sh_y = cy - h * 0.10
    bot_y = cy + h * 0.44
    cr = w * 0.14

    pts: list[tuple[float, float]] = []
    pts.extend(_cubic_bezier(
        (cx, top_y),
        (cx + hw * 0.42, top_y + h * 0.08),
        (cx + hw, sh_y - h * 0.16),
        (cx + hw, sh_y + h * 0.02),
        steps=40,
    ))
    pts.append((cx + hw, bot_y - cr))
    pts.extend(_quad_bezier((cx + hw, bot_y - cr), (cx + hw, bot_y), (cx + hw - cr, bot_y), steps=20))
    pts.append((cx - hw + cr, bot_y))
    pts.extend(_quad_bezier((cx - hw + cr, bot_y), (cx - hw, bot_y), (cx - hw, bot_y - cr), steps=20))
    pts.append((cx - hw, sh_y + h * 0.02))
    pts.extend(_cubic_bezier(
        (cx - hw, sh_y + h * 0.02),
        (cx - hw, sh_y - h * 0.16),
        (cx - hw * 0.42, top_y + h * 0.08),
        (cx, top_y),
        steps=40,
    ))
    return pts


def _draw_thick_curve(draw: ImageDraw.ImageDraw, pts, color, width):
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
    _draw_thick_curve(draw, pts + [pts[0]], color, width)


def _render_cedar_bg(size: int) -> Image.Image:
    """Rich warm Kairouan espresso-walnut radial background with delicate rings."""
    px = size * S
    gsize = 256
    grad = Image.new("RGBA", (gsize, gsize))
    gpix = grad.load()
    c_center = (132, 82, 48)    # warm burnished walnut heart
    c_mid = (92, 54, 34)        # rich walnut brown
    c_edge = (46, 26, 16)       # deep espresso rim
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
    ring_col = _hex("#D9AC7C", 30)
    for frac, w_frac in ((0.44, 0.004), (0.39, 0.0025)):
        rr = px * frac
        d.ellipse((mid - rr, mid - rr, mid + rr, mid + rr), outline=ring_col, width=max(1, int(px * w_frac)))
    img = Image.alpha_composite(img, overlay)
    return img.resize((size, size), Image.Resampling.LANCZOS)


def _render_emblem(
    size: int,
    *,
    scale_frac: float = 0.88,
    fill_color: str = "#3E2315",
    accent_color: str = "#C99866",
    trunk_color: str = "#FFF8EE",
    inner_ring_alpha: int = 52,
    add_shadow: bool = False,
    monochrome: bool = False,
) -> Image.Image:
    px = size * S
    canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    cx = cy = px / 2.0
    w = h = px * scale_frac

    if add_shadow and not monochrome:
        sh = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        pts = _mihrab_perimeter(cx, cy + px * 0.016, w * 1.01, h * 1.01)
        sd.polygon(pts, fill=(14, 7, 3, 130))
        sh = sh.filter(ImageFilter.GaussianBlur(radius=px * 0.03))
        canvas = Image.alpha_composite(canvas, sh)

    fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)

    arch_pts = _mihrab_perimeter(cx, cy, w, h)
    stroke_w = w * 0.032

    if monochrome:
        white = (255, 255, 255, 255)
        _draw_closed_stroke(d, arch_pts, white, w * 0.042)
        acc_col = white
        tr_col = white
    else:
        fill_col = _hex(fill_color)
        acc_col = _hex(accent_color)
        tr_col = _hex(trunk_color)
        d.polygon(arch_pts, fill=fill_col)
        _draw_closed_stroke(d, arch_pts, acc_col, stroke_w)

        inner_layer = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        idraw = ImageDraw.Draw(inner_layer)
        inner_pts = _mihrab_perimeter(cx, cy + h * 0.006, w * 0.80, h * 0.80)
        _draw_closed_stroke(idraw, inner_pts, _hex(trunk_color, inner_ring_alpha), max(2, w * 0.012))
        fg = Image.alpha_composite(fg, inner_layer)
        d = ImageDraw.Draw(fg)

    # Calligraphic memory tree rising from open-book base
    root_y = cy + h * 0.24
    fork_y = cy + h * 0.05
    top_y = cy - h * 0.14
    branch_w = w * 0.038

    _draw_thick_curve(d, [(cx, root_y), (cx, top_y)], tr_col, branch_w)

    left_pts = _cubic_bezier(
        (cx, fork_y),
        (cx, cy - h * 0.03),
        (cx - w * 0.15, cy - h * 0.02),
        (cx - w * 0.175, cy - h * 0.075),
        steps=64,
    )
    right_pts = _cubic_bezier(
        (cx, fork_y),
        (cx, cy - h * 0.03),
        (cx + w * 0.15, cy - h * 0.02),
        (cx + w * 0.175, cy - h * 0.075),
        steps=64,
    )
    _draw_thick_curve(d, left_pts, tr_col, branch_w)
    _draw_thick_curve(d, right_pts, tr_col, branch_w)

    # Open-book cradle curve at base
    book_left = _quad_bezier(
        (cx - w * 0.20, root_y - h * 0.015),
        (cx - w * 0.08, root_y - h * 0.04),
        (cx, root_y + h * 0.01),
        steps=32,
    )
    book_right = _quad_bezier(
        (cx, root_y + h * 0.01),
        (cx + w * 0.08, root_y - h * 0.04),
        (cx + w * 0.20, root_y - h * 0.015),
        steps=32,
    )
    _draw_thick_curve(d, book_left + book_right[1:], acc_col, w * 0.028)

    # Three calm blooming leaf nodes
    top_r = w * 0.048
    top_cy = cy - h * 0.168
    d.ellipse((cx - top_r, top_cy - top_r, cx + top_r, top_cy + top_r), fill=acc_col)
    if not monochrome:
        jr = top_r * 0.36
        d.ellipse((cx - jr, top_cy - jr, cx + jr, top_cy + jr), fill=tr_col)
    side_r = w * 0.038
    for sx in (-1, 1):
        nx = cx + sx * w * 0.178
        ny = cy - h * 0.086
        d.ellipse((nx - side_r, ny - side_r, nx + side_r, ny + side_r), fill=tr_col)

    canvas = Image.alpha_composite(canvas, fg)
    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def _compose_full_bleed(size: int, *, emblem_scale: float = 0.72, rounded: bool = False, circle: bool = False) -> Image.Image:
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
        flat = Image.new("RGB", img.size, (92, 54, 34))
        flat.paste(img, (0, 0), img if img.mode == "RGBA" else None)
        flat.save(path, "PNG", optimize=True)
    else:
        img.save(path, "PNG", optimize=True)


def main():
    # 1. Android Adaptive Icon layers (safe zone 66/108 = 61%)
    _save(_render_cedar_bg(432), "android/app/src/main/res/drawable-nodpi/ic_launcher_bg.png", rgb=True)
    _save(
        _render_emblem(432, scale_frac=0.56, fill_color="#3B2114", accent_color="#C99866", trunk_color="#FFF8EE", add_shadow=True),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_fg.png",
    )
    _save(
        _render_emblem(432, scale_frac=0.54, monochrome=True),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_mono.png",
    )

    # 2. Android legacy & round mipmaps
    for bucket, sz in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        _save(_compose_full_bleed(sz, emblem_scale=0.74, rounded=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher.png")
        _save(_compose_full_bleed(sz, emblem_scale=0.68, circle=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher_round.png")

    # 3. Android cold-start native splash emblems (warm brown in dark mode!)
    for bucket, sz in (("mdpi", 120), ("hdpi", 180), ("xhdpi", 240), ("xxhdpi", 360), ("xxxhdpi", 480)):
        _save(
            _render_emblem(sz, scale_frac=0.88, fill_color="#6B3E26", accent_color="#B58430", trunk_color="#FFFCF6", inner_ring_alpha=46),
            f"android/app/src/main/res/drawable-{bucket}/splash_emblem.png",
        )
        _save(
            _render_emblem(sz, scale_frac=0.88, fill_color="#4B3121", accent_color="#A07452", trunk_color="#F6EBE0", inner_ring_alpha=44),
            f"android/app/src/main/res/drawable-night-{bucket}/splash_emblem.png",
        )

    # 4. iOS AppIcon.appiconset
    ios_dir = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    if os.path.isdir(ios_dir):
        ios_specs = [
            ("Icon-App-20x20@1x.png", 20), ("Icon-App-20x20@2x.png", 40), ("Icon-App-20x20@3x.png", 60),
            ("Icon-App-29x29@1x.png", 29), ("Icon-App-29x29@2x.png", 58), ("Icon-App-29x29@3x.png", 87),
            ("Icon-App-40x40@1x.png", 40), ("Icon-App-40x40@2x.png", 80), ("Icon-App-40x40@3x.png", 120),
            ("Icon-App-60x60@2x.png", 120), ("Icon-App-60x60@3x.png", 180),
            ("Icon-App-76x76@1x.png", 76), ("Icon-App-76x76@2x.png", 152), ("Icon-App-83.5x83.5@2x.png", 167),
            ("Icon-App-1024x1024@1x.png", 1024),
        ]
        for fname, sz in ios_specs:
            _save(_compose_full_bleed(sz, emblem_scale=0.72), os.path.join(ios_dir, fname), rgb=True)

    # 5. Web icons & favicon
    if os.path.isdir("web/icons"):
        _save(_compose_full_bleed(192, emblem_scale=0.72, rounded=True), "web/icons/Icon-192.png")
        _save(_compose_full_bleed(512, emblem_scale=0.72, rounded=True), "web/icons/Icon-512.png")
        _save(_compose_full_bleed(192, emblem_scale=0.60), "web/icons/Icon-maskable-192.png", rgb=True)
        _save(_compose_full_bleed(512, emblem_scale=0.60), "web/icons/Icon-maskable-512.png", rgb=True)
        _save(_compose_full_bleed(64, emblem_scale=0.74, rounded=True), "web/favicon.png")

    print("SUCCESS: Regenerated all Kairouan Mihrab Arch brand icons (Android, iOS, Web).")


if __name__ == "__main__":
    main()
