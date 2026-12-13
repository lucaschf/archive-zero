# Ruins of Halden: tiles and parallax (Act I)

Palette: grey concrete, rust, sunset orange; dark city skyline. Pure side view, no perspective.
Kaia is 256 px tall in game; tiles are 128 px. Same cel-shaded comic style as the characters
(attach `art/source/characters/kaia/kaia_run.png` as the style reference).

Environment prompts end with this block instead of the character STYLE LOCK:

```
ENV STYLE LOCK: 2D side-scrolling action game environment art, hand-drawn cel-shaded comic style matching the attached character reference, clean dark brown outlines, 3-tone cel shading, light from top-left. Strict orthographic side view, no perspective, no vanishing point. No characters, no text, no labels, no grid lines, no numbers. Crisp edges.
```

## ruins_tiles (tile sheet)

```
Generate an image. Game tile sheet for a ruined city level: a grid of 4 columns by 2 rows of SQUARE tiles, all the same size, separated by wide gaps of solid flat pure green #00FF00. Each tile is drawn edge to edge inside its square and tiles seamlessly with copies of itself left and right. Row 1: (1) ground surface: cracked grey asphalt and concrete top with a thin layer of rubble and dust on the top edge, dirt and broken concrete below; (2) ground fill: packed dirt with buried concrete chunks and rebar, no top edge, tiles in all directions; (3) concrete building wall: weathered grey concrete panels with rust stains; (4) the same concrete wall with a broken hole showing rusty rebar. Row 2: a one-way platform made of a broken concrete floor slab, 3 tiles: (5) left end with jagged broken edge and bent rebar, (6) middle section that repeats, (7) right end with jagged broken edge; (8) a rusty steel I-beam girder section that repeats horizontally. Platform tiles are only the slab, about one third of the tile tall, at the top of the tile, the rest of the square is green.
<ENV STYLE LOCK>
```

## ruins_sky (parallax, far)

```
Generate an image. Wide 16:9 background sky for a 2D side-scrolling game: dramatic sunset over a ruined city, deep orange and amber near the horizon fading to dusty purple at the top, a few long flat cel-shaded clouds, a large hazy sun low near the bottom. No buildings, no ground, nothing in front of the sky. The left and right edges must match so the image tiles seamlessly horizontally.
<ENV STYLE LOCK>
```

## ruins_far_city (parallax, back layer)

```
Generate an image. Wide 16:9 parallax background layer for a 2D side-scrolling game: a distant ruined city skyline as a dark flat silhouette, dark purple-brown, with broken skyscrapers, snapped antennas, a collapsed bridge and a few tiny lit windows, very little interior detail. All buildings stand on one flat straight baseline along the bottom edge of the image. Everything above the skyline is solid flat pure green #00FF00, no sky, no glow, no fog. The left and right edges must match so the layer tiles seamlessly horizontally.
<ENV STYLE LOCK>
```

## ruins_mid_ruins (parallax, middle layer)

```
Generate an image. Wide 16:9 parallax middle layer for a 2D side-scrolling game: closer collapsed buildings of a ruined city in grey concrete and rust, lit from the left by an orange sunset, with exposed floors, dangling cables, a tilted billboard frame, rubble piles and dead trees. Less detail than the foreground, slightly hazy orange tint. All of it stands on one flat straight baseline along the bottom edge of the image. Everything above and between the buildings is solid flat pure green #00FF00, no sky, no glow. The left and right edges must match so the layer tiles seamlessly horizontally.
<ENV STYLE LOCK>
```
