#!/usr/bin/env python3
"""Turn a Gemini-generated sprite sheet (flat #00FF00 background) into game-ready frames.

Pipeline:
  1. Chroma key with a soft edge, plus green despill on the outline.
  2. Find every figure (connected components); small loose bits (scarf tips, sparks)
     are attached to the nearest figure. Each figure is cropped by its own pixel mask,
     so parts of a neighbouring figure inside the bounding box are dropped.
  3. Order figures in rows: top to bottom, left to right.
  4. Scale. `head` mode measures the character's head (red hair + skin) and uses it as a
     ruler, so the character has the same size across every sheet even though Gemini
     draws each image at a different scale. `max` mode fits the tallest figure to --height
     (portraits, props).
  5. Align every frame on a shared feet baseline and a horizontal anchor.
  6. Export: one PNG per frame, a single-row sheet, a JSON with frame rects and pivot,
     a preview on a checkerboard, and a looping GIF.

Usage:
  python tools/sprite_pack.py art/source/characters/kaia/kaia_run.png --name kaia_run --out build/kaia_run
Requires: pip install opencv-python numpy pillow
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import cv2
import numpy as np


def chroma_key(bgr: np.ndarray, hard: int, soft: int) -> np.ndarray:
    """Return BGRA. greenness = G - max(R, B). Above `hard` is pure background,
    below `soft` is character, in between the edge is semi-transparent."""
    b, g, r = (c.astype(np.int32) for c in cv2.split(bgr))
    greenness = g - np.maximum(r, b)
    alpha = np.clip((hard - greenness) * 255 / max(hard - soft, 1), 0, 255).astype(np.uint8)
    g_fixed = np.where(greenness > 0, np.maximum(r, b), g).astype(np.uint8)  # despill
    out = cv2.merge([b.astype(np.uint8), g_fixed, r.astype(np.uint8), alpha])
    out[alpha == 0, :3] = 0
    return out


def find_figures(alpha: np.ndarray, min_frac: float, merge_px: int):
    """Return (labels, figures). Each figure is [x, y, w, h, component_ids]."""
    mask = (alpha > 32).astype(np.uint8)
    n, labels, stats, _ = cv2.connectedComponentsWithStats(mask, connectivity=8)
    comps = [(i,) + tuple(int(v) for v in stats[i, :5]) for i in range(1, n)]
    if not comps:
        raise SystemExit("No figure found: is the background flat #00FF00?")
    biggest = max(c[5] for c in comps)
    figs = [[x, y, w, h, [i]] for i, x, y, w, h, area in comps if area >= biggest * min_frac]
    for i, x, y, w, h, area in comps:
        if area >= biggest * min_frac or area < 30:  # main figure, or JPEG noise
            continue
        cx, cy = x + w / 2, y + h / 2
        best, best_d = None, None
        for f in figs:
            fx, fy, fw, fh = f[:4]
            dx = max(fx - cx, 0, cx - (fx + fw))
            dy = max(fy - cy, 0, cy - (fy + fh))
            d = (dx * dx + dy * dy) ** 0.5
            if best_d is None or d < best_d:
                best, best_d = f, d
        if best is not None and best_d <= merge_px:
            nx, ny = min(best[0], x), min(best[1], y)
            best[2] = max(best[0] + best[2], x + w) - nx
            best[3] = max(best[1] + best[3], y + h) - ny
            best[0], best[1] = nx, ny
            best[4].append(i)
    return labels, figs


def crop_figure(bgra: np.ndarray, labels: np.ndarray, fig) -> np.ndarray:
    """Crop only the figure's own pixels; the mask is dilated 2px to keep the soft edge."""
    x, y, w, h, ids = fig
    c = bgra[y:y + h, x:x + w].copy()
    own = cv2.dilate(np.isin(labels[y:y + h, x:x + w], ids).astype(np.uint8), np.ones((5, 5), np.uint8))
    c[:, :, 3] = c[:, :, 3] * own
    c[own == 0, :3] = 0
    return c


def order_rows(figs: list) -> list:
    figs = sorted(figs, key=lambda f: f[1] + f[3] / 2)
    rows: list = []
    for f in figs:
        cy = f[1] + f[3] / 2
        if rows and abs(cy - rows[-1][0]) < f[3] * 0.5:
            rows[-1][1].append(f)
        else:
            rows.append([cy, [f]])
    return [f for _, row in rows for f in sorted(row, key=lambda f: f[0])]


def head_size(crop: np.ndarray) -> float | None:
    """Square root of the red-hair + skin area in the upper part of the figure.
    Stable across poses, so it works as a scale ruler between sheets."""
    hsv = cv2.cvtColor(np.ascontiguousarray(crop[:, :, :3]), cv2.COLOR_BGR2HSV)
    h, sat, v = (hsv[..., i].astype(int) for i in range(3))
    a = crop[:, :, 3] > 128
    hair = a & ((h <= 8) | (h >= 172)) & (sat > 110) & (v > 70)
    skin = a & (h >= 5) & (h <= 20) & (sat > 50) & (sat < 150) & (v > 150)
    m = cv2.morphologyEx((hair | skin).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    n, _, st, _ = cv2.connectedComponentsWithStats(m, 8)
    if n < 2:
        return None
    cands = [st[i] for i in range(1, n) if st[i][1] < crop.shape[0] * 0.45] or [st[i] for i in range(1, n)]
    return float(np.sqrt(max(cands, key=lambda r: r[4])[4]))


def anchor_x(alpha: np.ndarray, mode: str) -> float:
    if mode == "bbox":
        return alpha.shape[1] / 2
    h = alpha.shape[0]
    region = alpha[int(h * 0.55):] if mode == "feet" else alpha[: int(h * 0.6)]
    cols = region.astype(np.float64).sum(axis=0)
    return float((cols * np.arange(len(cols))).sum() / cols.sum()) if cols.sum() else alpha.shape[1] / 2


def checker(w: int, h: int, s: int = 16) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w]
    c = (((yy // s) + (xx // s)) % 2).astype(np.uint8)
    return np.repeat(np.where(c[..., None] == 1, 205, 160).astype(np.uint8), 3, axis=2)


def pack(image: str, name: str, out: str, height: int = 256, scale_by: str = "head",
         anchor: str = "torso", head_ratio: float = 4.9, pad: int = 8, hard: int = 90, soft: int = 30,
         min_frac: float = 0.15, merge_px: int = 120, fps: int = 10, expected: int | None = None) -> dict:
    bgr = cv2.imread(image, cv2.IMREAD_COLOR)
    if bgr is None:
        raise SystemExit(f"Cannot open {image}")
    bgra = chroma_key(bgr, hard, soft)
    labels, figs = find_figures(bgra[:, :, 3], min_frac, merge_px)
    figs = order_rows(figs)
    src = [crop_figure(bgra, labels, f) for f in figs]
    warnings: list[str] = []
    if expected is not None and len(src) != expected:
        warnings.append(f"expected {expected} frames, found {len(src)}")

    heads: list[float] = []
    if scale_by == "head":
        heads = [v for v in (head_size(c) for c in src) if v]
        if not heads:
            raise SystemExit(f"{name}: no head found in any frame; use scale_by=max")
        scale = (height / head_ratio) / float(np.median(heads))
        spread = (max(heads) - min(heads)) / float(np.median(heads)) * 100
        if spread > 25:
            warnings.append(f"head size varies {spread:.0f}% between frames (Gemini may have changed scale)")
    else:
        scale = height / max(f[3] for f in figs)

    crops = [cv2.resize(c, (max(1, round(c.shape[1] * scale)), max(1, round(c.shape[0] * scale))),
                        interpolation=cv2.INTER_AREA) for c in src]
    anchors = [anchor_x(c[:, :, 3], anchor) for c in crops]
    left = max(anchors)
    right = max(c.shape[1] - a for c, a in zip(crops, anchors))
    cell_w = int(np.ceil(left + right)) + 2 * pad
    cell_h = max(c.shape[0] for c in crops) + 2 * pad
    pivot = (int(round(left)) + pad, cell_h - pad)

    outp = Path(out)
    (outp / "frames").mkdir(parents=True, exist_ok=True)
    sheet = np.zeros((cell_h, cell_w * len(crops), 4), np.uint8)
    for i, (c, a) in enumerate(zip(crops, anchors)):
        cell = np.zeros((cell_h, cell_w, 4), np.uint8)
        ox, oy = int(round(pivot[0] - a)), pivot[1] - c.shape[0]
        cell[oy:oy + c.shape[0], ox:ox + c.shape[1]] = c
        cv2.imwrite(str(outp / "frames" / f"{name}_{i:02d}.png"), cell)
        sheet[:, i * cell_w:(i + 1) * cell_w] = cell
    cv2.imwrite(str(outp / f"{name}_sheet.png"), sheet)

    meta = {
        "name": name,
        "source": Path(image).name,
        "frame_size": [cell_w, cell_h],
        "frame_count": len(crops),
        "pivot": {"x": pivot[0], "y": pivot[1], "note": "y is the feet baseline"},
        "scale_from_source": round(scale, 5),
        "fps": fps,
        "facing": "right",
        "frames": [{"index": i, "x": i * cell_w, "y": 0, "w": cell_w, "h": cell_h,
                    "src_bottom": round((f[1] + f[3]) * scale, 2)} for i, f in enumerate(figs)],
        "warnings": warnings,
    }
    (outp / f"{name}.json").write_text(json.dumps(meta, indent=2))

    bg = checker(sheet.shape[1], sheet.shape[0])
    al = sheet[:, :, 3:4].astype(np.float32) / 255
    prev = (sheet[:, :, :3] * al + bg * (1 - al)).astype(np.uint8)
    cv2.line(prev, (0, pivot[1]), (prev.shape[1], pivot[1]), (0, 0, 255), 1)
    for i in range(len(crops)):
        cv2.line(prev, (i * cell_w + pivot[0], 0), (i * cell_w + pivot[0], cell_h), (255, 120, 0), 1)
        cv2.rectangle(prev, (i * cell_w, 0), ((i + 1) * cell_w - 1, cell_h - 1), (90, 90, 90), 1)
    cv2.imwrite(str(outp / f"{name}_preview.png"), prev)

    try:
        from PIL import Image
        bgc = checker(cell_w, cell_h)
        frames = []
        for i in range(len(crops)):
            cell = sheet[:, i * cell_w:(i + 1) * cell_w]
            ca = cell[:, :, 3:4].astype(np.float32) / 255
            frames.append(Image.fromarray(cv2.cvtColor((cell[:, :, :3] * ca + bgc * (1 - ca)).astype(np.uint8),
                                                       cv2.COLOR_BGR2RGB)))
        frames[0].save(outp / f"{name}.gif", save_all=True, append_images=frames[1:],
                       duration=int(1000 / fps), loop=0)
    except ImportError:
        pass
    return meta


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("image")
    ap.add_argument("--name", required=True)
    ap.add_argument("--out", default="build")
    ap.add_argument("--height", type=int, default=256, help="standing character height in game, px")
    ap.add_argument("--scale-by", choices=["head", "max"], default="head")
    ap.add_argument("--anchor", choices=["feet", "torso", "bbox"], default="torso")
    ap.add_argument("--head-ratio", type=float, default=4.9, help="standing height / measured head size")
    ap.add_argument("--fps", type=int, default=10)
    ap.add_argument("--expected", type=int)
    a = ap.parse_args()
    meta = pack(a.image, a.name, a.out, a.height, a.scale_by, a.anchor, a.head_ratio, fps=a.fps, expected=a.expected)
    print(f"{meta['name']}: {meta['frame_count']} frames, cell {meta['frame_size'][0]}x{meta['frame_size'][1]}, "
          f"scale {meta['scale_from_source']}")
    for w in meta["warnings"]:
        print("  WARNING:", w)


if __name__ == "__main__":
    main()
