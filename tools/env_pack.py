#!/usr/bin/env python3
"""Turn Gemini environment art (art/manifest.json "environments") into game assets.

Tile sheets
  A grid of square tiles on flat #00FF00. Each tile is found as a connected component,
  ordered in rows, made seamless where the manifest asks for it, scaled to `tile_size`
  and written as one atlas (columns x rows, no gaps) for the Godot TileSet builder.
  - "opaque": the tile fills its square (ground, walls). Alpha is forced to 255 except
    where the art has real holes (keyed green inside the tile).
  - "platform": only the slab at the top of the square is kept; anything below the slab
    near the square's border (Gemini's faint cell outline) is erased.
  - "seamless": "x", "y" or "xy". Done with a wrap cross-fade on the source crop: the
    last band is blended into the first one and cut off, so the right edge flows into
    the left edge.

Parallax layers
  Wide images. "opaque" layers (sky) are kept whole; the others are keyed, cropped to
  their content from the top and keep the bottom edge as the baseline. Every layer is
  made horizontally seamless the same way and scaled by `scale`. Optional "crop_x": [x0, x1]
  (source px) cuts the layer where both ends match, and "wrap" sets the cross-fade width
  (fraction of the width, default 0.12): a wide fade over different silhouettes ghosts.

Writes <output_dir>/<name>.png plus <name>_preview.png (checkerboard, tiled twice side by
side so seams are visible) and <output_dir>/environment.json with sizes for Godot.

Usage: .venv/Scripts/python tools/env_pack.py [--only ruins]
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import cv2
import numpy as np

from sprite_pack import checker, chroma_key, crop_figure, find_figures, order_rows

ROOT = Path(__file__).resolve().parents[1]
HARD, SOFT = 90, 30


def wrap_x(img: np.ndarray, frac: float) -> np.ndarray:
    """Cross-fade the last `frac` of the width into the first, then drop it."""
    w = img.shape[1]
    b = max(2, int(w * frac))
    t = np.linspace(0.0, 1.0, b, dtype=np.float32)[None, :, None]
    out = img[:, : w - b].astype(np.float32)
    out[:, :b] = img[:, w - b:].astype(np.float32) * (1 - t) + img[:, :b].astype(np.float32) * t
    return np.clip(out + 0.5, 0, 255).astype(np.uint8)


def wrap_y(img: np.ndarray, frac: float) -> np.ndarray:
    return wrap_x(img.transpose(1, 0, 2), frac).transpose(1, 0, 2)


def seam_error(img: np.ndarray) -> tuple[float, float]:
    """Mean colour jump across the wrap seams, x then y (0 = perfect)."""
    f = img[:, :, :3].astype(np.float32)
    return float(np.abs(f[:, 0] - f[:, -1]).mean()), float(np.abs(f[0] - f[-1]).mean())


def preview(img: np.ndarray, path: Path, repeat: int = 2) -> None:
    tiled = np.concatenate([img] * repeat, axis=1)
    a = tiled[:, :, 3:4].astype(np.float32) / 255
    bg = checker(tiled.shape[1], tiled.shape[0])
    cv2.imwrite(str(path), (tiled[:, :, :3] * a + bg * (1 - a)).astype(np.uint8))


def _sheet_figures(path: Path) -> tuple[np.ndarray, list]:
    bgra = chroma_key(cv2.imread(str(path), cv2.IMREAD_COLOR), HARD, SOFT)
    _, figs = find_figures(bgra[:, :, 3], 0.15, 40)
    return bgra, order_rows(figs)


def pack_tiles(src: Path, spec: dict, out: Path, warnings: list[str]) -> dict:
    """Tiles come from the main sheet in order; a tile with "source" comes from that
    extra sheet instead (in order within it), e.g. a sheet of ground variations."""
    tiles_spec: list[dict] = spec["tiles"]
    sheets: dict[str, tuple[np.ndarray, list]] = {}
    by_source: dict[str, list[int]] = {}
    for i, ts in enumerate(tiles_spec):
        by_source.setdefault(ts.get("source", spec["source"]), []).append(i)
    picks: dict[int, tuple[str, list]] = {}
    for name, idxs in by_source.items():
        sheets[name] = _sheet_figures(src.parent / name)
        figs = sheets[name][1]
        if len(figs) != len(idxs):
            warnings.append(f"{spec['name']}/{name}: expected {len(idxs)} tiles, found {len(figs)}")
        for i, fig in zip(idxs, figs):
            picks[i] = (name, fig)
    size = int(spec["tile_size"])
    cols = int(spec["columns"])
    rows = (len(tiles_spec) + cols - 1) // cols
    atlas = np.zeros((rows * size, cols * size, 4), np.uint8)
    report = []
    by_name: dict[str, np.ndarray] = {}
    # Source size of one tile square per sheet, from the tiles that fill their square.
    src_tile: dict[str, float] = {}
    for name, (_, figs) in sheets.items():
        full = [picks[i][1][2] for i in by_source[name] if i in picks and tiles_spec[i].get("kind", "opaque") == "opaque"]
        src_tile[name] = float(np.median(full)) if full else float(max(f[2] for f in figs))
    for i, ts in enumerate(tiles_spec):
        if i not in picks:
            continue
        name, fig = picks[i]
        bgra = sheets[name][0]
        x, y, w, h = fig[:4]
        inset = max(2, int(min(w, h) * 0.01))  # drop the keyed fringe on the border
        crop = bgra[y + inset:y + h - inset, x + inset:x + w - inset].copy()
        kind = ts.get("kind", "opaque")
        if kind == "opaque":
            solid = crop[:, :, 3] > 0
            crop[solid, 3] = 255
        elif kind == "platform":
            a = crop[:, :, 3] > 128
            filled = np.where(a.mean(axis=1) > 0.5)[0]
            bottom = int(filled.max()) + 1 if len(filled) else crop.shape[0] // 3
            band = max(3, int(crop.shape[1] * 0.04))
            below = np.zeros(a.shape, bool)
            below[bottom:, :] = True
            border = np.zeros(a.shape, bool)
            border[:, :band] = border[:, -band:] = True
            border[-band:, :] = True
            crop[below & border] = 0
        seam = ts.get("seamless", "")
        if "x" in seam:
            crop = wrap_x(crop, 0.12)
        if "y" in seam:
            crop = wrap_y(crop, 0.12)
        if kind == "platform":
            # Same scale as the full tiles, top-aligned; ends hug the side facing the middle.
            k = size / src_tile[name]
            pw = min(size, max(1, round(crop.shape[1] * k)))
            if "x" in seam:
                pw = size  # repeating piece: fill the width exactly
            ph = min(size, max(1, round(crop.shape[0] * k)))
            piece = cv2.resize(crop, (pw, ph), interpolation=cv2.INTER_AREA)
            tile = np.zeros((size, size, 4), np.uint8)
            align = ts.get("align", "left")
            x0 = size - pw if align == "right" else (size - pw) // 2 if align == "center" else 0
            tile[:ph, x0:x0 + pw] = piece
        else:
            tile = cv2.resize(crop, (size, size), interpolation=cv2.INTER_AREA)
        base_name = ts.get("edge_match")
        if base_name:
            # Variation: fade the left/right bands into the base tile so it can sit next
            # to the base or any other variation without a seam.
            base = by_name[base_name].astype(np.float32)
            band = max(4, size // 8)
            t = np.linspace(0.0, 1.0, band, dtype=np.float32)[None, :, None]
            f = tile.astype(np.float32)
            f[:, :band] = base[:, :band] * (1 - t) + f[:, :band] * t
            f[:, -band:] = base[:, -band:] * t[:, ::-1] + f[:, -band:] * (1 - t[:, ::-1])
            tile = np.clip(f + 0.5, 0, 255).astype(np.uint8)
        by_name[ts["name"]] = tile
        r, c = divmod(i, cols)
        atlas[r * size:(r + 1) * size, c * size:(c + 1) * size] = tile
        ex, ey = seam_error(tile)
        report.append({"name": ts["name"], "cell": [c, r], "kind": kind, "seam_x": round(ex, 1),
                       "seam_y": round(ey, 1)})
        limit = 25.0
        if "x" in seam and ex > limit:
            warnings.append(f"{ts['name']}: horizontal seam error {ex:.1f}")
        if "y" in seam and ey > limit:
            warnings.append(f"{ts['name']}: vertical seam error {ey:.1f}")
    cv2.imwrite(str(out / f"{spec['name']}.png"), atlas)
    # Preview: each tile repeated 3x horizontally so seams show up.
    strip = np.concatenate([np.concatenate([atlas[r * size:(r + 1) * size, c * size:(c + 1) * size]] * 3, axis=1)
                            for r in range(rows) for c in range(cols)], axis=0)
    preview(strip, out / f"{spec['name']}_preview.png", repeat=1)
    return {"type": "tiles", "file": f"{spec['name']}.png", "tile_size": size, "columns": cols, "rows": rows,
            "tiles": report}


def pack_sprites(src: Path, spec: dict, out: Path, warnings: list[str]) -> dict:
    """Whole hand-painted pieces (platforms, wall sections, props): one PNG each.

    Figures are read in row order and matched to spec["sprites"]. Every piece is
    scaled by spec["scale"]. A piece with "walk": true also gets its walkable top
    (first row where the middle 60% is solid) and the solid span on that row, so
    the game can put a collider exactly on the drawn surface ("walk_top_min" skips
    railings or chains above it). A piece may override "scale". "seamless": "x"
    cross-fades the ends so the piece repeats horizontally.
    """
    bgra = chroma_key(cv2.imread(str(src), cv2.IMREAD_COLOR), HARD, SOFT)
    labels, figs = find_figures(bgra[:, :, 3], float(spec.get("min_frac", 0.01)), 30)
    figs = order_rows(figs)
    items: list[dict] = spec["sprites"]
    if len(figs) != len(items):
        warnings.append(f"{spec['name']}: expected {len(items)} pieces, found {len(figs)}")
    k = float(spec.get("scale", 1.0))
    sub = out / spec["name"]
    sub.mkdir(parents=True, exist_ok=True)
    report: dict = {}
    previews = []
    for fig, it in zip(figs, items):
        img = crop_figure(bgra, labels, fig)
        if "x" in it.get("seamless", ""):
            img = wrap_x(img, 0.06)
        ki = float(it.get("scale", k))  # per-piece override when Gemini/ChatGPT drew it off-scale
        w = max(1, round(img.shape[1] * ki))
        h = max(1, round(img.shape[0] * ki))
        img = cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA)
        cv2.imwrite(str(sub / f"{it['name']}.png"), img)
        entry: dict = {"file": f"{spec['name']}/{it['name']}.png", "size": [w, h]}
        if it.get("walk"):
            a = img[:, :, 3] > 128
            cov = a[:, w // 5: 4 * w // 5].mean(axis=1)
            skip = int(it.get("walk_top_min", 0))  # ignore railings or chains drawn above the surface
            top = skip + int(np.argmax(cov[skip:] > 0.6))
            row = np.where(a[min(h - 1, top + 6)])[0]
            entry["walk_top"] = top
            entry["walk_span"] = [int(row.min()), int(row.max()) + 1] if len(row) else [0, w]
        if it.get("seamless"):
            entry["seam_x"] = round(seam_error(img)[0], 1)
        report[it["name"]] = entry
        previews.append(img)
    pw = max(p.shape[1] for p in previews)
    sheet = np.concatenate([np.pad(p, ((0, 8), (0, pw - p.shape[1]), (0, 0))) for p in previews], axis=0)
    preview(sheet, out / f"{spec['name']}_preview.png", repeat=1)
    return {"type": "sprites", "scale": k, "sprites": report}


def pack_layer(src: Path, spec: dict, out: Path, warnings: list[str]) -> dict:
    bgr = cv2.imread(str(src), cv2.IMREAD_COLOR)
    if spec.get("opaque"):
        img = cv2.cvtColor(bgr, cv2.COLOR_BGR2BGRA)
    else:
        img = chroma_key(bgr, HARD, SOFT)
        rows = np.where((img[:, :, 3] > 16).any(axis=1))[0]
        if len(rows) == 0:
            raise SystemExit(f"{spec['name']}: nothing left after keying")
        img = img[max(0, rows.min() - 4):]
        # Bottom rows must be solid so the layer has a clean baseline.
        if (img[-1, :, 3] > 128).mean() < 0.9:
            warnings.append(f"{spec['name']}: bottom edge is not solid ({(img[-1, :, 3] > 128).mean():.0%})")
    if "crop_x" in spec:
        # Cut where both ends look alike, so a short cross-fade is enough.
        x0, x1 = spec["crop_x"]
        img = img[:, x0:x1]
    img = wrap_x(img, float(spec.get("wrap", 0.12)))
    s = float(spec.get("scale", 1.0))
    img = cv2.resize(img, (round(img.shape[1] * s), round(img.shape[0] * s)), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(out / f"{spec['name']}.png"), img)
    preview(img, out / f"{spec['name']}_preview.png")
    ex, _ = seam_error(img)
    return {"type": "layer", "file": f"{spec['name']}.png", "size": [img.shape[1], img.shape[0]],
            "scroll": spec.get("scroll", 0.5), "seam_x": round(ex, 1)}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default=str(ROOT / "art" / "manifest.json"))
    ap.add_argument("--only", help="environment name")
    args = ap.parse_args()
    manifest = json.loads(Path(args.manifest).read_text(encoding="utf-8"))
    problems = 0
    for env, spec in manifest.get("environments", {}).items():
        if args.only and args.only != env:
            continue
        out = ROOT / spec["output_dir"]
        out.mkdir(parents=True, exist_ok=True)
        src_dir = ROOT / spec["source_dir"]
        meta: dict = {"environment": env, "assets": {}}
        warnings: list[str] = []
        for item in spec["assets"]:
            src = src_dir / item["source"]
            if item["type"] == "tiles":
                meta["assets"][item["name"]] = pack_tiles(src, item, out, warnings)
            elif item["type"] == "sprites":
                meta["assets"][item["name"]] = pack_sprites(src, item, out, warnings)
            else:
                meta["assets"][item["name"]] = pack_layer(src, item, out, warnings)
            print(f"{env}/{item['name']}: {json.dumps({k: v for k, v in meta['assets'][item['name']].items() if k not in ('tiles', 'sprites')})}")
        (out / "environment.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8", newline="\n")
        for w in warnings:
            problems += 1
            print(f"  WARNING {w}")
    raise SystemExit(1 if problems else 0)


if __name__ == "__main__":
    main()
