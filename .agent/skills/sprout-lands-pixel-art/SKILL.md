---
name: sprout-lands-pixel-art
description: Use when drawing or redrawing 2D pixel-art sprites (animals, NPCs, props, items, icons) for Skyanchor Farm: Horizons! so they match the exact delicate 1px Sprout Lands aesthetic of animal_cow.png.
---

# Sprout Lands Cozy Pixel-Art Style Guide (Skyanchor Farm: Horizons!)

Use this skill whenever creating or updating pixel-art sprites in `res://assets/` so every sprite looks drawn by the same hand as the game's reference Sprout Lands cow (`assets/sprites/animals/animal_cow.png`).

## 1. Core Visual DNA (Extracted from Reference `animal_cow.png`)

Never use pure black (`#000000`) outlines, harsh saturated neon colors, or chunky low-res frames that make 1px outlines look twice as thick next to `32×32` sprites.

### Master Palette (Warm, Soft, Low-Contrast Cozy Tones)
| Role | Hex | RGBA | Usage |
| :--- | :--- | :--- | :--- |
| **Warm Soft Outline** | `#90625d` | `(144, 98, 93, 255)` | Universal 1px outline for animals, wood, warm characters, and cozy props |
| **Foliage Outline** | `#567662` | `(86, 118, 98, 255)` | Soft green outline for trees, bushes, crops |
| **Stone Outline** | `#6b7470` | `(107, 116, 112, 255)` | Soft slate outline for rocks, stone, iron |
| **Crystal Outline** | `#685d9e` | `(104, 93, 158, 255)` | Soft violet outline for crystals & sky magic |
| **Eyes (1×2px vertical)** | `#754c60` | `(117, 76, 96, 255)` | Plum-brown vertical `1×2px` eyes (blink becomes `2×1px` horizontal) |
| **Ground Shadow** | `#4c4488` | `(76, 68, 136, 30)` | Ultra-soft translucent cool-violet oval (`alpha = 30`) that blends into grass, dirt, and wood UI |
| **Warm Cream** | `#f3e5c2` | `(243, 229, 194, 255)` | Primary light body / highlight (prefer over harsh `#ffffff`) |
| **Warm Tan Shade** | `#dcb98a` | `(220, 185, 138, 255)` | Belly shading, spots, feathers, warm wood midtone |
| **Soft Pink** | `#e8b5ac` | `(232, 181, 172, 255)` | Snouts, ears, rosy cheeks, pig midtone |
| **Soft Pink Shade** | `#d99a9a` | `(217, 154, 154, 255)` | Pink underside shading & nostrils |

## 2. Canvas & Spritesheet Conventions

- **Animals & Small Creatures:** Always use **`96×64` (`3×2` grid of `32×32` frames)** so 1px outlines stay thin and consistent across both world view and `ShopUI` cards!
  - Subject sits grounded near the bottom of each `32×32` cell (`y = 12..29`), leaving headroom for ears, combs, horns, and hats.
  - **Row 0 (Idle — 3 frames):**
    - Frame `0`: Default standing pose.
    - Frame `1`: Cute blink (`1×2px` eyes collapse to `2×1px` horizontal).
    - Frame `2`: Subtle life motion (tail wag / ear twitch / wing flutter `1px` up).
  - **Row 1 (Walk — 2 frames):**
    - Frame `3`: Stride A (legs splayed outward).
    - Frame `4`: Stride B (body bob `1px` down, legs inward).
- **Icons / Inventory Items:** `16×16` with `1–2px` transparent padding, 1px colored soft outline.

## 3. Pixel-Art Craft Rules (Prevent "AI / Boxy / Thick" Look)

1. **Hand-craft via ASCII pixel grids in Python (`PIL.Image`)** rather than drawing thick `ImageDraw.ellipse(..., outline=...)` on tiny `16×16` canvases — `ImageDraw.ellipse` creates double-thick corners and muddy silhouettes.
2. **Trim jagged outline corners (Anti-Jagged 1px Outline):** On curved diagonals, never stack 2 outline pixels forming a 90° L-corner outside the silhouette; keep outlines strictly 1px clean along curves.
3. **Limit palette to 5–8 cohesive colors per sprite:** Base light, midtone, underside shadow, accent (comb/snout/spots), 1px outline, eye color, and `alpha=30` ground shadow.
4. **Always inspect visually with `read_file` right after generating** and run `godot --headless --path . --import` so `.import` metadata updates cleanly.
