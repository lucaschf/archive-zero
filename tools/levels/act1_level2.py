"""Act I, level 2: Halden, Fallen Quarter. Writes scenes/levels/act1/act1_level2.tscn.

Run from the repo root: .venv/Scripts/python tools/levels/act1_level2.py
Uses what level 1 taught, with two ways through each part: the street, watched by more
soldiers, or the rooftops, where a missed jump drops Kaia among them.
  A (0-3700)       street with two guards back to back; slabs and a girder above them lead up
  B (3600-6700)    rooftops: slab, hanging slab, girder (guarded), catwalk, long slab;
                   a sandbag nest and a patrol on the street below
  C (6700-9930)    collapsed apartment block, four floors (docs/vertical_buildings.md): a
                   collapsed column walls off the ground and first floors, another the second
                   floor's far end; ladders up the left side to the roof, where a lookout
                   stands, then holes down the right side, a guard on every floor
  D (10300-13700)   Concord checkpoint: girder guard over the yard, two guards at the gate
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from level_builder import GROUND, SLAB_DEPTH, STOREY, Level  # noqa: E402

SHIFT = 1200  # section D moved right when the building grew from 5 to 7 wall columns (and its yard
# scaffold keeps a run-up clear of the building's first floor)
END = 12500 + SHIFT
ROOF = 470  # rooftop slabs
UPPER = 240  # building first floor: its slabs are 372 px deep, so the ground floor keeps 288 px of headroom
SECOND = UPPER - STOREY  # -420
ROOFTOP = SECOND - STOREY  # -1080: the building's broken roof
SLAB = 431  # interior slab step: 437 wide, 6 px overlap per seam
BUILD_X0 = 6900  # building interior backdrop starts here (7 wall columns, to x 9931)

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
            ("ruins_walls/wall_b", 9150 + SHIFT, 49), ("ruins_walls_2/wall_office", 9900 + SHIFT, 84),
            ("ruins_walls/wall_a", 10420 + SHIFT, 49), ("ruins_walls_2/wall_office", 11150 + SHIFT, 84),
            ("ruins_walls/wall_b", 11660 + SHIFT, 49)])
# The collapsed building is an apartment block: a child's room upstairs, where the teddy bear is.
# Each storey is a row of rooms sized to its headroom, a pillar between rooms: the floral
# flat (doorway, kitchen), the striped bedroom (window), the starry children's room.
DOORS = lv.apartment(BUILD_X0, BUILD_X0 + 7 * 433, [GROUND, UPPER, SECOND], ROOFTOP, modulate="Color(0.7, 0.6, 0.55, 1)",
                     rooms=[[["door", "kitchen"], ["window"], ["door"], ["kitchen"], ["window"]],
                            [["kids"], ["window"], ["door", "kitchen"], ["window"], ["kids"]],
                            [["window"], ["door", "kitchen"], ["kids"], ["window"], ["door"]]])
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
# C: the apartment block. Collapsed columns (before the slabs above them, which hide their
# tops): one walls off the ground and first floors at x 8120, one the second floor's far end.
# Plugs sit under solid slabs only: under a one-way hatch Kaia could jump onto the plug's top.
lv.plug("GroundPlug", 8120, GROUND, UPPER + SLAB_DEPTH)
lv.plug("UpperPlug", 8120, UPPER, SECOND + SLAB_DEPTH)
lv.plug("SecondPlug", 8780, SECOND, ROOFTOP + SLAB_DEPTH)
# First floor: the hatch the ladder from the street comes through, then slabs up to the plug.
lv.piece("BuildHatch", "interior_slab", 7020, UPPER)
lv.piece("BuildUpper1", "interior_slab_solid", 7020 + SLAB, UPPER)
lv.piece("BuildUpper2", "interior_slab_solid", 7020 + 2 * SLAB, UPPER)
lv.piece("BuildUpper3", "interior_slab_solid", 7020 + 3 * SLAB, UPPER)
# Second floor: ladder C on its left end goes on to the roof, ladder B comes up its hatch.
lv.piece("SecondLeft", "interior_slab_solid", 7369, SECOND)
lv.piece("SecondHatch", "interior_slab", 7369 + SLAB, SECOND)
lv.piece("Second1", "interior_slab_solid", 7369 + 2 * SLAB, SECOND)
lv.piece("Second2", "interior_slab_solid", 7369 + 3 * SLAB, SECOND)
# The roof: a hatch for ladder C, then open to the sky up to a broken end over the light well.
lv.piece("RoofHatch", "interior_slab", 7300, ROOFTOP)
for i in range(1, 5):
    lv.piece(f"RoofTop{i}", "interior_slab_solid", 7300 + i * SLAB, ROOFTOP)
lv.piece("RoofBroken", "interior_slab_broken_solid", 7300 + 4 * SLAB + 218.5 - 6 + 148.5, ROOFTOP)
# The light well, down the right side: a second-floor slab under the roof's broken end, a
# first-floor ledge under that, and the street past the ground floor's plug.
lv.piece("SecondFar", "interior_slab_solid", 9600, SECOND)
lv.piece("UpperFar1", "interior_slab_solid", 9269, UPPER)
lv.piece("UpperFar2", "interior_slab_solid", 9269 + SLAB, UPPER)
# D: checkpoint yard. The evacuation bus that stopped at the checkpoint, and its stop: their
# roofs are one-way platforms, at the edge of a jump from the street. A scaffold before the
# stop is the easy step up: scaffold, stop roof, bus roof, then the guarded girder.
lv.prop_piece("BusStop", "bus_stop", 9470 + SHIFT)
lv.prop_piece("Bus", "bus", 10050 + SHIFT)
lv.piece("YardScaffold", "scaffold", 9165 + SHIFT, 721)
lv.piece("YardGirder", "girder_bridge_solid", 10750 + SHIFT, 520)

lv.ladder("Ladder", 6830, UPPER)
lv.ladder("LadderSecond", 7369 + SLAB - 80, SECOND, UPPER)
lv.ladder("LadderRoof", 7230, ROOFTOP, SECOND)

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
          ("Drums", "ruins_dressing/drum_stack", 10800 + SHIFT, 281),
          ("Bags3", "ruins_dressing/sandbags", 11000 + SHIFT, 159),
          ("Billboard", DRESS + "billboard", 11420 + SHIFT, 367),
          ("Tree", "ruins_dressing/dead_tree", 11750 + SHIFT, 381),
          ("Gate", "ruins_dressing/checkpoint_gate", 12150 + SHIFT, 169),
          # Left behind when the city was sealed: the school bag Kaia finds on the radio,
          # sneakers by the street car, a teddy bear on the building's upper floor.
          ("Sneakers", "ruins_left_behind/sneakers", 1500, 29), ("SchoolBag", "ruins_left_behind/school_bag", 6720, 70),
          ("TeddyBear", "ruins_left_behind/teddy_bear", 7180, 68)],
         floor={"TeddyBear": UPPER}, flipped=("Bags3",), back=BACK)

# Ammo on the way down the light well; the medkit at the second floor's dead end, a detour
# past its guard.
lv.pickups("ammo", [("Ammo1", 2350, 560), ("Ammo2", 7300, GROUND), ("Ammo3", 10850 + SHIFT, 520),
                    ("Ammo4", 9800, UPPER)])
lv.pickups("medkit", [("Medkit1", 5450, 430), ("Medkit2", 8560, SECOND)])
lv.pickups("grenade", [("Grenade1", 2250, GROUND), ("Grenade2", 9800 + SHIFT, GROUND)])

lv.soldiers([("SoldierPairA", 2850, GROUND, 160, 1), ("SoldierPairB", 3400, GROUND, 120, -1),
             ("SoldierNest", 4700, GROUND, 0, -1), ("SoldierRoof", 4950, 400, 110, 1),
             ("SoldierStreet", 5700, GROUND, 300, 1),
             ("SoldierBuildUpper", 7500, UPPER, 180, 1), ("SoldierBuildGround", 7400, GROUND, 300, -1),
             # The second floor's guard walks toward ladder B's hatch; the roof's lookout
             # stands still looking out, his back to ladder C; the light well's guard faces
             # away from where Kaia drops in.
             ("SoldierBuildSecond", 8150, SECOND, 220, -1), ("SoldierLookout", 8700, ROOFTOP, 0, 1),
             ("SoldierBuildFar", 9400, UPPER, 180, -1),
             ("SoldierGirder", 10750 + SHIFT, 520, 110, -1),
             ("SoldierGateA", 11050 + SHIFT, GROUND, 250, -1), ("SoldierGateB", 11900 + SHIFT, GROUND, 150, -1)],
            # The building's reinforcements come in on its second floor, by the roof ladder.
            [("ReinforcementsStart", 3000), ("ReinforcementsRoofs", 6600), ("ReinforcementsBuilding", 7369, SECOND),
             ("ReinforcementsGate", 12400 + SHIFT)])

# Dark doorways to hide in, each where a guard's beat ends or passes: the children's room
# door by the hatch (first one met, with the hint), the floral flat's door in the middle of
# the first floor's beat, the ground floor's far door, the second floor's door past its guard.
def doorway(floor: float, near: float) -> float:
    return min(DOORS[floor], key=lambda x: abs(x - near))


lv.hiding_spots([("NicheKidsRoom", doorway(UPPER, 7150), UPPER), ("NicheFlat", doorway(UPPER, 7580), UPPER),
                 ("NicheGround", doorway(GROUND, 7860), GROUND), ("NicheSecond", doorway(SECOND, 8520), SECOND)])

lv.flow()
lv.hints([("HintHide", 7020, 7260, "ACT1_L2_HINT_HIDE", ["move_up"], UPPER)])
lv.radio("RadioRooftops", 650, "res://scenes/levels/act1/radio/echo_rooftops.tres")
lv.radio("RadioSchoolBag", 6750, "res://scenes/levels/act1/radio/kaia_school_bag.tres")
# Holes down the light well: the camera looks down at the floor below before she drops.
lv.look_down("LookDownRoof", 9300, 9620, ROOFTOP, SECOND)
lv.look_down("LookDownSecond", 9580, 9900, SECOND, UPPER)
lv.look_down("LookDownUpperLeft", 8960, 9250, UPPER, GROUND)
lv.look_down("LookDownUpperRight", 9700, 10000, UPPER, GROUND)
# A checkpoint by the roof ladder, so a fall from up there doesn't cost the whole building.
lv.checkpoints([(3250, GROUND), (6650, GROUND), (7450, SECOND), (9300 + SHIFT, GROUND)])
lv.exit(12350 + SHIFT)

lv.player(250, top_limit=ROOFTOP - 700)
lv.write("scenes/levels/act1/act1_level2.tscn", music="res://assets/audio/music/act1_ambient.wav",
         next_scene="res://scenes/levels/act1/act1_level3.tscn")
