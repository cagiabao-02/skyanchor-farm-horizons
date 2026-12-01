# Kiểm Kê Tài Nguyên & Bản Quyền (Assets & License Inventory)

Tài liệu này phân loại **toàn bộ tài nguyên** trong `res://assets/` theo mức độ sẵn sàng phát hành thương mại trên **Steam**, giúp bạn dễ dàng theo dõi giấy phép và lập kế hoạch thay thế (Reskin) từng phần mà không ảnh hưởng đến mã nguồn.

---

## Tóm tắt Nhanh

| Trạng thái | Nhóm tài nguyên | Hành động cần làm trước khi bán trên Steam |
| :---: | :--- | :--- |
| 🟢 **An toàn 100%** | Toàn bộ mã nguồn (`src/`, `scenes/`, `data/`, `tests/`), 20 file SFX/Ambience tự tổng hợp, ~25 sprite/icon tự vẽ gốc, Font nguồn mở (`vt323.ttf`, `monogram.ttf`) | **Giữ nguyên** — thuộc sở hữu 100% của dự án / giấy phép mở thương mại. |
| 🟡 **Cần rà soát / dọn** | Nhạc nền `bgm_main_theme.ogg`, 21 file SFX thừa không dùng, `sprout_lands_pixel.ttf` | Kiểm tra nguồn nhạc nền (hoặc thay nhạc CC0/đặt làm); **xóa 21 file SFX thừa** không dùng. |
| 🔴 **Cần thay bằng Art gốc** | Bộ Tileset địa hình, Cây/Mỏ/Rương, Nông sản & Vật phẩm từ pack, Nhà & Trạm, Nhân vật (nếu dựa trên base pack), Bộ khung UI gỗ | Thay dần theo 5 gói Reskin bên dưới (kiến trúc `TILE_SIZE = 16` tách biệt giúp thay ảnh không phải sửa code). |

---

## 1. 🟢 Nhóm An Toàn Thương Mại 100% (Giữ nguyên)

### 1.1 Engine, Mã nguồn & Dữ liệu
- **Engine:** Godot 4.7 (MIT License — 0% phí bản quyền thương mại).
- **Code & Data:** Toàn bộ `src/`, `scenes/`, `data/`, `tests/`, `scripts/` — 100% tự viết.

### 1.2 Âm thanh SFX & Ambience tự tổng hợp (20 file)
Toàn bộ các file dưới đây được tổng hợp bằng script DSP nội bộ trong dự án:
- `assets/audio/sfx/amb_rain.wav`, `amb_wind.wav`
- `assets/audio/sfx/sfx_anchor_chime.wav`
- `assets/audio/sfx/sfx_chop_wood_1.wav`, `sfx_chop_wood_2.wav`
- `assets/audio/sfx/sfx_coin_chime.wav`
- `assets/audio/sfx/sfx_cook_sizzle.wav`
- `assets/audio/sfx/sfx_craft_wood.wav`
- `assets/audio/sfx/sfx_eat_crunch.wav`
- `assets/audio/sfx/sfx_mine_stone_1.wav`, `sfx_mine_stone_2.wav`
- `assets/audio/sfx/sfx_pickup_pop.wav`
- `assets/audio/sfx/sfx_plant_seed.wav`
- `assets/audio/sfx/sfx_smelt_furnace.wav`
- `assets/audio/sfx/sfx_swing.wav`
- `assets/audio/sfx/sfx_till_soil_1.wav`, `sfx_till_soil_2.wav`
- `assets/audio/sfx/sfx_ui_click.wav`, `sfx_ui_error.wav`
- `assets/audio/sfx/sfx_upgrade_anvil.wav`
- `assets/audio/sfx/sfx_water_splash_1.wav`, `sfx_water_splash_2.wav`

### 1.3 Font chữ nguồn mở
- `assets/fonts/vt323.ttf` — SIL Open Font License (OFL 1.1), được dùng thương mại miễn phí.
- `assets/fonts/monogram.ttf` — CC0 (Public Domain), được dùng thương mại miễn phí.

### 1.4 Sprite & Icon tự vẽ gốc cho dự án
- **Logo & Khinh khí cầu:** `assets/sprites/balloon/hot_air_balloon.png`, `assets/ui/app_icon.png`, `assets/ui/app_icon.ico`, `assets/ui/icons/icon_balloon.png`
- **Cơ chế Neo Trời & Tinh thể:** `assets/sprites/buildings/sky_anchor_pedestal.png`, `assets/sprites/items/sky_anchor.png`, `assets/sprites/items/crystal_amethyst.png`, `assets/sprites/resources/nodes/node_crystal_amethyst.png`, `assets/sprites/resources/nodes/large_crystal_amethyst.png`
- **Món ăn & Trang trí tự vẽ:** `assets/sprites/items/food_pumpkin_soup.png`, `food_roasted_mushroom.png`, `food_veggie_skewer.png`, `decor_lantern.png`, `decor_bench.png`, `decor_flower_pot.png`
- **Thương nhân, Câu cá mây & Chăn nuôi (P8 tự vẽ gốc):** `assets/sprites/npc/sky_merchant.png`, `assets/sprites/items/tool_fishing_rod.png`, `fish_cloud_minnow.png`, `fish_breeze_carp.png`, `fish_sun_koi.png`, `fish_mist_eel.png`, `fish_star_whale.png`, `assets/sprites/animals/animal_chicken.png`, `animal_cow.png`, `animal_pig.png`, `assets/sprites/items/animal_egg.png`, `animal_milk.png`, `animal_truffle.png`
- **Icon UI tự vẽ:** `assets/ui/icons/icon_coin.png`, `icon_pencil.png`, `icon_tab_bag.png`, `icon_tab_map.png`, `icon_tab_collection.png`, `icon_tab_save.png`, `icon_tab_audio.png`, `icon_menu_load.png`, `icon_menu_restart.png`, `icon_menu_letter.png`, `icon_weather_sunny.png`, `icon_weather_rain.png`, `icon_weather_windy.png`, `icon_weather_snow.png`, `assets/ui/panels/hotbar_selector.png`

---

## 2. 🟡 Nhóm Cần Xác Minh Giấy Phép

- **`assets/audio/bgm/bgm_main_theme.ogg`:**
  - *Cần làm:* Ghi lại chính xác nguồn gốc & giấy phép thương mại (CC0 / Royalty-Free / giấy phép đã mua), hoặc thay bằng 2–3 track nhạc cozy độc quyền (Ngày / Đêm / Đảo bay) trước khi lên Steam.
- *(Đã dọn sạch 22 file SFX thừa, `sprout_lands_pixel.ttf` và 23 file UI pack không tham chiếu trong dự án!)*

---

## 3. 🔴 Nhóm Cần Thay Thế (Reskin Checklist cho Steam)

Chia thành **5 gói gọn gàng** (có thể thuê artist hoặc tự vẽ theo đúng thứ tự ưu tiên từ cao xuống thấp):

### Gói 1 — Tileset Địa Hình & Đảo Bay (`assets/tilesets/` — 18 file)
- `grass.png`, `grass_tile_layers.png`, `grass_tile_layers_blue.png`, `hills.png`, `water.png`
- `ground_dirt_orange.png`, `ground_dirt_orange_dark.png`, `paths.png`
- `tilled_dirt.png`, `tilled_dirt_v2.png`, `tilled_dirt_wide.png`, `tilled_dirt_wide_v2.png`
- `wood_bridge.png`, `fences.png`, `doors.png`, `wooden_house.png`, `wooden_house_roof.png`, `wooden_house_walls.png`

### Gói 2 — Nhân Vật Chính (`assets/sprites/player/` — 4 file)
- `player_walk_48x48.png`, `player_actions_48x48.png`, `player_eat_48x48.png`, `player_tools_overlay.png`
- *Lưu ý:* Tạo thiết kế nhân vật riêng mang bản sắc Skyanchor (giữ nguyên layout frame `48×48` để thay thẳng không sửa animation code).

### Gói 3 — Cây Cối, Mỏ Quặng, Rương & Công Trình (`assets/sprites/resources/` & `assets/sprites/buildings/`)
- **Cây & Biome props:** `trees/*` (Oak, Birch, Pine, Cherry), `grass_biome_props.png`, `birch_biome_props.png`, `pine_biome_props.png`, `cherry_biome_props.png`, `wood_and_mushrooms.png`
- **Mỏ đá & Quặng:** `rocks_and_ores_sheet.png`, `nodes/rock_*.png`, `nodes/ore_node_*.png`, `nodes/large_ore_*.png`, `nodes/large_rock_stone.png`
- **Rương:** `chests/chest_basic.png`, `chest_oak.png`, `chest_silver.png`, `chest_golden.png`
- **Nhà & Trạm:** `small_house*.png`, `small_huts.png`, `grey_brick_houses.png`, `basic_furniture.png`, `wooden_furniture*.png`, `wooden_door_sheet.png`, `wooden_sign.png`, `campfire.png`, `fire_animation.png`, `station_workbench.png`, `station_furnace.png`, `station_upgrade_bench.png`

### Gói 4 — Nông Sản, Hạt Giống, Công Cụ & Vật Phẩm (`assets/sprites/crops/` & `assets/sprites/items/`)
- **Spritesheet cây trồng:** `basic_plants.png`, `farming_plants_v2.png`, `farming_plants_v2_watered.png`
- **Icon 16×16 từ pack:** `crop_*.png` (9 loại), `seed_*.png` (9 loại), `tool_*.png` (4 công cụ), `material_*.png`, `ore_*.png`, `bar_*.png`, `gem_*.png`, `forage_mushroom.png`, `placeable_chest.png`, `decor_campfire.png`, `decor_fence.png`, `decor_flower_bed.png`, `decor_path.png`

### Gói 5 — Giao Diện UI Gỗ (`assets/ui/`)
- **Đang dùng chính:** `panels/panel_wood_main.png`, `panel_wood_dark.png`, `slot_wood_normal.png`, `slot_wood_active.png`, `button_wood_light.png`, `button_wood_med.png`, `icons/icon_gear.tres`, `icon_close_x.tres`, `icon_back_arrow.tres`
- **File dư thừa từ UI pack (có thể rà soát & xóa nếu không tham chiếu trong scene nào):** `buttons/*`, `dialogue/*`, `mouse/*`, `weather/*`, `inventory_blocks.png`, `inventory_spritesheet.png`, `setting_menu.png`, `sprout_lands_palette.png`, `ui_basic_sheet.png`, `icons/all_icons.png`, `icons/special_icons.png`, `icons/white_icons.png`

---

## Checklist Chuẩn Bị Bản Quyền Trước Ngày Đăng Steam
- [x] Xóa 22 file SFX thừa không sử dụng trong `assets/audio/sfx/`.
- [x] Kiểm tra & dọn 23 file UI pack thừa và `sprout_lands_pixel.ttf` không còn tham chiếu trong `scenes/` và `src/`.
- [ ] Xác nhận giấy phép thương mại (hoặc thay mới) cho `bgm_main_theme.ogg`.
- [ ] Hoàn thành Reskin 5 gói art 🔴 (tự vẽ / thuê họa sĩ / hợp tác Co-founder Artist) theo đúng kích thước chuẩn `TILE_SIZE = 16`.
- [ ] Ghi đầy đủ mục Credits & License trong màn hình Credits của game.
