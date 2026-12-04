# Skyanchor Farm: Horizons!

> **A cozy sky-island farming & exploration game** — 2D top-down pixel art built with **Godot 4.7.2** (`GL Compatibility`, GDScript) for **Windows, Linux, Web (PWA), Android & iOS**.

## Overview

In **Skyanchor Farm: Horizons!**, you live on a floating home island above the clouds. Each day, the sky brings one new drifting island within reach. Tend your farm across four seasons, raise livestock, craft artisan goods, fish off sky ledges, and board your automated hot-air balloon to explore frontier islands—then permanently anchor rare special islands with a **Sky Anchor** to expand your own sky archipelago.

### Key Features
- **Cozy Home Farm & Four Seasons:** Till, plant, water, and harvest seasonal crops across Spring, Summer, Autumn, and Winter, assisted by your Watering Helper (**Tí Mây**), livestock (**Chickens & Cows** with petting, renaming, and Coop Expansion up to 10 animals), and artisan machines (**Cheese Press & Mayo Machine**).
- **One New Drifting Island Every Day:** Weighted daily island encounters across Balloon Tiers 1–3 (including Tier-3 **Ancient Ruins**, **Frost Spire**, and **Sakura Sanctuary**), with clear previews, departure warnings, and guaranteed safe return.
- **Automated Balloon Travel & Sky Anchoring:** Pick your destination on the sky map, explore on foot, and craft **Sky Anchors** to permanently keep eligible special islands in your persistent archipelago.
- **Sky Fishing, Quests, Festivals & Collection:** Cast-and-wait directional fishing off island ledges, a 3-tier Quest Board with HUD pin tracking, **Day 7 Cloud Market Festival** (`2x` orders), **19:00 Meteor Showers** (`Rare Stardust`), and a 5-tab Collection Journal.
- **Optional Cozy Combat:** Wield Wood, Iron, or Crystal Swords against seeded **Sky Monsters** on frontier islands, with generous i-frames and a safe coin-only rescue (zero item loss).
- **Multi-Platform Controls:** Stardew-style Keyboard + Mouse, full Gamepad support, and Mobile Touch Controls (virtual joystick + action buttons, `Auto / Always On / Off` in Settings) with Safe Area layout and background auto-save.

---

## Download & Play

Pre-built binaries for all 5 platforms are published on **[GitHub Releases](https://github.com/cagiabao-02/skyanchor-farm-horizons/releases)**:

| Platform | Release File | How to Run / Install |
| --- | --- | --- |
| **Windows (x86_64)** | `SkyanchorFarmHorizons-windows.zip` | Unzip and launch `SkyanchorFarmHorizons.exe`. |
| **Linux (x86_64)** | `SkyanchorFarmHorizons-linux.tar.gz` | Extract and run `./SkyanchorFarmHorizons.x86_64`. |
| **Web / PWA** | `SkyanchorFarmHorizons-web.zip` | Host on any static server (or GitHub Pages / itch.io) with COOP/COEP headers; installable via Safari/Chrome **Add to Home Screen**. |
| **Android (ARM64 / ARMv7)** | `SkyanchorFarmHorizons-android.apk` | Download `.apk` onto your Android device, allow **Install unknown apps**, and install directly. |
| **iOS (Unsigned IPA)** | `SkyanchorFarmHorizons-ios-unsigned.ipa` | Sideload onto iPhone/iPad using **Sideloadly** or **AltStore** with a free Apple ID (enable *Developer Mode* in iOS Settings and trust your developer profile; refresh every 7 days for free Apple IDs). |

---

## Controls

| Action | Keyboard + Mouse | Gamepad | Mobile Touch |
| --- | --- | --- | --- |
| Move (8-directional) | `WASD` | Left Stick / D-Pad | Virtual Joystick (left) |
| Use Tool / Plant / Swing | Left Click / `Space` | `A` / Cross | **Use** button (right) |
| Interact / Talk / Harvest | Right Click / `E` | `X` / Square | **Act** button (right) |
| Hotbar Slot | `1–9` / Scroll Wheel | `LB` / `RB` | Tap hotbar / Quick buttons |
| Inventory & Menu | `Tab` | `Y` / Triangle | **Bag** button |
| World Map | `M` | `Select` / Back | **Map** button |
| Pause / Settings | `Esc` | `Start` | **Menu** / Android Back |

---

## Project Documentation

*(Internal design and planning docs are maintained in Vietnamese.)*
- [Game Design Document (`docs/GDD.md`)](docs/GDD.md)
- [Technical Architecture (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Development Plan `Pre-P0 → P13` (`docs/PLAN.md`)](docs/PLAN.md)
- [Progress Tracker (`docs/PROGRESS.md`)](docs/PROGRESS.md)
- [Git & PR Workflow (`docs/GIT_WORKFLOW.md`)](docs/GIT_WORKFLOW.md)

## Getting Started & Testing

- **Engine:** Godot **4.7.2** (`GL Compatibility`)
- Open `project.godot` in the Godot Editor to run or edit the project.
- Run the full headless unit test suite (`30/30` suites, `737` assertions with Autoloads):
  ```powershell
  godot --headless --path . res://tests/test_runner.tscn
  ```
- Verify clean main scene boot:
  ```powershell
  godot --headless --path . --quit-after 3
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
