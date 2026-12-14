"""Act I, level 2: Halden, Fallen Quarter. Writes scenes/levels/act1/act1_level2.tscn.

Run from the repo root: .venv/Scripts/python tools/levels/act1_level2.py
Uses what level 1 taught, with two ways through each part: the street, watched by more
soldiers, or the rooftops, where a missed jump drops Kaia among them.
  A (0-3700)       street with two guards back to back; slabs and a girder above them lead up
  B (3600-6700)    rooftops: slab, hanging slab, girder (guarded), catwalk, long slab;
                   a sandbag nest and a patrol on the street below
  C (6700-9100)    collapsed building: upper floor with a hole and a guard, ground floor
                   guard, ladder between them
  D (9100-12500)   Concord checkpoint: girder guard over the yard, two guards at the gate
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from level_builder import GROUND, Level  # noqa: E402

END = 12500
ROOF = 470  # rooftop slabs
UPPER = 240  # building upper floor: its slabs are 372 px deep, so the ground floor keeps 288 px of headroom
BUILD_X0 = 6900  # building interior backdrop starts here (5 wall columns)

lv = Level("Act1Level2", "ACT1_LEVEL2_TITLE", END)
lv.background(modulate="Color(0.8, 0.72, 0.88, 1)")  # later in the day than level 1: dusk
# A residential quarter (apartments, a school, a sheared block) giving way to Concord
# offices near the checkpoint, so it does not look like level 1's shopping street.
RES = "ruins_residential_walls/"
lv.facades([(RES + "wall_apartments", -120, 11), ("ruins_walls/wall_a", 400, 49),
            (RES + "wall_school", 1120, 26), (RES + "wall_sheared", 1700, 24),
            ("ruins_walls_2/wall_brick", 2390, 84), (RES + "wall_apartments", 2900, 11),
            (RES + "wall_school", 3620, 26), ("ruins_walls/wall_b", 4150, 49),
            (RES + "wall_sheared", 4900, 24), (RES + "wall_apartments", 5460, 11),
            ("ruins_walls_2/wall_brick", 6140, 84),
            ("ruins_walls/wall_b", 9150, 49), ("ruins_walls_2/wall_office", 9900, 84),
            ("ruins_walls/wall_a", 10420, 49), ("ruins_walls_2/wall_office", 11150, 84),
            ("ruins_walls/wall_b", 11660, 49)])
# The collapsed building is an apartment block: a child's room upstairs, where the teddy bear is.
APT = "ruins_apartment_interior/apt_wall_"
lv.interior(BUILD_X0, 5, bricks=(), broken=(2,), wall_h=522, modulate="Color(0.7, 0.6, 0.55, 1)",
            walls=([APT + w for w in ("door", "kitchen", "window", "door", "kitchen")],
                   [APT + w for w in ("kids", "window", "window", "kitchen", "window")]))
lv.ground()

lv.node("Geometry", type_="Node2D")
# A: low slab, high slab (ammo), then a thin girder and catwalk over the two street guards
# (thin, so the guards' helmets clear them) up to the rooftops. The street goes on below.
lv.piece("StreetSlab", "slab_short", 1850, 700)
lv.piece("StreetSlabHigh", "slab_medium", 2350, 560)
lv.piece("StreetGirder", "girder_bridge", 2900, 510)
lv.piece("StreetCatwalk", "catwalk", 3350, 500)
# B: rooftops.
lv.piece("Roof1", "slab_medium_solid", 3950, ROOF)
lv.piece("RoofHanging", "hanging_slab_solid", 4480, 420)
lv.piece("RoofGirder", "girder_bridge_solid", 4950, 400)
lv.piece("RoofCatwalk", "catwalk_solid", 5450, 430)
lv.piece("Roof2", "slab_long_solid", 6200, 400)  # a step up toward the building's upper floor
# C: building upper floor. The first slab is a hatch the ladder comes through; a hole
# after the second drops to the ground floor.
lv.piece("BuildHatch", "interior_slab", 7020, UPPER)
lv.piece("BuildUpper1", "interior_slab_solid", 7451, UPPER)
lv.piece("BuildUpper2", "interior_slab_solid", 8100, UPPER)
lv.piece("BuildUpperBroken", "interior_slab_broken_solid", 8100 + 218.5 - 6 + 148.5, UPPER)
lv.piece("BuildPillar", "interior_column_solid", 8950, GROUND - 425)
# D: checkpoint yard. The evacuation bus that stopped at the checkpoint, and its stop: their
# roofs are one-way platforms, at the edge of a jump from the street. A scaffold before the
# stop is the easy step up: scaffold, stop roof, bus roof, then the guarded girder.
lv.prop_piece("BusStop", "bus_stop", 9470)
lv.prop_piece("Bus", "bus", 10050)
lv.piece("YardScaffold", "scaffold", 9165, 721)
lv.piece("YardGirder", "girder_bridge_solid", 10750, 520)

lv.ladder("Ladder", 6830, UPPER)

# Props Kaia can stand on (same kinds as in level 1), clear of every patrol. The street from
# the rooftops through the building stays free: no crates or drums on it.
lv.prop_piece("Car", "car_wreck", 1150)
lv.prop_piece("Crate", "crate", 2560, solid=True)

DRESS = "ruins_residential_dressing/"
BACK = ("Slide", "Swings", "Lamp", "Rubble", "Bags", "Trash", "Drums", "Bags3", "Billboard", "Tree", "Gate")
lv.props([("Slide", DRESS + "slide", 330, 306), ("Swings", DRESS + "swing_set", 760, 335),
          ("Lamp", "ruins_dressing/streetlamp", 1550, 482),
          ("Rubble", "ruins_props/rubble", 3350, 95), ("Bags", "ruins_dressing/sandbags", 4850, 159),
          ("Trash", "ruins_dressing/trash_heap", 7650, 159),
          ("Drums", "ruins_dressing/drum_stack", 10800, 281), ("Bags3", "ruins_dressing/sandbags", 11000, 159),
          ("Billboard", DRESS + "billboard", 11420, 367),
          ("Tree", "ruins_dressing/dead_tree", 11750, 381), ("Gate", "ruins_dressing/checkpoint_gate", 12150, 169),
          # Left behind when the city was sealed: the school bag Kaia finds on the radio,
          # sneakers by the street car, a teddy bear on the building's upper floor.
          ("Sneakers", "ruins_left_behind/sneakers", 1500, 29), ("SchoolBag", "ruins_left_behind/school_bag", 6720, 70),
          ("TeddyBear", "ruins_left_behind/teddy_bear", 7180, 68)],
         floor={"TeddyBear": UPPER}, flipped=("Bags3",), back=BACK)

lv.pickups("ammo", [("Ammo1", 2350, 560), ("Ammo2", 7300, GROUND), ("Ammo3", 10850, 520)])
lv.pickups("medkit", [("Medkit1", 5450, 430), ("Medkit2", 8460, UPPER)])
lv.pickups("grenade", [("Grenade1", 2250, GROUND), ("Grenade2", 9800, GROUND)])

lv.soldiers([("SoldierPairA", 2850, GROUND, 160, 1), ("SoldierPairB", 3400, GROUND, 120, -1),
             ("SoldierNest", 4700, GROUND, 0, -1), ("SoldierRoof", 4950, 400, 110, 1),
             ("SoldierStreet", 5700, GROUND, 300, 1),
             ("SoldierBuildUpper", 7500, UPPER, 180, 1), ("SoldierBuildGround", 7900, GROUND, 350, -1),
             ("SoldierGirder", 10750, 520, 110, -1),
             ("SoldierGateA", 11050, GROUND, 250, -1), ("SoldierGateB", 11900, GROUND, 150, -1)],
            [("ReinforcementsStart", 3000), ("ReinforcementsRoofs", 6600), ("ReinforcementsBuilding", 9300),
             ("ReinforcementsGate", 12400)])

lv.flow()
lv.radio("RadioRooftops", 650, "res://scenes/levels/act1/radio/echo_rooftops.tres")
lv.radio("RadioSchoolBag", 6750, "res://scenes/levels/act1/radio/kaia_school_bag.tres")
lv.checkpoints([(3250, GROUND), (6650, GROUND), (9300, GROUND)])
lv.exit(12350)

lv.player(250)
lv.write("scenes/levels/act1/act1_level2.tscn", music="res://assets/audio/music/act1_ambient.wav",
         next_scene="res://scenes/levels/act1/act1_level3.tscn")
