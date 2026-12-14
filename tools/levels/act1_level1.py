"""Act I, level 1: Halden, Outer District. Writes scenes/levels/act1/act1_level1.tscn.

Run from the repo root: .venv/Scripts/python tools/levels/act1_level1.py
Teaches, left to right: moving and jumping, ledges, stealth takedowns, ladders, the alarm and the pistol.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from level_builder import GROUND, Level  # noqa: E402

END = 9900
UPPER = 240  # building upper floor

lv = Level("Act1Level1", "ACT1_LEVEL1_TITLE", END)
lv.background()
lv.facades([("ruins_walls/wall_a", -120, 49), ("ruins_walls/wall_b", 600, 49), ("ruins_walls_2/wall_shop", 1330, 83),
            ("ruins_walls_2/wall_brick", 1840, 84), ("ruins_walls/wall_a", 2350, 49),
            ("ruins_walls_2/wall_office", 3080, 84), ("ruins_walls/wall_b", 3600, 49),
            ("ruins_walls_2/wall_brick", 4330, 84), ("ruins_walls_2/wall_shop", 7420, 83),
            ("ruins_walls/wall_a", 7930, 49), ("ruins_walls_2/wall_office", 8660, 84), ("ruins_walls/wall_b", 9180, 49)])
lv.interior(4840, 6, bricks=(1, 4), broken=(2, 5))
lv.ground()

lv.node("Geometry", type_="Node2D")
# A: street. Low slab, higher slab with ammo, then a column to hang from and climb.
lv.piece("StreetSlab", "slab_short", 1500, 700)
lv.piece("StreetSlabHigh", "slab_medium", 2050, 560)
lv.piece("ClimbColumn", "interior_column_solid", 2600, GROUND - 425)
# C: ruined building. Upper floor of slabs reached by a ladder through a hatch.
lv.piece("UpperHatch", "interior_slab", 5300, UPPER)
lv.piece("Upper1", "interior_slab_solid", 5731, UPPER)  # 6 px overlap per seam
lv.piece("Upper2", "interior_slab_solid", 6162, UPPER)
lv.piece("UpperBroken", "interior_slab_broken_solid", 6162 + 218.5 - 6 + 148.5, UPPER)
lv.piece("GroundPillar", "interior_column_solid", 7000, GROUND - 425)
# D: courtyard. Girder over the patrol, a catwalk to get on it.
lv.piece("YardCatwalk", "catwalk", 7950, 680)
lv.piece("YardGirder", "girder_bridge_solid", 8450, 520)
lv.piece("YardScaffold", "scaffold", 9150, 721)

lv.ladder("Ladder", 5106, UPPER)  # propped against the floor edge, in front of it

lv.node("Props", type_="Node2D")
props = [("Crate", "ruins_props/crate", 900, 131), ("Car", "ruins_dressing/car_wreck", 1150, 200),
         ("Lamp", "ruins_dressing/streetlamp", 1800, 482), ("Rubble", "ruins_props/rubble", 2350, 95),
         ("Drum", "ruins_props/oil_drum", 3150, 104), ("Bags", "ruins_dressing/sandbags", 4200, 159),
         ("Pillar", "ruins_dressing/fallen_pillar", 4550, 150), ("Trash", "ruins_dressing/trash_heap", 5900, 159),
         ("Crate2", "ruins_props/crate", 6750, 131), ("Crate3", "ruins_props/crate", 6800, 131 * 2 - 4),
         ("Drums", "ruins_dressing/drum_stack", 7700, 281), ("Bags2", "ruins_dressing/sandbags", 8700, 159),
         ("Tree", "ruins_dressing/dead_tree", 9000, 381), ("Gate", "ruins_dressing/checkpoint_gate", 9550, 169)]
for name, tex, x, h in props:
    if name == "Crate3":  # stacked on Crate2
        lv.node(name, "Props", "Sprite2D", position=f"Vector2({x}, {GROUND - 127})",
                texture=lv.res("Texture2D", f"res://assets/environments/ruins/{tex}.png"),
                offset="Vector2(0, -65.5)", flip_h="true")
        continue
    lv.sprite(name, tex, x, GROUND, "Props", h=h, flip=name in ("Car", "Bags2"))

lv.pickups("ammo", [("Ammo1", 2150, 560), ("Ammo2", 6050, GROUND), ("Ammo3", 8450, 520)])
# Rewards for a detour: the building's upper floor (past its guard) and the yard catwalk.
lv.pickups("medkit", [("Medkit1", 6330, UPPER), ("Medkit2", 8050, 680)])

lv.soldiers([("SoldierStreet", 4000, GROUND, 330, 1), ("SoldierUpper", 6050, UPPER, 250, 1),
             ("SoldierGround", 5900, GROUND, 300, -1), ("SoldierYard", 8650, GROUND, 380, -1),
             ("SoldierGirder", 8450, 520, 110, 1)],
            [("ReinforcementsBack", 4900), ("ReinforcementsAhead", 9500)])

lv.flow()
lv.hints([("HintMove", 0, 1000, "ACT1_L1_HINT_MOVE", ["move", "jump"]),
          ("HintLedge", 2250, 2480, "ACT1_L1_HINT_LEDGE", ["jump", "move_up"]),
          ("HintStealth", 2720, 3100, "ACT1_L1_HINT_STEALTH", ["crouch", "interact"]),
          ("HintLadder", 4950, 5250, "ACT1_L1_HINT_LADDER", ["climb"]),
          ("HintAlarm", 4700, 4950, "ACT1_L1_HINT_ALARM", []),
          ("HintShoot", 7500, 7850, "ACT1_L1_HINT_SHOOT", ["shoot"])])
lv.radio("RadioFirstContact", 700, "res://scenes/levels/act1/radio/echo_first_contact.tres")
lv.checkpoints([(4700, GROUND), (7450, GROUND)])
lv.exit(9750)

lv.player(250)
lv.write("scenes/levels/act1/act1_level1.tscn", music="res://assets/audio/music/act1_ambient.wav",
         next_scene="res://scenes/levels/act1/act1_level2.tscn")
