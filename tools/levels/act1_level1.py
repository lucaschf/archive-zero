"""Act I, level 1: Halden, Outer District. Writes scenes/levels/act1/act1_level1.tscn.

Run from the repo root: .venv/Scripts/python tools/levels/act1_level1.py
Teaches, left to right: moving and jumping, ledges, stealth takedowns, ladders, the alarm and the pistol.
The ruined building (4840-7440) is crossed floor by floor (docs/vertical_buildings.md): a collapsed
column blocks the ground floor and the first floor, so Kaia climbs two ladders to the second floor,
crosses over the blockage and drops back down through two holes, past a guard on every floor.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from level_builder import GROUND, SLAB_DEPTH, STOREY, Level  # noqa: E402

END = 9900
UPPER = 240  # building first floor
TOP = UPPER - STOREY  # building second floor (-420)
SLAB = 431  # interior slab step: 437 wide, 6 px overlap per seam

lv = Level("Act1Level1", "ACT1_LEVEL1_TITLE", END)
lv.background()
lv.facades([("ruins_walls/wall_a", -120, 49), ("ruins_walls/wall_b", 600, 49), ("ruins_walls_2/wall_shop", 1330, 83),
            ("ruins_walls_2/wall_brick", 1840, 84), ("ruins_walls/wall_a", 2350, 49),
            ("ruins_walls_2/wall_office", 3080, 84), ("ruins_walls/wall_b", 3600, 49),
            ("ruins_walls_2/wall_brick", 4330, 84), ("ruins_walls_2/wall_shop", 7420, 83),
            ("ruins_walls/wall_a", 7930, 49), ("ruins_walls_2/wall_office", 8660, 84), ("ruins_walls/wall_b", 9180, 49)])
lv.interior(4840, 6, bricks=(1, 4), broken=(2, 5), rows=4)
lv.ground()

lv.node("Geometry", type_="Node2D")
# A: street. Low slab, higher slab with ammo, then a column to hang from and climb.
lv.piece("StreetSlab", "slab_short", 1500, 700)
lv.piece("StreetSlabHigh", "slab_medium", 2050, 560)
lv.piece("ClimbColumn", "interior_column_solid", 2600, GROUND - 425)
# C: ruined building, three floors. A collapsed column at x 6280 walls off the ground floor
# and the first floor. Plugs go before the slabs above them, which hide their tops, and only
# under solid slabs: under a one-way hatch Kaia could jump onto a plug's top.
lv.plug("GroundPlug", 6280, GROUND, UPPER + SLAB_DEPTH)
lv.plug("UpperPlug", 6280, UPPER, TOP + SLAB_DEPTH)
# First floor: a hatch for ladder A, then solid slabs up to the plug.
lv.piece("UpperHatch", "interior_slab", 5300, UPPER)
lv.piece("Upper1", "interior_slab_solid", 5300 + SLAB, UPPER)
lv.piece("Upper2", "interior_slab_solid", 5300 + 2 * SLAB, UPPER)
# Second floor, over both plugs: a dead end on the left (medkit), the hatch for ladder B, and a
# broken end that drops onto the first floor's far side.
lv.piece("TopLeft", "interior_slab_solid", 5288, TOP)
lv.piece("TopHatch", "interior_slab", 5288 + SLAB, TOP)
lv.piece("TopLeft2", "interior_slab_solid", 5288 + 2 * SLAB, TOP)  # solid over the plug: no standing on it
lv.piece("Top1", "interior_slab_solid", 5288 + 3 * SLAB, TOP)
lv.piece("TopBroken", "interior_slab_broken_solid", 5288 + 3 * SLAB + 218.5 - 6 + 148.5, TOP)
# First floor's far side, under the broken end; its right edge drops to the street.
lv.piece("UpperFar", "interior_slab_solid", 7000, UPPER)
# D: courtyard. Girder over the patrol, a catwalk to get on it.
lv.piece("YardCatwalk", "catwalk", 7950, 680)
lv.piece("YardGirder", "girder_bridge_solid", 8450, 520)
lv.piece("YardScaffold", "scaffold", 9150, 721)

lv.ladder("Ladder", 5106, UPPER)  # propped against the floor edge, in front of it
lv.ladder("LadderTop", 5288 + SLAB - 80, TOP, UPPER)

# Props Kaia can stand on: a crate and the car roof to practise jumping on, a drum as a step,
# and a crate as a step up to the pillar. They stay clear of every patrol, since
# soldiers do not turn at walls.
lv.prop_piece("Crate", "crate", 900, solid=True)
lv.prop_piece("Car", "car_wreck", 1150)  # one-way roof: walk past in front, jump onto it
lv.prop_piece("Drum", "oil_drum", 3150, solid=True)

# Everything else is set back behind the play plane: nothing there to climb or use.
lv.props([("Lamp", "ruins_dressing/streetlamp", 1800, 482), ("Rubble", "ruins_props/rubble", 2350, 95),
          ("Bags", "ruins_dressing/sandbags", 4200, 159), ("Pillar", "ruins_dressing/fallen_pillar", 4550, 150),
          ("Trash", "ruins_dressing/trash_heap", 5900, 159), ("Drums", "ruins_dressing/drum_stack", 7700, 281),
          ("Bags2", "ruins_dressing/sandbags", 8700, 159), ("Tree", "ruins_dressing/dead_tree", 9000, 381),
          ("Gate", "ruins_dressing/checkpoint_gate", 9550, 169)],
         flipped=("Bags2",), back=("Lamp", "Rubble", "Bags", "Pillar", "Trash", "Drums", "Bags2", "Tree", "Gate"))

# Ammo on the first floor's far side, on the way down; the medkit rewards a detour to the
# second floor's dead end, behind its guard's back.
lv.pickups("ammo", [("Ammo1", 2150, 560), ("Ammo2", 6050, GROUND), ("Ammo3", 8450, 520), ("Ammo4", 6950, UPPER)])
lv.pickups("medkit", [("Medkit1", 5300, TOP), ("Medkit2", 8050, 680)])
lv.pickups("grenade", [("Grenade1", 7250, GROUND)])

lv.soldiers([("SoldierStreet", 4000, GROUND, 330, 1), ("SoldierUpper", 5850, UPPER, 200, 1),
             ("SoldierTop", 6550, TOP, 200, 1), ("SoldierGround", 5700, GROUND, 300, -1), ("SoldierYard", 8650, GROUND, 380, -1),
             ("SoldierGirder", 8450, 520, 110, 1)],
            [("ReinforcementsBack", 4900), ("ReinforcementsAhead", 9500)])

lv.flow()
lv.hints([("HintMove", 0, 1000, "ACT1_L1_HINT_MOVE", ["move", "jump"]),
          ("HintLedge", 2250, 2480, "ACT1_L1_HINT_LEDGE", ["jump", "move_up"]),
          ("HintStealth", 2720, 3100, "ACT1_L1_HINT_STEALTH", ["crouch", "interact"]),
          ("HintLadder", 4950, 5250, "ACT1_L1_HINT_LADDER", ["climb"]),
          ("HintAlarm", 4700, 4950, "ACT1_L1_HINT_ALARM", []),
          ("HintShoot", 7500, 7850, "ACT1_L1_HINT_SHOOT", ["shoot"]),
          ("HintGrenade", 7075, 7425, "ACT1_L1_HINT_GRENADE", ["grenade"])])
lv.radio("RadioFirstContact", 700, "res://scenes/levels/act1/radio/echo_first_contact.tres")
# Holes in the building's floors: the camera looks down at the floor below before she drops.
lv.look_down("LookDownTop", 6850, 7160, TOP, UPPER)
lv.look_down("LookDownUpper", 7000, 7300, UPPER, GROUND)
lv.checkpoints([(4700, GROUND), (7450, GROUND)])
lv.exit(9750)

lv.player(250, top_limit=TOP - 700)
lv.write("scenes/levels/act1/act1_level1.tscn", music="res://assets/audio/music/act1_ambient.wav",
         next_scene="res://scenes/levels/act1/act1_level2.tscn")
