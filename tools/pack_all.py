#!/usr/bin/env python3
"""Pack every sheet listed in art/manifest.json.

For each sheet: runs sprite_pack, writes the packed output under the character's
output_dir, and writes an <sheet>.anims.json with the named animations, so the Godot
importer can build SpriteFrames without knowing anything about the source images.

Usage (from the repo root):
  python tools/pack_all.py                 # everything
  python tools/pack_all.py --only kaia_run # one sheet
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from sprite_pack import pack  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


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
            name = Path(sheet["source"]).stem
            if args.only and args.only != name:
                continue
            opt = {**defaults, **{k: v for k, v in sheet.items() if k in defaults}}
            out = ROOT / spec["output_dir"] / name
            meta = pack(str(ROOT / spec["source_dir"] / sheet["source"]), name, str(out),
                        height=opt["height"], scale_by=opt["scale_by"], anchor=opt["anchor"],
                        fps=opt["fps"], expected=sheet.get("expected"),
                        # Per-sheet override when the head ruler is fooled (e.g. a crouch where
                        # the scarf touches the hair and the "head" reads too big).
                        head_ratio=float(sheet.get("head_ratio", 4.9)))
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
