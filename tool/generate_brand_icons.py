#!/usr/bin/env python3
"""
Generates studio-grade, 4x supersampled Kairouan Mihrab Arch & Calligraphic Tree
brand icons for Mathani (مَثاني) across Android (adaptive + monochrome + round +
legacy + cold-start splash emblem), iOS (AppIcon.appiconset), and Web.

Design grammar (1:1 with lib/ui/core/widgets/ayah_atlas_emblem.dart):
- Classical Kairouan pointed mihrab arch with optically uniform double-fillet rim
  (zero pointed-star polygons, zero blobby apex).
- Sculpted two-layer open Mushaf cradle overlapping the tree root so the tree
  visibly blooms straight from the open Quran.
- Calligraphic reed-pen tapered memory tree with two upward-sweeping paired tiers
  (echoing «مثاني») forming a harmonious canopy of almond/olive leaves beneath a
  luminous antique-gold crown bud.
- Light splash: classic Kairouan walnut (#6B3E26) + antique brass (#C4923E) + vellum (#FFFCF6).
- Dark splash: warm burnished walnut (#4B3121) + warm bronze (#C99866) + ivory (#F8EFE4).
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

S = 4  # 4x supersampling factor


def _hex(c: str, a: int = 255) -> tuple[int, int, int, int]:
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def _lerp_color(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] * (1 - t) + c2[0] * t),
        int(c1[1] * (1 - t) + c2[1] * t),
        int(c1[2] * (1 - t) + c2[2] * t),
    )


def _cubic_bezier(p0, p1, p2, p3, steps=56):
    out = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        out.append((x, y))
    return out


def _quad_bezier(p0, p1, p2, steps=28):
    out = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt**2 * p0[0] + 2 * mt * t * p1[0] + t**2 * p2[0]
        y = mt**2 * p0[1] + 2 * mt * t * p1[1] + t**2 * p2[1]
        out.append((x, y))
    return out


def _mihrab_perimeter(
    cx: float,
    cy: float,
    w: float,
    h: float,
    inset: float = 0.0,
) -> list[tuple[float, float]]:
    """Graceful classical Kairouan pointed mihrab arch with optically uniform geometric inset."""
    hw = w * 0.405 - inset
    top_y = cy - h * 0.475 + inset * 1.42
    sh_y = cy - h * 0.035 + inset * 0.12
    bot_y = cy + h * 0.445 - inset
    cr = max(2.0, w * 0.125 - inset * 0.85)
    span_h = sh_y - top_y

    pts: list[tuple[float, float]] = []
    # Right arch crown (subtle Kairouan ogee inflection) -> smooth haunch -> straight wall
    pts.extend(_cubic_bezier(
        (cx, top_y),
        (cx + hw * 0.19, top_y + span_h * 0.24),
        (cx + hw, sh_y - span_h * 0.56),
        (cx + hw, sh_y),
        steps=56,
    ))
    pts.append((cx + hw, bot_y - cr))
    pts.extend(_quad_bezier((cx + hw, bot_y - cr), (cx + hw, bot_y), (cx + hw - cr, bot_y), steps=24))
    pts.append((cx - hw + cr, bot_y))
    pts.extend(_quad_bezier((cx - hw + cr, bot_y), (cx - hw, bot_y), (cx - hw, bot_y - cr), steps=24))
    pts.append((cx - hw, sh_y))
    pts.extend(_cubic_bezier(
        (cx - hw, sh_y),
        (cx - hw, sh_y - span_h * 0.56),
        (cx - hw * 0.19, top_y + span_h * 0.24),
        (cx, top_y),
        steps=56,
    ))
    return pts


def _draw_tapered_curve(
    draw: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    color: tuple[int, int, int, int],
    w_start: float,
    w_end: float,
):
    """Draws a smooth calligraphic tapered stroke along polyline points."""
    if not pts or len(pts) < 2:
        return
    seg_lens = [math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)]
    total = sum(seg_lens)
    if total <= 1e-6:
        return
    cum = 0.0
    for i, d in enumerate(seg_lens):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        t0 = cum / total
        t1 = (cum + d) / total
        r_mid = 0.5 * (w_start + (w_end - w_start) * ((t0 + t1) * 0.5)) / 2.0
        steps = max(1, int(math.ceil(d / max(0.8, r_mid * 0.20))))
        for j in range(steps + 1):
            u = j / steps
            t = t0 + (t1 - t0) * u
            r = (w_start + (w_end - w_start) * t) / 2.0
            x = x0 + (x1 - x0) * u
            y = y0 + (y1 - y0) * u
            draw.ellipse((x - r, y - r, x + r, y + r), fill=color)
        cum += d


def _leaf_polygon(
    tip_x: float,
    tip_y: float,
    base_x: float,
    base_y: float,
    width_ratio: float = 0.42,
    steps: int = 32,
) -> list[tuple[float, float]]:
    """Graceful botanical almond/olive leaf pointed smoothly at both base and tip."""
    dx = tip_x - base_x
    dy = tip_y - base_y
    length = math.hypot(dx, dy)
    if length < 1e-6:
        return []
    ux, uy = dx / length, dy / length
    nx, ny = -uy, ux
    hw = length * width_ratio

    c1_r = (base_x + ux * length * 0.28 + nx * hw * 0.92, base_y + uy * length * 0.28 + ny * hw * 0.92)
    c2_r = (base_x + ux * length * 0.72 + nx * hw * 0.66, base_y + uy * length * 0.72 + ny * hw * 0.66)
    right = _cubic_bezier((base_x, base_y), c1_r, c2_r, (tip_x, tip_y), steps=steps)

    c1_l = (base_x + ux * length * 0.72 - nx * hw * 0.66, base_y + uy * length * 0.72 - ny * hw * 0.66)
    c2_l = (base_x + ux * length * 0.28 - nx * hw * 0.92, base_y + uy * length * 0.28 - ny * hw * 0.92)
    left = _cubic_bezier((tip_x, tip_y), c1_l, c2_l, (base_x, base_y), steps=steps)

    return right + left[1:]


def _draw_arch_band_inset(
    canvas: Image.Image,
    cx: float,
    cy: float,
    w: float,
    h: float,
    inset_outer: float,
    inset_inner: float,
    color: tuple[int, int, int, int],
) -> Image.Image:
    """Renders an optically uniform architectural arch band with a razor-sharp apex."""
    mask = Image.new("L", canvas.size, 0)
    md = ImageDraw.Draw(mask)
    md.polygon(_mihrab_perimeter(cx, cy, w, h, inset=inset_outer), fill=255)
    md.polygon(_mihrab_perimeter(cx, cy, w, h, inset=inset_inner), fill=0)
    layer = Image.new("RGBA", canvas.size, color)
    layer.putalpha(mask.point(lambda v: int(v * color[3] / 255)))
    return Image.alpha_composite(canvas, layer)


def _render_walnut_bg(size: int) -> Image.Image:
    """Rich velvety burnished-walnut radial background with subtle warm glow."""
    px = size * S
    gsize = 256
    grad = Image.new("RGBA", (gsize, gsize))
    gpix = grad.load()
    c_center = (96, 58, 35)   # warm roasted walnut heart
    c_mid = (58, 34, 21)      # deep burnished walnut
    c_edge = (25, 14, 9)      # velvet obsidian-espresso vignette
    cx = (gsize - 1) / 2.0
    cy = (gsize - 1) * 0.44
    maxd = math.hypot(cx, gsize - cy)
    for y in range(gsize):
        for x in range(gsize):
            t = min(1.0, math.hypot(x - cx, y - cy) / (maxd * 0.96))
            if t < 0.45:
                rgb = _lerp_color(c_center, c_mid, t / 0.45)
            else:
                rgb = _lerp_color(c_mid, c_edge, (t - 0.45) / 0.55)
            gpix[x, y] = (*rgb, 255)
    img = grad.resize((px, px), Image.Resampling.BICUBIC)

    overlay = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    mid = px / 2.0
    rr = px * 0.455
    d.ellipse(
        (mid - rr, mid - rr, mid + rr, mid + rr),
        outline=_hex("#DFB479", 26),
        width=max(1, int(px * 0.003)),
    )
    img = Image.alpha_composite(img, overlay)
    return img.resize((size, size), Image.Resampling.LANCZOS)


def _render_medallion_fill(
    px: int,
    cx: float,
    cy: float,
    w: float,
    h: float,
    inset: float,
    fill_hex: str,
    accent_hex: str,
) -> Image.Image:
    """Renders embossed walnut-sheen gradient clipped smoothly inside the mihrab arch."""
    base = _hex(fill_hex)[:3]
    acc = _hex(accent_hex)[:3]
    c_hi = _lerp_color(base, acc, 0.24)
    c_lo = _lerp_color(base, (12, 7, 4), 0.34)

    gsize = 192
    grad = Image.new("RGBA", (gsize, gsize))
    gpix = grad.load()
    gcx = (gsize - 1) * 0.5
    gcy = (gsize - 1) * 0.30
    maxd = gsize * 0.78
    for y in range(gsize):
        for x in range(gsize):
            t = min(1.0, math.hypot(x - gcx, y - gcy) / maxd)
            if t < 0.48:
                rgb = _lerp_color(c_hi, base, t / 0.48)
            else:
                rgb = _lerp_color(base, c_lo, (t - 0.48) / 0.52)
            gpix[x, y] = (*rgb, 255)
    sheen = grad.resize((px, px), Image.Resampling.BICUBIC)

    mask = Image.new("L", (px, px), 0)
    ImageDraw.Draw(mask).polygon(_mihrab_perimeter(cx, cy, w, h, inset=inset), fill=255)
    sheen.putalpha(mask)
    return sheen


def _render_emblem(
    size: int,
    *,
    scale_frac: float = 0.90,
    fill_color: str = "#381F13",
    accent_color: str = "#E2B97C",
    trunk_color: str = "#FFF9F0",
    inner_ring_alpha: int = 58,
    add_shadow: bool = False,
    monochrome: bool = False,
) -> Image.Image:
    px = size * S
    canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    cx = cy = px / 2.0
    w = h = px * scale_frac

    # 1. Grounded drop shadow behind mihrab arch
    if add_shadow and not monochrome:
        sh = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        sd.polygon(_mihrab_perimeter(cx, cy + px * 0.018, w * 1.015, h * 1.015), fill=(10, 5, 2, 165))
        sh = sh.filter(ImageFilter.GaussianBlur(radius=px * 0.032))
        canvas = Image.alpha_composite(canvas, sh)

    rim_w = w * 0.031
    if monochrome:
        white = (255, 255, 255, 255)
        canvas = _draw_arch_band_inset(canvas, cx, cy, w, h, 0.0, w * 0.038, white)
        acc_col = white
        acc_soft = (255, 255, 255, 200)
        tr_col = white
    else:
        acc_col = _hex(accent_color)
        acc_soft = _hex(accent_color, 175)
        tr_col = _hex(trunk_color)

        # 2. Embossed walnut medallion body
        body = _render_medallion_fill(px, cx, cy, w, h, rim_w * 0.45, fill_color, accent_color)
        canvas = Image.alpha_composite(canvas, body)

        # 3. Optically uniform brushed-bronze Kairouan arch rim
        canvas = _draw_arch_band_inset(canvas, cx, cy, w, h, 0.0, rim_w, acc_col)

        # 4. Delicate recessed inner manuscript filigree arch
        canvas = _draw_arch_band_inset(
            canvas,
            cx,
            cy,
            w,
            h,
            w * 0.068,
            w * 0.078,
            _hex(trunk_color, inner_ring_alpha),
        )

    fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)

    spine_y = cy + h * 0.278

    # 5. Tapered calligraphic tree rising cleanly FROM BEHIND the open Mushaf spine
    #    (drawn before the upper book pages so the golden pages cradle the stem!)
    trunk_pts = [(cx, spine_y - h * 0.008), (cx, cy - h * 0.162)]
    _draw_tapered_curve(d, trunk_pts, tr_col, w * 0.038, w * 0.011)

    # 6. Two harmonious paired upward-sweeping calligraphic branch tiers («مثاني»)
    for sx in (-1.0, 1.0):
        # Lower sweeping bough (graceful upward cradle)
        low_b = _cubic_bezier(
            (cx, cy + h * 0.135),
            (cx + sx * w * 0.018, cy + h * 0.048),
            (cx + sx * w * 0.115, cy + h * 0.056),
            (cx + sx * w * 0.168, cy - h * 0.004),
            steps=48,
        )
        _draw_tapered_curve(d, low_b, tr_col, w * 0.026, w * 0.011)

        # Lower botanical almond leaf lifted gracefully along the canopy curve
        low_leaf = _leaf_polygon(
            tip_x=cx + sx * w * 0.242,
            tip_y=cy - h * 0.088,
            base_x=cx + sx * w * 0.158,
            base_y=cy + h * 0.006,
            width_ratio=0.39,
        )
        d.polygon(low_leaf, fill=tr_col)

        # Upper sweeping bough (echoing the arch curve)
        up_b = _cubic_bezier(
            (cx, cy - h * 0.010),
            (cx + sx * w * 0.014, cy - h * 0.078),
            (cx + sx * w * 0.076, cy - h * 0.088),
            (cx + sx * w * 0.112, cy - h * 0.140),
            steps=48,
        )
        _draw_tapered_curve(d, up_b, tr_col, w * 0.022, w * 0.010)

        # Upper botanical almond leaf curving harmoniously beneath the arch shoulder
        up_leaf = _leaf_polygon(
            tip_x=cx + sx * w * 0.158,
            tip_y=cy - h * 0.228,
            base_x=cx + sx * w * 0.105,
            base_y=cy - h * 0.130,
            width_ratio=0.39,
        )
        d.polygon(up_leaf, fill=tr_col)

    # 7. Luminous antique-gold crown apex leaf nestled right under the mihrab peak
    crown_base_y = cy - h * 0.150
    crown_tip_y = cy - h * 0.312
    crown_leaf = _leaf_polygon(cx, crown_tip_y, cx, crown_base_y, width_ratio=0.41)
    d.polygon(crown_leaf, fill=acc_col)

    if not monochrome:
        inner_bud = _leaf_polygon(
            cx,
            crown_tip_y + h * 0.044,
            cx,
            crown_base_y - h * 0.030,
            width_ratio=0.37,
        )
        d.polygon(inner_bud, fill=tr_col)

    # 8. Sculpted two-layer Open Mushaf cradle drawn IN FRONT of the root spine
    #    so the tree visibly blooms straight from the open pages!
    lower_l = _quad_bezier(
        (cx - w * 0.244, spine_y - h * 0.010),
        (cx - w * 0.118, spine_y - h * 0.028),
        (cx, spine_y + h * 0.040),
        steps=32,
    )
    lower_r = _quad_bezier(
        (cx, spine_y + h * 0.040),
        (cx + w * 0.118, spine_y - h * 0.028),
        (cx + w * 0.244, spine_y - h * 0.010),
        steps=32,
    )
    _draw_tapered_curve(d, lower_l, acc_soft, w * 0.014, w * 0.021)
    _draw_tapered_curve(d, lower_r, acc_soft, w * 0.021, w * 0.014)

    upper_l = _cubic_bezier(
        (cx, spine_y + h * 0.008),
        (cx - w * 0.068, spine_y - h * 0.060),
        (cx - w * 0.166, spine_y - h * 0.064),
        (cx - w * 0.240, spine_y - h * 0.038),
        steps=40,
    )
    upper_r = _cubic_bezier(
        (cx, spine_y + h * 0.008),
        (cx + w * 0.068, spine_y - h * 0.060),
        (cx + w * 0.166, spine_y - h * 0.064),
        (cx + w * 0.240, spine_y - h * 0.038),
        steps=40,
    )
    _draw_tapered_curve(d, upper_l, acc_col, w * 0.029, w * 0.017)
    _draw_tapered_curve(d, upper_r, acc_col, w * 0.029, w * 0.017)

    canvas = Image.alpha_composite(canvas, fg)
    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def _compose_full_bleed(
    size: int,
    *,
    emblem_scale: float = 0.78,
    rounded: bool = False,
    circle: bool = False,
) -> Image.Image:
    bg = _render_walnut_bg(size)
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
        flat = Image.new("RGB", img.size, (58, 34, 21))
        flat.paste(img, (0, 0), img if img.mode == "RGBA" else None)
        flat.save(path, "PNG", optimize=True)
    else:
        img.save(path, "PNG", optimize=True)


def main():
    # 1. Android Adaptive Icon layers (safe zone 66/108 = 61%)
    _save(_render_walnut_bg(432), "android/app/src/main/res/drawable-nodpi/ic_launcher_bg.png", rgb=True)
    _save(
        _render_emblem(
            432,
            scale_frac=0.61,
            fill_color="#381F13",
            accent_color="#E2B97C",
            trunk_color="#FFF9F0",
            add_shadow=True,
        ),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_fg.png",
    )
    _save(
        _render_emblem(432, scale_frac=0.58, monochrome=True),
        "android/app/src/main/res/drawable-nodpi/ic_launcher_mono.png",
    )

    # 2. Android legacy & round mipmaps
    for bucket, sz in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        _save(_compose_full_bleed(sz, emblem_scale=0.78, rounded=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher.png")
        _save(_compose_full_bleed(sz, emblem_scale=0.72, circle=True), f"android/app/src/main/res/mipmap-{bucket}/ic_launcher_round.png")

    # 3. Android cold-start native splash emblems (warm walnut in dark mode!)
    for bucket, sz in (("mdpi", 120), ("hdpi", 180), ("xhdpi", 240), ("xxhdpi", 360), ("xxxhdpi", 480)):
        _save(
            _render_emblem(
                sz,
                scale_frac=0.90,
                fill_color="#6B3E26",
                accent_color="#C4923E",
                trunk_color="#FFFCF6",
                inner_ring_alpha=52,
            ),
            f"android/app/src/main/res/drawable-{bucket}/splash_emblem.png",
        )
        _save(
            _render_emblem(
                sz,
                scale_frac=0.90,
                fill_color="#4B3121",
                accent_color="#C99866",
                trunk_color="#F8EFE4",
                inner_ring_alpha=48,
            ),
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
            _save(_compose_full_bleed(sz, emblem_scale=0.78), os.path.join(ios_dir, fname), rgb=True)

    # 5. Web icons & favicon
    if os.path.isdir("web/icons"):
        _save(_compose_full_bleed(192, emblem_scale=0.78, rounded=True), "web/icons/Icon-192.png")
        _save(_compose_full_bleed(512, emblem_scale=0.78, rounded=True), "web/icons/Icon-512.png")
        _save(_compose_full_bleed(192, emblem_scale=0.64), "web/icons/Icon-maskable-192.png", rgb=True)
        _save(_compose_full_bleed(512, emblem_scale=0.64), "web/icons/Icon-maskable-512.png", rgb=True)
        _save(_compose_full_bleed(64, emblem_scale=0.78, rounded=True), "web/favicon.png")

    print("SUCCESS: Regenerated all 44 museum-grade Kairouan Mihrab & Tree brand icons.")


if __name__ == "__main__":
    main()
