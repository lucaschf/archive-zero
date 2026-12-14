"""Write one Godot scene per walkable environment piece (platform slabs, and props Kaia can stand on).

Reads assets/environments/<env>/environment.json (from env_pack.py) and writes
scenes/levels/<env>/<piece>.tscn: a StaticBody2D whose origin sits on the drawn
walkable surface, centred on the solid span, with a collider matching that span.

  <piece>.tscn        one-way collider PLATFORM_THICKNESS px tall (jump up through it)
  <piece>_solid.tscn  solid collider from the surface down to the drawn bottom (at least
                      SOLID_THICKNESS px), so tall pieces block their whole height, with a "ledge" Marker2D at
                      each end of the top so Kaia can hang from it and climb up

Output is deterministic. Usage: .venv/Scripts/python tools/env_scenes.py
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM_THICKNESS = 24
SOLID_THICKNESS = 110
PIECE_ASSETS = ("ruins_platforms", "ruins_platforms_2", "ruins_interior", "ruins_freight_yard", "ruins_props",
                "ruins_dressing", "ruins_residential_dressing")
NOT_PIECES = ("ground_floor",)  # walkable, but drawn as the level's street by level_builder.ground()


def pascal(name: str) -> str:
    return "".join(p.capitalize() for p in name.split("_"))


def scene(tex_path: str, node: str, entry: dict, solid: bool) -> str:
    x0, x1 = entry["walk_span"]
    width = x1 - x0
    cx = (x0 + x1) / 2
    top = entry["walk_top"]
    t = max(SOLID_THICKNESS, entry["size"][1] - top) if solid else PLATFORM_THICKNESS
    lines = [
        "[gd_scene format=3]",
        "",
        f'[ext_resource type="Texture2D" path="{tex_path}" id="1_tex"]',
        "",
        '[sub_resource type="RectangleShape2D" id="Shape_walk"]',
        f"size = Vector2({width}, {t})",
        "",
        f'[node name="{node}" type="StaticBody2D"]',
        "",
        '[node name="Sprite" type="Sprite2D" parent="."]',
        f"position = Vector2({-cx:g}, {-top})",
        'texture = ExtResource("1_tex")',
        "centered = false",
        "",
        '[node name="Shape" type="CollisionShape2D" parent="."]',
        f"position = Vector2(0, {t / 2:g})",
        'shape = SubResource("Shape_walk")',
    ]
    if not solid:
        lines.append("one_way_collision = true")
    else:
        # Solid pieces can be hung from: one ledge corner at each end of the walkable top.
        for side, x in (("Left", x0 - cx), ("Right", x1 - cx)):
            lines += ["", f'[node name="Ledge{side}" type="Marker2D" parent="." groups=["ledge"]]',
                      f"position = Vector2({x:g}, 0)"]
    return "\n".join(lines) + "\n"


def main() -> None:
    for env_dir in sorted((ROOT / "assets" / "environments").iterdir()):
        meta_path = env_dir / "environment.json"
        if not meta_path.exists():
            continue
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
        out = ROOT / "scenes" / "levels" / env_dir.name
        out.mkdir(parents=True, exist_ok=True)
        for asset_name in PIECE_ASSETS:
            asset = meta["assets"].get(asset_name)
            if not asset:
                continue
            for name, entry in asset["sprites"].items():
                if "walk_top" not in entry or name in NOT_PIECES:
                    continue
                tex = f"res://assets/environments/{env_dir.name}/{entry['file']}"
                for solid in (False, True):
                    fname = f"{name}_solid.tscn" if solid else f"{name}.tscn"
                    node = pascal(name) + ("Solid" if solid else "")
                    (out / fname).write_text(scene(tex, node, entry, solid), encoding="utf-8", newline="\n")
                    print(f"{env_dir.name}/{fname}: walk {entry['walk_span']} top {entry['walk_top']}")


if __name__ == "__main__":
    main()
