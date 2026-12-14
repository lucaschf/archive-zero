"""Small writer for level scenes (.tscn) made of whole ruins pieces.

Each level is a Python script in tools/levels/ that describes its layout with these helpers;
running it rewrites scenes/levels/<act>/<level>.tscn. Positions are world pixels, y grows down,
the street floor is at GROUND.
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GROUND = 900
PIECE = "res://scenes/levels/ruins/{}.tscn"
TEX = "res://assets/environments/ruins/{}.png"
DIM = "Color(0.42, 0.34, 0.33, 1)"  # street facades behind the play area: dark, so their ledges don't read as platforms
BACK = "Color(0.58, 0.48, 0.46, 1)"  # props pushed behind the play plane: nothing to stand on or use
BACK_SCALE = 0.85
BACK_RISE = 14  # back props stand a little up the street surface, as if further away
WALL_W, WALL_H = 437, 443  # interior wall section
LADDER_W, LADDER_H = 139, 265  # interior ladder section
LADDER_TOP_RAIL = 50
STOREY = 660  # floor to floor inside a building: a 372 px slab and 288 px of headroom
SLAB_DEPTH = 372
PLUG_H = 425  # interior column art  # rails stick out this far above the floor they lead to


def v(x: float, y: float) -> str:
    return f"Vector2({x:g}, {y:g})"


def piece_metrics(kind: str) -> tuple[int, int, int, float]:
    """(width, height, walk top, walk span center) of a walkable piece, from environment.json."""
    meta = json.loads((ROOT / "assets/environments/ruins/environment.json").read_text(encoding="utf-8"))
    for asset in meta["assets"].values():
        entry = asset.get("sprites", {}).get(kind)
        if entry and "walk_top" in entry:
            x0, x1 = entry["walk_span"]
            return entry["size"][0], entry["size"][1], entry["walk_top"], (x0 + x1) / 2
    raise KeyError(f"{kind}: no walkable piece of that name")


class Level:
    def __init__(self, name: str, title_key: str, end: float) -> None:
        self.end = end
        self.ext: list[str] = []
        self.sub: list[str] = []
        self.nodes: list[str] = []
        self.ids: dict[str, str] = {}
        self.nodes.append(f'[node name="{name}" type="Node2D"]\nscript = '
                          + self.res("Script", "res://scripts/levels/level.gd")
                          + f'\ntitle_key = "{title_key}"' + "{ROOT_PROPS}")
        self.root_props: dict[str, str] = {}

    # --- raw scene text -------------------------------------------------------------------

    def res(self, kind: str, path: str) -> str:
        if path not in self.ids:
            self.ids[path] = f"{len(self.ids) + 1}_{Path(path).stem}"
            self.ext.append(f'[ext_resource type="{kind}" path="{path}" id="{self.ids[path]}"]')
        return f'ExtResource("{self.ids[path]}")'

    def rect(self, name: str, w: float, h: float) -> str:
        self.sub.append(f'[sub_resource type="RectangleShape2D" id="{name}"]\nsize = Vector2({w:g}, {h:g})')
        return f'SubResource("{name}")'

    def node(self, name: str, parent: str = ".", type_: str | None = None, instance: str | None = None,
             groups: list[str] | None = None, **props: str) -> None:
        head = f'[node name="{name}"'
        if type_:
            head += f' type="{type_}"'
        head += f' parent="{parent}"'
        if instance:
            head += f" instance={instance}"
        if groups:
            head += " groups=[" + ", ".join(f'"{g}"' for g in groups) + "]"
        self.nodes.append("\n".join([head + "]"] + [f"{k} = {val}" for k, val in props.items()]))

    # --- building blocks ------------------------------------------------------------------

    def piece(self, name: str, kind: str, x: float, top: float, parent: str = "Geometry") -> None:
        """A ruins piece scene; x is its center, top its walkable surface."""
        self.node(name, parent, instance=self.res("PackedScene", PIECE.format(kind)), position=v(x, top))

    def sprite(self, name: str, tex: str, x: float, y: float, parent: str, h: float | None = None,
               flip: bool = False, corner: bool = False, modulate: str | None = None,
               scale: float | None = None, z: int | None = None) -> None:
        props = {"position": v(x, y), "texture": self.res("Texture2D", TEX.format(tex))}
        if modulate:
            props = {"modulate": modulate, **props}
        if z is not None:
            props = {"z_index": str(z), **props}
        if scale is not None:
            props["scale"] = v(scale, scale)
        if corner:
            props["centered"] = "false"
        elif h is not None:
            props["offset"] = v(0, -h / 2)  # origin on the floor
        if flip:
            props["flip_h"] = "true"
        self.node(name, parent, "Sprite2D", **props)

    def background(self, modulate: str | None = None) -> None:
        """The shared sky and far city; `modulate` tints them for another time of day."""
        extra = {"modulate": modulate} if modulate else {}
        self.node("RuinsBackground", instance=self.res("PackedScene", "res://scenes/levels/ruins_background.tscn"),
                  **extra)

    def facades(self, items: list[tuple[str, float, float]]) -> None:
        self.node("BackWalls", type_="Node2D", z_index="-5")
        for i, (tex, x, y) in enumerate(items):
            self.sprite(f"Facade{i}", tex, x, y, "BackWalls", corner=True, flip=i % 2 == 1, modulate=DIM)

    def interior(self, x0: float, columns: int, bricks: tuple[int, ...], broken: tuple[int, ...],
                 name: str = "Interior", walls: tuple[list[str], list[str]] | None = None,
                 wall_h: float = WALL_H, modulate: str | None = None, rows: int = 2) -> None:
        """`rows` rows of interior wall sections from x0 to the right, edged on both sides.
        Columns in `broken` have a broken top row with the sky showing above.
        `walls` gives each column's (lower, upper) texture instead of the plain ruins walls;
        those are WALL_W wide and `wall_h` tall, and are not mirrored. Rows above the second
        reuse the upper textures, shifted one column per row so the storeys don't repeat."""
        self.node(name, type_="Node2D", z_index="-4")
        ys = [GROUND - (r + 1) * wall_h + 4 * r for r in range(rows)]  # rows overlap 4 px: no seam
        edge = "ruins_interior/interior_wall_edge"

        def row_name(r: int) -> str:
            return "" if r == 0 else "Top" if r == rows - 1 else f"Row{r}"

        def edges(side: str, ex: float, flip: bool, col: int) -> None:
            for r, y in enumerate(ys):
                if r == rows - 1 and col in broken:
                    break
                stack = [y] if wall_h == WALL_H else [y, y + wall_h - 444]  # edges are 444 tall
                for k, ey in enumerate(stack):
                    self.sprite(f"Edge{side}{row_name(r)}{'Low' if k else ''}", edge, ex, ey, name,
                                corner=True, flip=flip)

        edges("Left", x0 - 258, True, 0)
        for c in range(columns):
            x = x0 + c * (WALL_W - 4)  # overlap hides the keyed fringe
            for r, y in enumerate(ys):
                node = f"Wall{c}" if r == 0 else f"WallTop{c}" if r == rows - 1 else f"WallRow{r}_{c}"
                if r == rows - 1 and c in broken:
                    self.sprite(node, "ruins_interior/interior_wall_broken", x, ys[r - 1] - 276, name,
                                corner=True, flip=c == columns - 1)
                elif walls:
                    tex = walls[0][c] if r == 0 else walls[1][(c + r - 1) % columns]
                    self.sprite(node, tex, x, y, name, corner=True, modulate=modulate)
                elif r == 0:
                    lower = "interior_wall_bricks" if c in bricks else "interior_wall"
                    self.sprite(node, f"ruins_interior/{lower}", x, y, name, corner=True, flip=c % 2 == 1)
                else:
                    tex = "interior_wall_bricks" if r > 1 and (c + r) % 3 == 0 else "interior_wall"
                    self.sprite(node, f"ruins_interior/{tex}", x, y, name, corner=True, flip=(c + r) % 2 == 1)
        edges("Right", x0 + columns * (WALL_W - 4) - 4, False, columns - 1)

    def ground(self) -> None:
        end = self.end
        self.node("Ground", type_="StaticBody2D", position=v(end / 2, GROUND + 100))
        self.node("Shape", "Ground", "CollisionShape2D", shape=self.rect("Shape_ground", end + 400, 200))
        self.node("Fill", "Ground", "ColorRect", offset_left=f"{-end / 2 - 200:g}", offset_top="-20.0",
                  offset_right=f"{end / 2 + 200:g}", offset_bottom="400.0", color="Color(0.3, 0.15, 0.08, 1)")
        self.node("Sprite", "Ground", "Sprite2D", texture_repeat="2", position=v(-end / 2 - 200, -137),
                  texture=self.res("Texture2D", TEX.format("ruins_props/ground_floor")), centered="false",
                  region_enabled="true", region_rect=f"Rect2(0, 0, {end + 400:g}, 133)")
        for side, x in (("WallLeft", -20), ("WallRight", end + 20)):
            self.node(side, type_="StaticBody2D", position=v(x, 300))
            self.node("Shape", side, "CollisionShape2D", shape=self.rect(f"Shape_{side}", 40, 1800))

    def ladder(self, name: str, x: float, top: float, bottom: float = GROUND) -> None:
        """Interior ladder from the floor at `bottom` up to the floor at `top`, sections stacked from the top."""
        center_y = (bottom + top) / 2
        self.node(name, type_="Area2D", position=v(x, center_y), collision_layer="0", collision_mask="2",
                  groups=["ladder"])
        self.node("Shape", name, "CollisionShape2D", shape=self.rect(f"Shape_{name.lower()}", 80, bottom - top))
        y = top - LADDER_TOP_RAIL
        i = 0
        while y < bottom:
            h = min(LADDER_H, bottom - y)
            props = {"position": v(0, y + h / 2 - center_y),
                     "texture": self.res("Texture2D", TEX.format("ruins_interior/interior_ladder"))}
            if h < LADDER_H:  # the lowest section stops on the floor
                props |= {"region_enabled": "true", "region_rect": f"Rect2(0, 0, {LADDER_W}, {h:g})"}
            self.node(f"Visual{i}", name, "Sprite2D", **props)
            y += LADDER_H - 6
            i += 1

    def plug(self, name: str, x: float, floor: float, ceiling: float, parent: str = "Geometry") -> None:
        """A collapsed column wedged between a floor and the slab above it (`ceiling` is that
        slab's underside): a solid wall from floor to ceiling, with no ledge to climb, so the
        only way past is another floor. Add it before the slab above so the slab hides its top."""
        h = floor - ceiling
        self.node(name, parent, "StaticBody2D", position=v(x, floor))
        self.node("Sprite", f"{parent}/{name}", "Sprite2D", position=v(-100.5, -PLUG_H),
                  texture=self.res("Texture2D", TEX.format("ruins_interior/interior_column")), centered="false")
        self.node("Shape", f"{parent}/{name}", "CollisionShape2D", position=v(0, -h / 2),
                  shape=self.rect(f"Shape_{name.lower()}", 199, h))

    def prop_piece(self, name: str, kind: str, x: float, floor: float = GROUND, solid: bool = False,
                   parent: str = "Geometry") -> None:
        """A prop Kaia can stand on (its piece scene from env_scenes.py), placed like a prop:
        `x` is the sprite's center and `floor` the ground it stands on. One-way pieces let her and
        the soldiers walk past in front; solid ones block and have ledges at their top corners."""
        w, h, top, cx = piece_metrics(kind)
        self.piece(name, kind + ("_solid" if solid else ""), x + cx - w / 2, floor - h + top, parent)

    def props(self, items: list[tuple[str, str, float, float]], flipped: tuple[str, ...] = (),
              floor: dict[str, float] | None = None, back: tuple[str, ...] = ()) -> None:
        """Decorative sprites with their origin on the floor. Those named in `back` are pushed
        behind the play plane (darker, smaller, under Kaia) so they don't promise a platform."""
        self.node("Props", type_="Node2D")
        for name, tex, x, h in items:
            y = (floor or {}).get(name, GROUND)
            if name in back:
                self.sprite(name, tex, x, y - BACK_RISE, "Props", h=h, flip=name in flipped, modulate=BACK,
                            scale=BACK_SCALE, z=-3)
            else:
                self.sprite(name, tex, x, y, "Props", h=h, flip=name in flipped)

    def pickups(self, kind: str, items: list[tuple[str, float, float]]) -> None:
        scene = self.res("PackedScene", f"res://scenes/levels/common/{kind}_pickup.tscn")
        for name, x, y in items:
            self.node(name, "Props", instance=scene, position=v(x, y))

    def soldiers(self, items: list[tuple[str, float, float, float, int]], spawns: list[tuple]) -> None:
        """(name, x, floor y, patrol half-width, facing) and reinforcement spawn points
        (name, x[, floor y]): a spawn inside a building can put reinforcements on an upper floor."""
        self.node("Enemies", type_="Node2D")
        scene = self.res("PackedScene", "res://scenes/enemies/concord_soldier.tscn")
        for name, x, y, half, facing in items:
            self.node(name, "Enemies", instance=scene, position=v(x, y), patrol_left=f"{-half:g}.0",
                      patrol_right=f"{half:g}.0", start_facing=str(facing))
        for name, x, *floor in spawns:
            self.node(name, "Enemies", "Marker2D", position=v(x, floor[0] if floor else GROUND),
                      groups=["reinforcement_spawn"])

    def flow(self) -> None:
        self.node("Flow", type_="Node2D")

    def hints(self, items: list[tuple]) -> None:
        """(name, x from, x to, text key, actions[, floor y]): the area covers 700 px above the floor."""
        script = self.res("Script", "res://scripts/levels/hint_area.gd")
        for name, a, b, key, actions, *floor in items:
            acts = "Array[StringName]([" + ", ".join(f'&"{x}"' for x in actions) + "])"
            self.node(name, "Flow", "Area2D", position=v((a + b) / 2, floor[0] if floor else GROUND), collision_layer="0",
                      collision_mask="2", script=script, text_key=f'"{key}"', actions=acts)
            self.node("Shape", f"Flow/{name}", "CollisionShape2D", position=v(0, -350),
                      shape=self.rect(f"Shape_{name}", b - a, 700))

    def look_down(self, name: str, x0: float, x1: float, floor: float, landing: float) -> None:
        """Near a hole: from x0 to x1 the camera eases down so the floor at `landing` shows
        before Kaia drops from `floor`. The area runs down the fall and stops just above her
        head once she stands on the floor below, so the camera settles back when she lands."""
        script = self.res("Script", "res://scripts/levels/look_down_area.gd")
        top, bottom = floor - 300, landing - 262
        self.node(name, "Flow", "Area2D", position=v((x0 + x1) / 2, (top + bottom) / 2), collision_layer="0",
                  collision_mask="2", script=script)
        self.node("Shape", f"Flow/{name}", "CollisionShape2D", shape=self.rect(f"Shape_{name}", x1 - x0, bottom - top))

    def radio(self, name: str, x: float, conversation: str, height: float = 700) -> None:
        script = self.res("Script", "res://scripts/levels/radio_trigger.gd")
        self.node(name, "Flow", "Area2D", position=v(x, GROUND), collision_layer="0", collision_mask="2",
                  script=script, conversation=self.res("Resource", conversation))
        self.node("Shape", f"Flow/{name}", "CollisionShape2D", position=v(0, -height / 2),
                  shape=self.rect(f"Shape_{name}", 100, height))

    def checkpoints(self, items: list[tuple[float, float]]) -> None:
        scene = self.res("PackedScene", "res://scenes/levels/common/checkpoint.tscn")
        for i, (x, y) in enumerate(items, 1):
            self.node(f"Checkpoint{i}", "Flow", instance=scene, position=v(x, y), order=str(i))

    def exit(self, x: float, y: float = GROUND) -> None:
        self.node("Exit", "Flow", instance=self.res("PackedScene", "res://scenes/levels/common/level_exit.tscn"),
                  position=v(x, y))

    def player(self, x: float, top_limit: float = -300) -> None:
        self.node("Kaia", instance=self.res("PackedScene", "res://scenes/player/kaia.tscn"), position=v(x, GROUND))
        self.node("Camera", "Kaia", "Camera2D", position=v(0, -160), limit_left="0", limit_top=f"{top_limit:g}",
                  limit_right=f"{self.end:g}", limit_bottom="985", process_callback="0",
                  position_smoothing_enabled="true", position_smoothing_speed="6.0")
        self.node("Hud", instance=self.res("PackedScene", "res://scenes/ui/level_hud.tscn"))
        self.node("TouchControls", instance=self.res("PackedScene", "res://scenes/ui/touch_controls.tscn"))

    def write(self, path: str, music: str | None = None, next_scene: str | None = None) -> None:
        extra = ""
        if next_scene:
            extra += f'\nnext_scene = "{next_scene}"'
        if music:
            extra += "\nmusic = " + self.res("AudioStream", music)
        self.nodes[0] = self.nodes[0].replace("{ROOT_PROPS}", extra)
        out = ("[gd_scene format=3]\n\n" + "\n".join(self.ext) + "\n\n" + "\n\n".join(self.sub) + "\n\n"
               + "\n\n".join(self.nodes) + "\n")
        target = ROOT / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(out, encoding="utf-8", newline="\n")
        print(f"{path}: {len(self.nodes)} nodes")
