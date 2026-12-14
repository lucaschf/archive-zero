#!/usr/bin/env python3
"""Cut a VFX or UI sheet (flat #00FF00 background) into one PNG per item.

Each item is keyed with the same chroma key as the character packer, cropped by its own
mask (loose sparks are attached to the nearest item) and scaled so its largest side
matches the size given in the manifest.

Manifest (art/manifest.json, "vfx"):
  {"source": "vfx/bullet_vfx.png", "items": [{"name": "bullet_kaia", "size": 110}, ...]}
Items are listed left to right. Output: assets/vfx/<name>.png

UI sheets (manifest "ui") use the same entry format plus:
  "group_px": parts closer than this many px form one item (pause bars, icon sparks);
              items are then read row by row, top to bottom, left to right
  "out":      output folder under assets/ (default "ui")
An item's "size" is the largest side of the output in px.

Animation strips (manifest "vfx" entries with "strip" instead of "items"):
  {"source": "vfx/grenade_explosion.jpg", "strip": {"name": "grenade_explosion",
   "frames": 7, "height": 512}}
The figures, left to right, become the frames of one horizontal sheet
assets/vfx/<name>.png: one scale for all (the tallest frame gets "height" px), equal
cells as wide as the widest frame, each frame centred and standing on the cell's bottom.

Usage: python tools/vfx_pack.py
"""
from __future__ import annotations

import json
from pathlib import Path

import cv2
import numpy as np

from sprite_pack import chroma_key, crop_figure, find_figures, order_rows

ROOT = Path(__file__).resolve().parent.parent


def group_figures(alpha: np.ndarray, group_px: int):
    """Items = connected parts of the mask dilated by group_px, ordered in rows.
    Returns (labels, figures) in the find_figures format."""
    mask = (alpha > 32).astype(np.uint8)
    n, labels, stats, _ = cv2.connectedComponentsWithStats(mask, connectivity=8)
    grown = cv2.dilate(mask, np.ones((group_px, group_px), np.uint8))
    gn, glabels = cv2.connectedComponents(grown, connectivity=8)
    figs: dict[int, list] = {}
    for i in range(1, n):
        x, y, w, h, area = (int(v) for v in stats[i])
        if area < 30:  # JPEG noise
            continue
        g = int(glabels[y + h // 2, x + w // 2]) or int(glabels[labels == i][0])
        f = figs.setdefault(g, [x, y, w, h, []])
        nx, ny = min(f[0], x), min(f[1], y)
        f[2] = max(f[0] + f[2], x + w) - nx
        f[3] = max(f[1] + f[3], y + h) - ny
        f[0], f[1] = nx, ny
        f[4].append(i)
    return labels, order_rows(list(figs.values()))


def pack_sheet(entry: dict, kind: str) -> None:
    src = ROOT / "art" / "source" / entry["source"]
    bgra = chroma_key(cv2.imread(str(src)), hard=int(entry.get("hard", 90)), soft=int(entry.get("soft", 40)))
    if "strip" in entry:
        pack_strip(entry, bgra)
        return
    if "group_px" in entry:
        labels, figs = group_figures(bgra[:, :, 3], int(entry["group_px"]))
    else:
        labels, figs = find_figures(bgra[:, :, 3], min_frac=0.15, merge_px=int(entry.get("merge_px", 140)))
        figs.sort(key=lambda f: f[0])
    items = entry["items"]
    if len(figs) != len(items):
        raise SystemExit(f"{src.name}: found {len(figs)} items, manifest lists {len(items)}")
    out_dir = ROOT / "assets" / entry.get("out", kind)
    out_dir.mkdir(parents=True, exist_ok=True)
    for fig, item in zip(figs, items):
        crop = crop_figure(bgra, labels, fig)
        h, w = crop.shape[:2]
        k = float(item["size"]) / max(w, h)
        crop = cv2.resize(crop, (max(1, round(w * k)), max(1, round(h * k))), interpolation=cv2.INTER_AREA)
        crop = np.pad(crop, ((2, 2), (2, 2), (0, 0)))  # room for linear filtering at the edges
        cv2.imwrite(str(out_dir / f"{item['name']}.png"), crop)
        print(f"{item['name']}: {crop.shape[1]}x{crop.shape[0]}")


def strip_columns(alpha: np.ndarray, frames: int) -> list[tuple[int, int]]:
    """Column ranges of the frames: runs of non-empty columns, the closest runs merged
    until there are `frames` of them (smoke puffs and debris join their frame)."""
    used = (alpha > 32).sum(axis=0) > 2
    runs: list[list[int]] = []
    for x, on in enumerate(used):
        if on and runs and runs[-1][1] == x:
            runs[-1][1] = x + 1
        elif on:
            runs.append([x, x + 1])
    while len(runs) > frames:
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = int(np.argmin(gaps))
        runs[i] = [runs[i][0], runs[i + 1][1]]
        del runs[i + 1]
    if len(runs) != frames:
        raise SystemExit(f"found {len(runs)} frames, manifest says {frames}")
    return [(a, b) for a, b in runs]


def pack_strip(entry: dict, bgra: np.ndarray) -> None:
    strip = entry["strip"]
    crops = []
    for x0, x1 in strip_columns(bgra[:, :, 3], int(strip["frames"])):
        part = bgra[:, x0:x1]
        rows = np.where((part[:, :, 3] > 32).any(axis=1))[0]
        crops.append(part[rows[0]:rows[-1] + 1])
    k = float(strip["height"]) / max(c.shape[0] for c in crops)
    crops = [cv2.resize(c, (max(1, round(c.shape[1] * k)), max(1, round(c.shape[0] * k))),
                        interpolation=cv2.INTER_AREA) for c in crops]
    cell_w = max(c.shape[1] for c in crops) + 4
    cell_h = int(strip["height"]) + 4
    sheet = np.zeros((cell_h, cell_w * len(crops), 4), np.uint8)
    for i, c in enumerate(crops):
        h, w = c.shape[:2]
        x = i * cell_w + (cell_w - w) // 2
        y = cell_h - 2 - h
        sheet[y:y + h, x:x + w] = c
    out_dir = ROOT / "assets" / entry.get("out", "vfx")
    out_dir.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(out_dir / f"{strip['name']}.png"), sheet)
    print(f"{strip['name']}: {len(crops)} frames of {cell_w}x{cell_h}")


def main() -> None:
    manifest = json.loads((ROOT / "art" / "manifest.json").read_text(encoding="utf-8"))
    for kind in ("vfx", "ui"):
        for entry in manifest.get(kind, []):
            pack_sheet(entry, kind)


if __name__ == "__main__":
    main()
