---
name: sprout-lands-pixel-art
description: Use when drawing or redrawing ANY 2D pixel-art sprites (animals, NPCs, monsters, weapons, artisan machines, furniture, crops, items, icons, UI) for Skyanchor Farm: Horizons! so they match the official Sprout Lands palette and delicate 1px colored-outline aesthetic extracted from asset_raw.
---

# Sprout Lands Pixel-Art Style Guide (Official Palette & Asset DNA)

Every new sprite drawn for **Skyanchor Farm: Horizons!** MUST pull colors directly from the official 12-ramp **Sprout Lands palette** extracted from `asset_raw/Sprout Lands - Sprites - Basic pack/Sprout Lands color pallet/Sprout Lands defautlt palette.png` and follow the 1px colored-outline, cozy rounded-chibi proportions of the base pack.

---

## 1. Official 12-Ramp Sprout Lands Color Palette (97 Colors)

> **Golden Rule:** **NEVER use pure black `#000000` or generic dark gray for outlines.** Pick the **step-2 (or step-1 for eyes/deep crevices)** hue-shifted dark tone from the material's own ramp below!

| Material / Ramp | Deepest / Eye | **1px Outline** | Dark Shadow | Mid Shadow | Base Fill | Mid Light | Highlight | Specular / Cream |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1. Signature Wood / Cream / UI** | `#754c60` | **`#90625d`** | `#aa7959` | `#b68962` | `#c49a6c` | `#dcb98a` | `#e8cfa6` | `#f3e5c2` |
| **2. Rose / Pink / Berry** | `#713970` | **`#8a4a70`** | `#a35b70` | `#af6776` | `#bd757e` | `#d99a9a` | `#e8b5ac` | `#f3d8c5` |
| **3. Warm Orange / Amber / Gold** | `#6b4b5b` | **`#865161`** | `#a16159` | `#ba7c54` | `#d79e61` | `#eeba77` | `#f2cf8c` | `#f7ebaa` |
| **4. Yellow / Cheese / Butter** | `#795e53` | **`#957a4b`** | `#b09643` | `#bfa954` | `#d4c169` | `#eae178` | `#eeee9b` | `#f3f2c0` |
| **5. Warm Meadow Green** | `#566560` | **`#67835c`** | `#78a158` | `#8db15d` | `#a4c263` | `#c0d470` | `#d2e077` | `#e8eeaa` |
| **6. Cool Forest / Foliage** | `#505e77` | **`#5f7a79`** | `#6e967c` | `#82a884` | `#97bb8e` | `#aed499` | `#c2e09a` | `#dff0bb` |
| **7. Aqua / Teal / Mint** | `#4a588e` | **`#577297`** | `#658ca1` | `#7ba6b4` | `#8cbfc2` | `#9bd4c3` | `#b1e0be` | `#d6f1cd` |
| **8. Sky Blue / Water / Ice** | `#4c468b` | **`#555793`** | `#5f699c` | `#7180b1` | `#8599c7` | `#92b2d4` | `#99c5de` | `#cbe0de` |
| **9. Indigo / Amethyst Crystal** | `#504086` | **`#5c4e92`** | `#685d9e` | `#766daa` | `#867fb8` | `#a09dd4` | `#bcafde` | `#ddd5de` |
| **10. Lavender / Magic** | `#583f83` | **`#694a87`** | `#7b568c` | `#90689f` | `#a77bb3` | `#c89dd1` | `#d8b1e0` | `#ebd6e0` |
| **11. Warm Earth / Clay / Bark** | `#645552` | **`#7b6762`** | `#8c7369` | `#9d866f` | `#b2a486` | `#c4bc93` | `#ded9ab` | `#f0efb9` |
| **12. Stone / Iron / Silver / Glass** | `#353738` / `#474a4b` | **`#545959`** / **`#6b7470`** | `#818b83` | `#9da89a` | `#c1c8b9` | `#dce0d2` | `#f3f4e7` | — |

- **Ground Shadow (all actors, props, machines):** `#4c4488` at alpha `30–40` (soft cool lavender-slate oval under feet/base).
- **Character / NPC Outline:** `#865856` or `#90625d` (warm plum-brown); **Eyes:** `1×2px` or `1×1px` `#754c60` (never pure black).

---

## 2. Standard Canvas Sizes & Proportions

| Asset Category | Canvas / Frame Size | Layout & Scale Rules |
| :--- | :--- | :--- |
| **Inventory Item / Food / Seed / Tool Icon** | `16×16` RGBA | Keep `1–2px` transparent padding around edges; crisp 1px colored outline; 2–3 tone shading + 1px specular shine (`#f3f4e7` or `#f3e5c2`). |
| **Artisan Machine / Crafting Station / Prop** | `16×24` or `20×22` (or `2×1` working spritesheet `32×24`) | Bottom base aligned to `16px` tile footprint; warm wooden frame (`#90625d` / `#c49a6c` / `#dcb98a`) + stone/metal accents (`#6b7470` / `#9da89a` / `#dce0d2`). |
| **NPC / Humanoid Character** | `32×32` per frame (body `12–14px` wide × `16–18px` tall) | Match `player_walk_48x48.png` exact chibi height (`18px`) so NPCs never tower over the farmer. Feet sit at `y=29..30` inside `32×32`. |
| **NPC Close-up Portrait** | `24×24` RGBA | Head + shoulders fill `20×22` of the frame; big expressive eyes with 1px white sparkle (`#f3f4e7`), rosy cheeks (`#e8b5ac`). |
| **Livestock / Small Monsters** | `32×32` per frame (`96×64` `3×2` or `128×64` `4×2`) | Always pad smaller critters (`16×16`) into `32×32` with feet on `y=30` so ShopUI and in-world pixel scale stay 1:1 with `animal_cow.png`. |
| **UI 9-Slice Panels / Scrollbars / Speech Bubbles** | `8×10` to `30×28` RGBA | Always cut 1px corner pixels for pixel-rounded corners (never sharp square or vector anti-aliased). Use `texture_margin = 3..8` in `StyleBoxTexture`. |

---

## 3. Pixel-Art Craft Rules (Anti-Jagged & Cozy Polish)

1. **Hue-Shifted 3-Step Shading:** Every surface gets a highlight (top-left light source), base fill, and warm/cool shifted shadow (bottom-right).
2. **No Double-Thick Corners ("L-Jaggies"):** On curved edges (bottles, cheese wheels, bowls, slimes, hats), omit the outer corner pixel so the 1px outline flows diagonally.
3. **Readable Silhouettes at 1× Scale:** Prioritize iconic, unmistakable silhouettes (e.g., S-curved eel vs round fish; gleaming gold boulder vs dark iron boulder; wooden screw press for cheese vs glass-jar churn for mayo).
4. **Always Visually Verify:** After generating any sprite via Python ASCII-grid script (`PIL.Image`), **always** inspect it via `read_file` AND run `godot --headless --path . --import` before considering it done.
