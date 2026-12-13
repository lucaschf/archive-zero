# Art request: Concord soldier (Batch 1)

Status: **waiting for Gemini art.** The soldier AI runs on a drawn placeholder
(`scripts/enemies/concord_soldier.gd`, `_draw`). When the sheets arrive they go through the
normal pipeline (`art/source/characters/concord_soldier/`, manifest entry, `pack_all.py`,
`build_spriteframes.gd`) and the scene gets `sprite_frames` set.

## Order

1. Model sheet first (attach `kaia_model_sheet.jpg` as the style reference).
2. Every animation sheet after that: attach the **soldier model sheet** (and Kaia's for style).
3. Save each image as `art/source/characters/concord_soldier/<file name below>`.

## Design (keep identical in every image)

- Adult male soldier of the Concord, same realistic proportions as Kaia, slightly bulkier.
- Grey-blue tactical uniform; light grey armor plates on chest, shoulders, forearms and shins.
- Full helmet with a dark visor and one thin red horizontal light stripe across the visor. No face visible.
- Red Concord armband on the LEFT upper arm with a simple white circular emblem (no text).
- Compact black carbine rifle with a sling; held in both hands, barrel pointing forward.
- Black boots, utility belt with two pouches. No green anywhere.

## Prompts

### 1. `concord_soldier_model_sheet.png`

```
Character model sheet of a Concord soldier for a 2D side-scrolling action game, three full-body views in a row with wide gaps: front view, side view facing right, back view. Adult male soldier, realistic proportions, slightly bulkier than the reference character. Grey-blue tactical uniform with light grey armor plates on chest, shoulders, forearms and shins. Full helmet with a dark visor and one thin red horizontal light stripe across the visor, no face visible. Red armband on his LEFT upper arm with a simple white circular emblem, no text. Compact black carbine rifle with a sling held in both hands, barrel pointing forward and slightly down. Black boots, utility belt with two pouches. Same neutral standing pose in all three views.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

(The "strict side view" line applies to the middle figure; front and back views are the exception for the model sheet only.)

### 2. `concord_soldier_idle.png` (4 frames, loop)

```
Sprite sheet, 4 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: idle standing guard, rifle held low across the body in both hands, subtle breathing motion (chest rises and falls, shoulders shift slightly), feet planted in the same place in every frame.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 3. `concord_soldier_patrol.png` (8 frames, loop)

```
Sprite sheet, 8 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: calm patrol walk cycle, rifle held low in both hands, relaxed steady pace, full walk cycle with contact, down, passing and up poses for each leg, the front leg alternating correctly.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 4. `concord_soldier_suspicious.png` (4 frames, plays once, last frame held)

```
Sprite sheet, 4 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: he stops walking because he noticed something ahead. Frame 1 stopping mid-step, frame 2 head tilts forward to look, frame 3 rifle raised halfway, frame 4 cautious stance leaning slightly forward, rifle half raised, looking ahead.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 5. `concord_soldier_alert.png` (3 frames, plays once, last frame held as combat stance)

```
Sprite sheet, 3 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: he spots the enemy. Frame 1 startled flinch, frame 2 snapping the rifle up to the shoulder, frame 3 firm combat stance aiming the rifle straight forward at chest height, feet wide apart.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 6. `concord_soldier_search.png` (6 frames, loop)

```
Sprite sheet, 6 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: slow cautious searching walk cycle, rifle raised to the shoulder and aimed forward, knees slightly bent, careful heel-to-toe steps, the front leg alternating correctly.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 7. `concord_soldier_shoot.png` (4 frames, plays once)

```
Sprite sheet, 4 frames in one row with wide gaps, of the Concord soldier from the attached model sheet in the same combat stance in every frame, aiming the rifle straight forward at chest height: frame 1 aiming, frame 2 firing with a small bright orange muzzle flash at the barrel tip, frame 3 recoil with the rifle kicked slightly up, frame 4 back to aiming. Feet do not move.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 8. `concord_soldier_hurt_death.png` (6 frames: 2 hurt + 4 death)

```
Sprite sheet, 6 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: frames 1 and 2 hurt reaction, hit in the chest from the front, staggering backwards with the rifle swinging down; frames 3 to 6 death, falling backwards: knees buckling, falling on his back, lying flat on the ground on his back with the rifle dropped beside him.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

### 9. `concord_soldier_knocked_down.png` (4 frames, plays once, last frame held)

```
Sprite sheet, 4 frames in one row with wide gaps, of the Concord soldier from the attached model sheet: knocked out silently by a blow from behind. Frame 1 head jolts forward, frame 2 knees buckle and the rifle slips from his hands, frame 3 falling forward, frame 4 lying face down on the ground, unconscious, rifle beside him.
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

## Checklist for each image

Armband on his LEFT arm, rifle not changing size or shape, visor stripe present, helmet
fully closed, front leg not swapping between frames, nothing green on him, no floor line.
