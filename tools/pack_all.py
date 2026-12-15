#!/usr/bin/env python3
"""Pack every sheet listed in art/manifest.json.

For each sheet: runs sprite_pack, writes the packed output under the character's
output_dir, and writes an <sheet>.anims.json with the named animations, so the Godot
importer can build SpriteFrames without knowing anything about the source images.

Usage (from the repo root):
  python tools/pack_all.py                 # everything
  python tools/pack_all.py --only kaia_run # one sheet

A sheet may list "sources" (several Gemini images joined left to right, frames numbered
across them) plus a "name" for its output; "source" is then the first of them.
"""
from __future__ import annotations

import argparse
import json
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from sprite_pack import pack  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


def _join_sources(paths: list[Path], cuts: dict | None = None, scales: dict | None = None) -> str:
    """Puts several Gemini images of one animation side by side (in memory, never in art/):
    Gemini draws at most 8 frames per image, so a longer cycle comes in parts.
    "source_scale": {"<file>": factor} resizes one image first, for a part Gemini drew at
    another size (the head ruler takes one median for the whole joined sheet)."""
    imgs = [cv2.imread(str(p), cv2.IMREAD_COLOR) for p in paths]
    # "cuts": {"<file>": [x, ...]} paints a thin green column at x (source px) to split two
    # frames Gemini drew touching (a boot tip over the next frame's heel).
    for p, img in zip(paths, imgs):
        for x in (cuts or {}).get(p.name, []):
            img[:, x - 2:x + 2] = (0, 255, 0)
    for k, p in enumerate(paths):
        f = (scales or {}).get(p.name, 1.0)
        if f != 1.0:
            imgs[k] = cv2.resize(imgs[k], None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
    h = max(i.shape[0] for i in imgs)
    green = (0, 255, 0)
    parts = []
    for i in imgs:
        parts.append(cv2.copyMakeBorder(i, 0, h - i.shape[0], 0, 200, cv2.BORDER_CONSTANT, value=green))
    joined = np.concatenate(parts, axis=1)
    tmp = Path(tempfile.gettempdir()) / f"archive_zero_{paths[0].stem}_joined.png"
    cv2.imwrite(str(tmp), joined)
    return str(tmp)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default=str(ROOT / "art" / "manifest.json"))
    ap.add_argument("--only", help="sheet name without extension, e.g. kaia_run")
    args = ap.parse_args()

    manifest = json.loads(Path(args.manifest).read_text())
    defaults = manifest["defaults"]
    problems = 0
    for char, spec in manifest["characters"].items():
        for sheet in spec["sheets"]:
            name = sheet.get("name") or Path(sheet["source"]).stem
            if args.only and args.only != name:
                continue
            opt = {**defaults, **{k: v for k, v in sheet.items() if k in defaults}}
            out = ROOT / spec["output_dir"] / name
            image = str(ROOT / spec["source_dir"] / sheet["source"])
            if "sources" in sheet:
                image = _join_sources([ROOT / spec["source_dir"] / s for s in sheet["sources"]],
                                      sheet.get("cuts", {}), sheet.get("source_scale", {}))
            meta = pack(image, name, str(out),
                        height=opt["height"], scale_by=opt["scale_by"], anchor=opt["anchor"],
                        fps=opt["fps"], expected=sheet.get("expected"),
                        # Per-sheet override when the head ruler is fooled (e.g. a crouch where
                        # the scarf touches the hair and the "head" reads too big).
                        head_ratio=float(sheet.get("head_ratio", 4.9)),
                        # Figures closer than this are one figure (a scarf apart from the body);
                        # lower it when Gemini draws neighbouring frames close together.
                        merge_px=int(sheet.get("merge_px", 120)))
            for anim in sheet["animations"]:
                bad = [i for i in anim["frames"] if i >= meta["frame_count"]]
                if bad:
                    meta["warnings"].append(f"animation {anim['name']} uses missing frames {bad}")
            anims = {
                "character": char,
                "sheet": f"{name}_sheet.png",
                "frame_size": meta["frame_size"],
                "pivot": meta["pivot"],
                "src_bottom": [f["src_bottom"] for f in meta["frames"]],
                "status": sheet.get("status", "ok"),
                "animations": sheet["animations"],
            }
            (out / f"{name}.anims.json").write_text(json.dumps(anims, indent=2))
            flag = "" if sheet.get("status", "ok") == "ok" else f"  [{sheet['status'].upper()}]"
            print(f"{name}: {meta['frame_count']} frames, cell {meta['frame_size'][0]}x{meta['frame_size'][1]}{flag}")
            for w in meta["warnings"]:
                problems += 1
                print("  WARNING:", w)
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
