# Skyanchor Farm: Horizons!

> **A cozy sky-island farming & exploration game** — 2D top-down pixel art built with **Godot 4.7** (`GL Compatibility`, GDScript).

## Overview

In **Skyanchor Farm: Horizons!**, you live on a floating home island above the clouds. Each day, the sky brings one new drifting island within reach. Tend your farm at home, study the sky map, and board your automated hot-air balloon to explore, gather resources, and discover rare special islands that you can permanently anchor with a **Sky Anchor** to expand your own archipelago.

### Key Highlights
- **Cozy Home Farm:** Till, plant, water, and harvest crops at your own pace without combat or punishing loss mechanics.
- **One New Drifting Island Every Day:** Weighted random island encounters with clear previews, departure warnings, and safe return guarantees.
- **Automated Balloon Travel:** Pick your destination on the map and explore directly on foot upon arrival.
- **Sky Anchoring:** Craft a Sky Anchor to permanently keep eligible special islands as part of your persistent sky archipelago.

## Project Documentation

*(Internal design and planning docs are maintained in Vietnamese.)*
- [Game Design Document (`docs/GDD.md`)](docs/GDD.md)
- [Technical Architecture (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Development Plan P0 → P5 (`docs/PLAN.md`)](docs/PLAN.md)
- [Progress Tracker (`docs/PROGRESS.md`)](docs/PROGRESS.md)
- [Git & PR Workflow (`docs/GIT_WORKFLOW.md`)](docs/GIT_WORKFLOW.md)

## Getting Started & Testing

- **Engine:** Godot 4.7 (`GL Compatibility`)
- Open `project.godot` in the Godot Editor to run the project.
- Run the headless core logic unit tests:
  ```powershell
  godot --headless --path . -s res://tests/run_tests.gd
  ```

---

## Credits & Asset License

Some or all visual, UI, font, and audio assets in `assets/` are from **Sprout Lands** (Basic Pack, UI Basic Pack, and Sorry Pack) by **Cup Nooble**:

- **Author:** Cup Nooble
- **Source:** [Sprout Lands Asset Pack on itch.io](https://cupnooble.itch.io/sprout-lands-asset-pack)

### Cup Nooble Asset Licensing Terms (Basic Pack)
While this project is open-source, all **Sprout Lands** assets included in `assets/` remain subject to Cup Nooble's original license:
- Permitted for **non-commercial projects only** (for commercial use, purchase the Premium version or contact Cup Nooble directly).
- Assets may be modified for use inside this project, but **may not be redistributed or resold as a standalone asset pack**, even if modified.
- **Not permitted** for use in NFTs or AI training.
- Credit is required: **Cup Nooble**.
