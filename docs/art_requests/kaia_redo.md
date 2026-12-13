# Kaia: idle and ledge climb redo

Both sheets replace the Phase 1 "redo" sources. Attach `art/source/characters/kaia/kaia_model_sheet.jpg`
and `art/source/characters/kaia/kaia_run.png` (style and scale reference).

## kaia_idle.png (4 frames)

```
Generate an image. Use the attached model sheet as the exact character design of Kaia Voss, and the attached run sheet for the drawing style and scale. Sprite sheet, 4 frames in one row with wide gaps between figures, of Kaia: idle standing breathing loop. Every frame is a pure strict side profile facing right, exactly like the run sheet, never three-quarter view: only one eye visible, nose in profile, the far shoulder hidden behind the body. Relaxed stance, feet planted in the same place in every frame, near hand resting by the holstered pistol on her right thigh, mechanical arm on her LEFT side (the far side), scarf hanging behind her with only a small movement between frames, subtle chest rise and fall. Same scarf length and same holster in all frames. Keep every figure fully inside the image with margin on both sides.
<STYLE LOCK>
```

## kaia_ledge_climb.png (4 frames)

```
Generate an image. Use the attached model sheet as the exact character design of Kaia Voss, and the attached run sheet for the drawing style and scale. Sprite sheet, 4 frames in one row with wide gaps between figures, of Kaia climbing up onto a ledge, facing right. IMPORTANT: draw NO ledge, NO wall, NO lines, NO floor: only the character on the flat green background. Imagine an invisible ledge edge at the SAME height in every frame and position her body relative to it. Frame 1: hanging from the edge with both arms straight up, hands gripping at the top of the frame, legs dangling. Frame 2: pulling up, elbows bent, head reaching hand level, hands still at the same height. Frame 3: chest above the edge, arms pushing down with hands at that same height, one knee coming up. Frame 4: crouched on top of the ledge, feet at the height where her hands were, about to stand. Mechanical arm on her LEFT side. Same scarf length and same holster in all frames. Keep every figure fully inside the image with margin on all sides.
<STYLE LOCK>
```

`<STYLE LOCK>` = the block from CLAUDE.md, unchanged. The ledge climb uses `"pivot": "source"`:
the importer keeps each frame at the height Gemini drew it, so the invisible ledge must stay at one height.
