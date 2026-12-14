#!/usr/bin/env python3
"""Cut a VFX sheet (flat #00FF00 background, items in one row) into one PNG per item.

Each item is keyed with the same chroma key as the character packer, cropped by its own
mask (loose sparks are attached to the nearest item) and scaled so its largest side
matches the size given in the manifest.

Manifest (art/manifest.json, "vfx"):
  {"source": "vfx/bullet_vfx.png", "items": [{"name": "bullet_kaia", "size": 110}, ...]}
Items are listed left to right. Output: assets/vfx/<name>.png

Usage: python tools/vfx_pack.py
"""
from __future__ import annotations

import json
from pathlib import Path

import cv2
import numpy as np

from sprite_pack import chroma_key, crop_figure, find_figures

ROOT = Path(__file__).resolve().parent.parent


def pack_sheet(entry: dict) -> None:
    src = ROOT / "art" / "source" / entry["source"]
    bgra = chroma_key(cv2.imread(str(src)), hard=int(entry.get("hard", 90)), soft=int(entry.get("soft", 40)))
    labels, figs = find_figures(bgra[:, :, 3], min_frac=0.15, merge_px=int(entry.get("merge_px", 140)))
    figs.sort(key=lambda f: f[0])
    items = entry["items"]
    if len(figs) != len(items):
        raise SystemExit(f"{src.name}: found {len(figs)} items, manifest lists {len(items)}")
    out_dir = ROOT / "assets" / "vfx"
    out_dir.mkdir(parents=True, exist_ok=True)
    for fig, item in zip(figs, items):
        crop = crop_figure(bgra, labels, fig)
        h, w = crop.shape[:2]
        k = float(item["size"]) / max(w, h)
        crop = cv2.resize(crop, (max(1, round(w * k)), max(1, round(h * k))), interpolation=cv2.INTER_AREA)
        crop = np.pad(crop, ((2, 2), (2, 2), (0, 0)))  # room for linear filtering at the edges
        cv2.imwrite(str(out_dir / f"{item['name']}.png"), crop)
        print(f"{item['name']}: {crop.shape[1]}x{crop.shape[0]}")


def main() -> None:
    manifest = json.loads((ROOT / "art" / "manifest.json").read_text(encoding="utf-8"))
    for entry in manifest.get("vfx", []):
        pack_sheet(entry)


if __name__ == "__main__":
    main()
