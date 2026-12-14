# Vertical buildings (Act I, levels 1 and 2)

Status: **approved by Lucas and built** (levels 1 and 2). Positions below are the built ones;
`tools/levels/act1_level1.py` and `act1_level2.py` are the reference.

## Goal

Act I is mostly left to right. Inside the ruined buildings Kaia should instead work her way
up and down through several floors: ladders, holes in the floors, blocked corridors, a guard
on each floor. The mechanic only: no level or art is taken from any existing game.

## Rules for every building

- **Storey height 660 px** (what the current upper floor already uses): floors at
  `F0 = 900` (street, `GROUND`), `F1 = 240`, `F2 = -420`, `F3 = -1080`. The interior slab is
  372 px deep, so each storey keeps the 288 px of headroom Kaia (256) and the soldiers
  already fit under.
- **No floor can be reached by jumping** (jump apex is ~300 px; a ledge grab reaches
  ~550). Ways between floors:
  - **up:** a ladder through a hatch (one-way `interior_slab`), or a column/rubble step
    plus a ledge grab on a `_solid` slab edge;
  - **down:** drop through a hole (a gap between slabs, or the broken end of
    `interior_slab_broken`) or climb down a ladder.
- **Blockages force the route.** Each floor is cut by a floor-to-ceiling plug of debris
  (solid, no ledges), so Kaia has to change floors to get past it. Until the rubble art
  exists, the plug is the interior column art wedged under the slab above
  (`Level.plug()`). A plug only goes under a solid slab: under a one-way hatch Kaia could
  jump onto its top.
- **One guard per floor**, patrolling his own slab (`_floor_ahead` already turns soldiers
  at slab ends and holes). Hatches are where guards on two floors see each other (already
  tested: `seen_through_hatch`). A gunshot (1100 px radius) is heard one floor up and down,
  which is the point: shooting inside a building wakes the whole building.
- **Pickups reward detours**, never sit on the forced route: the far end of a floor
  Kaia only has to cross.

## Level 1: Outer District (3 floors, up then down)

Teaching level, so three floors and a simple switchback. The building keeps its place
(x 4840-7440, 6 wall columns); nothing else in the level moves.

```
F2 -420  [=medkit=][hatch]==========SoldierTop==========)  hole
                     H                                  v
F1  240  [hatch]=====H==SoldierUpper==|plug|      [==ammo=======)  hole
            H                         |    |                     v
F0  900  ===H======SoldierGround======|plug|======================== grenade ==> courtyard
       4840  5106     5640           6180-6380     6781-7219  (F2 ends 7090)     7440
```

- **F0:** enter from the street; ground guard (5700 ±300). A plug at 6180-6380 blocks the floor.
- **Ladder A** (5106) to **F1**: guard (5850 ±200), with ladder B (5640) inside his patrol,
  so he has to be dealt with or timed. The same plug blocks F1.
- **Ladder B** to **F2**: guard (6550 ±200) facing away from the hatch, so climbing out behind
  him is the takedown lesson again, one floor up. Medkit at F2's left end (5300, detour).
- **Down:** F2 ends broken at 7090: drop onto F1's far slab (6781-7219, ammo there), whose
  right edge drops to F0 past the plug, out to the courtyard.

## Level 2: Fallen Quarter (4 floors, up the left, down the right)

The apartment block grows to 7 wall columns (x 6900-9930) and four floors; section D
(checkpoint yard) moves 1200 px right (`END` 12500 -> 13700), so the yard scaffold keeps a
run-up clear of the building's first floor.

```
F3 -1080  [hatch]=====roof, open sky=====Lookout(still, facing right)====)  hole
             H                                                          v
F2  -420  [==H==][hatch]====SoldierSecond== medkit |plug|       [===========)  hole
                    H                                                          v
F1   240  [hatch]===H==teddy==SoldierUpper==|plug|       [===SoldierFar== ammo ==]
             H                              |    |                             v
F0   900  ===H====school bag===SoldierGround|plug|================================> yard
        6830 7230 7720                    8020-8220  8680-8880  9050-9919     ~9930
```

- **Entry:** from the rooftop route (Roof2 at 400) or the street, ladder (6830) to F1, as before.
- **F1:** the child's room (teddy bear stays); guard (7500 ±180). A plug at 8020-8220
  blocks F0 and F1.
- **Ladder** (7720) to **F2**: guard (8150 ±220) walking toward that hatch; Kaia waits on the
  ladder below it until he turns. Medkit at 8560, before a second plug (8680-8880).
- **Ladder** at F2's left end (7230) to **F3, the roof**: broken walls, open sky. A lookout
  (8700) stands still facing out (right): sneak up behind him.
- **Down the light well:** the roof ends broken at 9533; Kaia drops onto a short F2 slab
  (9381-9819), off its right end onto F1's far slabs (9050-9919) behind a guard facing left
  (ammo there), then down to F0 past the plug and out to the yard.
- A checkpoint on F2 by the roof ladder (7450), so a fall from the roof does not cost the
  whole building. The building's reinforcement spawn is on F2 too (7369).

## Camera and backdrop

- `player(top_limit)`: top floor minus 700 (`-1120` for level 1, `-1780` for level 2), so
  the camera (Kaia - 160, half a screen 540) shows the floor Kaia stands on and the slab
  above. Elsewhere nothing changes: the camera follows Kaia.
- **Look-down areas** (`Level.look_down()`, `scripts/levels/look_down_area.gd`) at every hole:
  while Kaia stands near the edge the camera eases 300 px down and zooms out to 0.85, so the
  floor she would land on is on screen before she drops (playtest: without it the floor
  below was off screen and the drops felt blind).
- `interior()` gets a `rows` argument instead of the fixed two rows: enough rows of wall
  sections to cover from the street to ~300 px above the top floor (level 1: 4 rows of 443,
  level 2: 5 rows of 522). `broken` columns apply only to the top row (sky above).
- The sky layer barely scrolls vertically (`scroll_scale.y = 0.02`) so it stays on screen;
  the far debris layer scrolls out below, which is right when high up. Captures will check
  it; if the top of the sky texture shows, a flat `ColorRect` in its top colour goes above it.
- `soldiers()` reinforcement spawns and `hints()` get an optional floor `y`, so the alarm can
  send reinforcements to an upper floor and hints work above the street.

## Tests

`test_level` gains one route per level: walking right on F0 stops at the plug; the ladders
lead to each floor; the drops land on the right slab past the plugs; Kaia reaches the
building's exit side. `test_soldier`, `test_kaia` and `test_boss` must stay green
(no script changes are planned, only level generators and `level_builder.py`).

## New art (Gemini)

Not needed to build the routes (current pieces work as placeholders), but the building would
look repetitive: four or five rows of the same two wall sections. Three sheets, in order of
value. Environment prompts end with the project's `ENV STYLE LOCK` (from
`docs/art_requests/ruins_environment.md`), because the character `STYLE LOCK` describes a
character facing right; attach `ruins_interior.png` as the style reference.

### ruins_interior_upper (wall sections for upper storeys)

```
Generate an image. Sprite sheet of 4 separate interior wall sections of a ruined concrete apartment building for a 2D side-scrolling game, seen from inside, all exactly the same size and proportion as the attached interior_wall reference (a little wider than tall), in one row with wide gaps between them: (1) wall with a large blown-out window, jagged broken concrete around it and a few bent rebars, the hole fully transparent green so the sky shows through in game; (2) cracked wall with water stains, exposed rebar and loose electric cables hanging from the top; (3) wall with an empty stairwell doorframe and a faded stencilled arrow pointing up painted beside it; (4) wall whose top edge is broken off unevenly, for the highest storey. Grey concrete, rust, sunset orange light from top-left. Each section fills its rectangle edge to edge. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient.
ENV STYLE LOCK: 2D side-scrolling action game environment art, hand-drawn cel-shaded comic style matching the attached character reference, clean dark brown outlines, 3-tone cel shading, light from top-left. Strict orthographic side view, no perspective, no vanishing point. No characters, no text, no labels, no grid lines, no numbers. Crisp edges.
```

### ruins_collapse (floor-to-ceiling blockages)

```
Generate an image. Sprite sheet of 2 separate pieces of collapsed building debris for a 2D side-scrolling game, in one row with wide gaps between them, pure side view: (1) a pile of broken concrete slabs, bricks and twisted rebar that fills a corridor from floor to ceiling, about 1.4 times as wide as tall, with a flat bottom edge and a flat top edge where it is wedged against the ceiling; (2) a single fallen concrete floor slab leaning diagonally from the floor up to the ceiling, with rubble at its foot, about as wide as tall, flat bottom edge. Grey concrete and rust, dust on top surfaces. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor line, no cast shadow.
ENV STYLE LOCK: 2D side-scrolling action game environment art, hand-drawn cel-shaded comic style matching the attached character reference, clean dark brown outlines, 3-tone cel shading, light from top-left. Strict orthographic side view, no perspective, no vanishing point. No characters, no text, no labels, no grid lines, no numbers. Crisp edges.
```

### ruins_stairs (optional: broken stair flight)

Needs a small `env_scenes.py` change (a sloped one-way collider from two points on the
drawn steps). It would replace some ladders with walking up and down, which reads better
in a building. Can come in a second pass.

```
Generate an image. One concrete interior staircase flight of a ruined building for a 2D side-scrolling game, strict side view: about 12 steps rising from bottom-left to top-right at 35 degrees, with a thin metal handrail, the top three steps snapped off and hanging by rebar, chunks of concrete missing from the underside. Grey concrete and rust, dust on the treads. One piece only, centered, with a wide empty margin. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor line, no cast shadow.
ENV STYLE LOCK: 2D side-scrolling action game environment art, hand-drawn cel-shaded comic style matching the attached character reference, clean dark brown outlines, 3-tone cel shading, light from top-left. Strict orthographic side view, no perspective, no vanishing point. No characters, no text, no labels, no grid lines, no numbers. Crisp edges.
```
