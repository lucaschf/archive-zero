"""Act I, level 3: Halden, Freight Yard. Writes scenes/levels/act1/act1_level3.tscn.

Run from the repo root: .venv/Scripts/python tools/levels/act1_level3.py
The last stretch of the surface before the tunnels, ending in the Hauler's arena.
  A (0-3300)       loading street: a guard under the scaffold, a second on the girder above
  B (3300-6300)    container yard: stacks to climb over a patrol, a sniper on the catwalk
  C (6400-9600)    the arena (BossArena): a gate closes behind Kaia, three cranes with
                   containers over the floor, two respawning ammo boxes, the Hauler.
                   See docs/game_plan.md, "Boss: Hauler".
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from level_builder import GROUND, Level, v  # noqa: E402

END = 9600
ARENA_LEFT = 6450  # the gate
ARENA_TRIGGER = 6900  # the fight starts once Kaia walks past here
YARD = "ruins_freight_yard/"

lv = Level("Act1Level3", "ACT1_LEVEL3_TITLE", END)
lv.background(modulate="Color(0.72, 0.6, 0.78, 1)")  # sunset is over: the last light before night
lv.facades([("ruins_walls_2/wall_office", -120, 84), ("ruins_walls/wall_a", 420, 49),
            ("ruins_walls_2/wall_brick", 1140, 84), ("ruins_walls/wall_b", 1660, 49),
            ("ruins_walls_2/wall_office", 2400, 84), ("ruins_walls/wall_a", 2920, 49)])
lv.ground()

lv.node("Geometry", type_="Node2D")
# A: scaffold and a guarded girder over the loading street.
lv.piece("StreetScaffold", "scaffold", 1500, 721)
lv.piece("StreetGirder", "girder_bridge_solid", 2050, 520)
lv.piece("StreetSlab", "slab_short", 2650, 640)
# B: the container yard. The stacks are solid (climbed with a ledge grab), a slab runs on from
# the first one, a catwalk spans the middle and the last two stacks are a jump apart.
STACK_TOP = GROUND - 353
lv.piece("YardStack1", "container_stack_solid", 3500, STACK_TOP)
lv.piece("YardSlab1", "slab_medium", 3990, STACK_TOP)  # one-way: guards walk under it
lv.piece("YardCatwalk", "catwalk_solid", 4550, 470)
lv.piece("YardStack2", "container_stack_solid", 4960, STACK_TOP)  # clear of the catwalk
lv.piece("YardStack3", "container_stack_solid", 5600, STACK_TOP)
lv.piece("YardScaffold", "scaffold", 5900, 721)
lv.piece("YardStackGate", "container_stack_solid", 6200, STACK_TOP)
# Arena high ground (Kaia's defence): a low step and a catwalk on the outer crane towers, above
# the Hauler's head. Charges and slams cannot reach the catwalks; the winches can only be shot
# from the floor, and the Hauler throws debris at her up there.
lv.piece("ArenaStepL", "slab_short", 6620, 650)
lv.piece("ArenaCatwalkL", "catwalk", 6850, 420)
lv.piece("ArenaStepR", "slab_short", 9180, 650)
lv.piece("ArenaCatwalkR", "catwalk", 9450, 420)

# Props Kaia can stand on: a crate by the girder, and the container wreck as a one-way step
# up to the slab (the yard guard patrols past in front of it).
lv.prop_piece("Crate", "crate", 2300, solid=True)
lv.prop_piece("Wreck1", "container_wreck", 4250)
lv.props([("Drums", "ruins_dressing/drum_stack", 650, 281), ("Lamp", "ruins_dressing/streetlamp", 1050, 482),
          ("Bags", "ruins_dressing/sandbags", 2900, 159)], back=("Drums", "Lamp", "Bags"))

lv.pickups("ammo", [("Ammo1", 2050, 520), ("Ammo2", 4550, 470)])
lv.pickups("medkit", [("Medkit1", 5600, STACK_TOP), ("Medkit2", 6200, STACK_TOP)])

lv.soldiers([("SoldierStreet", 1500, GROUND, 250, -1), ("SoldierGirder", 2050, 520, 120, 1),
             ("SoldierYard", 4300, GROUND, 400, 1), ("SoldierCatwalk", 4550, 470, 90, -1),
             ("SoldierYardEnd", 5600, STACK_TOP, 120, -1)],
            [("ReinforcementsStart", 300), ("ReinforcementsYard", 6430)])

# --- the arena -------------------------------------------------------------------------
CRANE = lv.res("PackedScene", "res://scenes/levels/common/crane.tscn")
lv.node("Cranes", type_="Node2D")
for name, x, flipped in (("CraneA", 6850, False), ("CraneB", 7285, False), ("CraneC", 9450, True)):
    props = {"position": v(x, GROUND)}
    if flipped:
        props["flipped"] = "true"
    lv.node(name, "Cranes", instance=CRANE, **props)
lv.pickups("ammo", [("ArenaAmmoL", 6700, GROUND), ("ArenaAmmoR", 9200, GROUND)])
for i in (-2, -1):  # both arena boxes come back, so the fight never runs out of ammo
    lv.nodes[i] += "\nrespawn_time = 8.0"

lv.node("Boss", type_="Node2D")
lv.node("Hauler", "Boss", instance=lv.res("PackedScene", "res://scenes/enemies/hauler.tscn"),
        position=v(9000, GROUND), arena_left=f"{ARENA_LEFT:g}.0", arena_right=f"{END:g}.0")
for name, x in (("BossReinforcementL", ARENA_LEFT + 80), ("BossReinforcementR", END - 80)):
    lv.node(name, "Boss", "Marker2D", position=v(x, GROUND), groups=["boss_reinforcement"])

lv.flow()
lv.radio("RadioYard", 500, "res://scenes/levels/act1/radio/echo_yard.tres")
lv.hints([("HintRoll", 5650, 6350, "ACT1_L3_HINT_ROLL", ["roll"]),
          ("HintCrane", ARENA_TRIGGER, ARENA_TRIGGER + 900, "ACT1_L3_HINT_CRANE", ["shoot"]),
          ("HintTower", 8300, 9100, "ACT1_L3_HINT_TOWER", [])])
lv.checkpoints([(3150, GROUND), (6420, GROUND)])

ARENA = "Flow/Arena"
lv.node("Arena", "Flow", "Area2D", position=v(ARENA_TRIGGER, GROUND),
        script=lv.res("Script", "res://scripts/levels/boss_arena.gd"),
        intro_conversation=lv.res("Resource", "res://scenes/levels/act1/radio/echo_hauler.tres"),
        outro_conversation=lv.res("Resource", "res://scenes/levels/act1/radio/echo_hauler_down.tres"),
        camera_left=f"{ARENA_LEFT - 150:g}.0", camera_right=f"{END:g}.0")
lv.node("Shape", ARENA, "CollisionShape2D", position=v(0, -350), shape=lv.rect("Shape_arena", 100, 700))
lv.node("Gate", ARENA, "StaticBody2D", position=v(ARENA_LEFT - ARENA_TRIGGER, 0))
lv.node("Shape", ARENA + "/Gate", "CollisionShape2D", position=v(0, -900), shape=lv.rect("Shape_gate", 60, 1800),
        disabled="true")
# The gate leaf stands outside the arena, its right edge on the gate line.
lv.node("Visual", ARENA + "/Gate", "Sprite2D", visible="false", scale="Vector2(0.9, 0.9)",
        position=v(-301 * 0.9 + 30, -209 * 0.9), texture=lv.res("Texture2D", "res://assets/environments/ruins/ruins_freight_yard/arena_gate.png"))
lv.node("Exit", ARENA, instance=lv.res("PackedScene", "res://scenes/levels/common/level_exit.tscn"),
        position=v(END - 150 - ARENA_TRIGGER, 0))

lv.player(250)
lv.write("scenes/levels/act1/act1_level3.tscn", music="res://assets/audio/music/act1_ambient.wav")
