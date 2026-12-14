# Archive Zero — Game Plan

Working title: **Archive Zero** (pt_BR: *Arquivo Zero*). 2D side-scrolling action/stealth, hand-drawn cel-shaded HD art, Godot 4.

## Story

Kaia Voss returns to Halden to prove the Concord destroyed its own city, and finds out she helped do it.

- **Official story.** Six years ago Halden fell in "the Collapse". The Concord says it was a chain failure in the factories and that everyone was evacuated in time. The city was sealed and became a forbidden zone.
- **Kaia.** Former Concord field engineer. Lost her left arm in the Collapse (now mechanical) and has no memory of the weeks before it. Lives on the edge of the Iron Belt repairing cargo mechs.
- **Inciting incident.** An old radio picks up a transmission from inside Halden. A voice, Echo, says there are still people there and that the truth about the Collapse is in Archive Zero, beneath the city.
- **The truth.** The Collapse was a test. The Concord sealed Halden to train its pacification mechs on a real population; only the elite were evacuated.
- **The twist.** In Archive Zero, Kaia finds the sealing order with her own signature. She designed the mechs' control protocol and her memory was wiped afterwards. Echo is a survivor who recognized her name and brought her in on purpose: only Kaia's credentials open the Archive's core.
- **Ending.** Kaia uses her own credentials to broadcast Archive Zero across the Iron Belt, after defeating the Warden, the boss mech built from her design. Final scene: screens across the Iron Belt showing the files; Kaia walking out over Halden at dawn.
- **Theme.** Truth and responsibility. Kaia is not only the Concord's victim, she is part of what it did. Revenge turns into reparation.

## Acts

| Act | Area | Palette | Main mechanic | Story beat | Boss |
| --- | --- | --- | --- | --- | --- |
| I | Ruins of Halden: surface, collapsed buildings, orange sky, dark city skyline | grey concrete, rust, sunset orange | platforming, melee, learning to hide | Echo's first contact; signs people were still here when the city was sealed | **Hauler**, reprogrammed cargo mech |
| II | Tunnels: metro and service galleries | dark, petrol green, flashlight, red emergency light | stealth: shadows, crouch, drones with vision cones | survivors' graffiti and diaries; Kaia's arm serial appears in a log | **Swarm**, drone nest |
| III | Concord facilities: outpost and mech factory | white, light grey, institutional red, screen cyan | infiltration: lasers, cameras, keycard doors, alarms | the production line of pacification mechs, built from her design | **Enforcer**, exosuit soldier |
| IV | Archive Zero: server core beneath the city | black, cold blue, archive gold | mixed combat and stealth, terminal puzzles | the sealing order with Kaia's signature; who Echo is | **Warden**, boss mech from her project |

Each act: 3 short levels + boss (12 levels + 4 bosses). First playable prototype = Act I only.

## Storytelling (static art, no extra animation)

1. Radio dialogue box with portraits (4 expressions per character). Echo's portrait is static noise until Act IV.
2. Terminals and paper logs found in levels (most of the lore).
3. Survivor graffiti as wall decals in the tunnels.
4. Six still illustrations with captions: opening, end of each act, ending.
5. Short in-level staging with existing animations.

## Sprite batches

**Batch 1 (Act I):** Kaia full set (done) · Concord soldier: model sheet, idle, patrol, suspicious, alert, search, shoot, hurt/death, knocked down (done) · Hauler boss · Ruins tiles (pure side view) · Ruins parallax (sky, far city, mid ruins, separate images) (done) · props (crate, barrel, terminal, paper log, hiding spots) · items and FX (ammo, medkit, keycard, muzzle flash, impact, dust) · opening illustration.

Later batches, one per act: drones, tunnel tiles and Swarm (II); elite soldier, cameras, lasers, keycard doors, factory tiles and Enforcer (III); Archive tiles, core terminals, Echo, Warden, final illustrations (IV).

## Decisions

| Topic | Decision |
| --- | --- |
| Engine | Godot 4, 2D |
| Resolution | 1920×1080 base, `canvas_items`, Kaia 256 px tall |
| Weapon | limited-ammo pistol, unlimited mechanical-arm melee |
| Stealth | hybrid with alarm (see CLAUDE.md) |
| Languages | English (source) and Brazilian Portuguese |

## Boss: Hauler (end of Act I)

The Hauler's armour ignores every attack. The fight combines the arena and Kaia's two weapons:

1. **Hauler attacks.** Charges across the arena, throws debris, slams the ground with its arm.
2. **Kaia uses the arena.** Cargo containers hang from crane jibs over the arena. Kaia's pistol only fires straight ahead, so each crane has a winch box low on its tower: one shot on it drops the container. If it lands on the Hauler, it is stunned for about 3 s and its armour cracks open, exposing the core.
3. **Punch window.** While stunned, a mechanical-arm hit on the exposed core is the only damage that counts.

Three phases, one per broken core, each more aggressive:

- **Phase 1:** predictable charges only, to teach the loop.
- **Phase 2:** adds debris throws; one container falls on its own, so Kaia must lure the Hauler under the others.
- **Phase 3:** calls two soldier reinforcements (alarm system); fewer containers left, ammo must be spent carefully.

Ammo crates in the arena respawn so the player never soft-locks without bullets. The exposed core needs its own art (chest open, glowing).

### Kaia's defence

The Hauler is taller than Kaia's jump and faster than her run, so the arena and her moves give her ways out:

- **Roll.** A new move for the whole game (Shift / left trigger / touch button): a quick ground roll with a short invulnerable window. Rolling through a charge or a slam is the main way to dodge on the floor.
- **Dodgeable charge.** A long, readable wind-up (the Hauler flashes red, eyes first) and the charge stops at the spot Kaia stood when it started, instead of running far past her. A charge hit costs 1 health, not 2.
- **Charge into a crane.** If a charge runs into a crane tower, the Hauler crashes: it is stunned (core exposed) and the shock drops that crane's container. Luring it into a tower and rolling or climbing away is the second way to open the core. It never starts a charge with a tower already between it and Kaia, so she has to stand near the tower as bait.
- **High ground.** Each side of the arena has a low step and a high catwalk above the Hauler's reach, climbed with jumps and ledge grabs. Up there the charge and the slam cannot reach her, but the winches can only be shot from the floor, and the Hauler throws debris at her when she stays high.
