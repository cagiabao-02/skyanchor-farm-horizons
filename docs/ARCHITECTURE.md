# Kiến Trúc Kỹ Thuật — Skyanchor Farm: Horizons! (Godot 4.7)

Tài liệu này định nghĩa cấu trúc thư mục, kiến trúc scene/script, hợp đồng signal, lược đồ dữ liệu (`Resource` & `IslandInstance`), cơ chế điều khiển, lưu/tải và hướng dẫn nạp asset pack cho **Skyanchor Farm: Horizons!** trên **Godot 4.7** (`GL Compatibility`, GDScript).

---

## 1. Cấu trúc thư mục dự án (`res://`)

```text
tiny-island-farm/
├── project.godot
├── AGENTS.md                       # Quy chuẩn chính cho AI coding agents
├── CLAUDE.md                       # Entry point gọn nhẹ cho Claude Code
├── .github/
│   └── pull_request_template.md
├── docs/
│   ├── GDD.md                      # Nguồn sự thật thiết kế (Markdown)
│   ├── Tiny_Island_Farm_GDD_VI.docx
│   ├── ARCHITECTURE.md             # File này
│   ├── PLAN.md                     # Kế hoạch P0 -> P5
│   ├── PROGRESS.md                 # Theo dõi tiến độ thực tế
│   └── GIT_WORKFLOW.md             # Quy ước nhánh, commit, PR
├── assets/                         # <-- NƠI BỎ ASSET PACK CỦA BẠN
│   ├── sprites/
│   │   ├── player/                 # Nhân vật (idle, walk, tool swings)
│   │   ├── crops/                  # Các giai đoạn cây trồng
│   │   ├── resources/              # Cây, đá, quặng sắt/vàng/tinh thể, rương
│   │   ├── buildings/              # Nhà, bàn chế tạo, lò nung, bến khí cầu, Neo trời
│   │   ├── balloon/                # Khinh khí cầu & hiệu ứng bay
│   │   └── items/                  # Icon vật phẩm 16x16 / 32x32 cho túi đồ
│   ├── tilesets/                   # TileSet đất, cỏ, nước/mây, bờ đảo, ruộng
│   ├── ui/                         # Khung UI, icon bản đồ, nút, tile cursor
│   ├── fonts/                      # Pixel font hỗ trợ tiếng Việt
│   └── audio/
│       ├── music/                  # Nhạc nền ngày/đêm, đảo chính/đảo phụ
│       ├── ambience/               # Gió, chim, đầu đốt khí cầu
│       └── sfx/                    # Cuốc, tưới, chặt, đào, nhặt, cảnh báo
├── data/                           # File dữ liệu dạng Resource (.tres) — KHÔNG rải số trong code
│   ├── islands/                    # IslandData (.tres): home, forest, stone_iron, wild, anchorable
│   ├── items/                      # ItemData (.tres): tools, seeds, crops, ores, bars, sky_anchor
│   ├── crops/                      # CropData (.tres): turnip, carrot, potato, long_crop
│   └── recipes/                    # RecipeData (.tres): crafting, smelting, upgrades
├── scenes/                         # Toàn bộ scene (.tscn)
│   ├── main/                       # main.tscn (root), title_screen.tscn
│   ├── islands/                    # home_island.tscn, forest_01.tscn, stone_iron_01.tscn...
│   ├── entities/                   # player.tscn, resource_node.tscn, farm_plot.tscn, balloon_dock.tscn
│   └── ui/                         # hud.tscn, world_map.tscn, inventory_ui.tscn, crafting_ui.tscn
├── src/                            # Toàn bộ mã nguồn GDScript (.gd)
│   ├── autoload/                   # GameManager, TimeManager, IslandManager, InventoryManager, SaveManager, AudioManager
│   ├── core/                       # Data classes (IslandInstance, enums, constants, RNG helpers)
│   ├── resources/                  # Định nghĩa class_name cho IslandData, ItemData, CropData, RecipeData
│   ├── player/                     # PlayerController, TileTargeter, ToolActionHandler
│   ├── farming/                    # FarmManager / FarmPlot, CropLogic
│   ├── islands/                    # IslandScene, ResourceNode, SpawnMarker, BalloonDock
│   ├── crafting/                   # CraftingStation, Smelter, UpgradeBench, SkyAnchorStation
│   └── ui/                         # Script điều khiển HUD, WorldMap, InventoryUI, NotificationLog
└── tests/                          # Unit tests chạy headless bằng Godot CLI
    ├── run_tests.gd                # Entry point chạy toàn bộ test suite
    ├── test_time_manager.gd
    ├── test_island_manager.gd
    ├── test_inventory_manager.gd
    └── test_save_manager.gd
```

---

## 2. Hướng dẫn nạp Asset Pack & Cấu hình Pixel Art

Bạn có sẵn asset pack để nạp vào sau. Khi bạn sẵn sàng thêm asset:

1. **Đặt file vào đúng thư mục con trong `res://assets/`** theo cây thư mục ở Mục 1 (ví dụ: tileset vào `res://assets/tilesets/`, nhân vật vào `res://assets/sprites/player/`, UI vào `res://assets/ui/`).
2. **Thông báo để đo kích thước thực tế và tinh chỉnh `project.godot`:**
   - **Kích thước ô (Tile size):** Kiểm tra kích thước tile gốc của pack (`16×16` hay `32×32`) để cấu hình đồng bộ cho `TileSet`, `TileMapLayer`, `TileTargeter` và tầm với của nhân vật.
   - **Độ phân giải gốc (Base Viewport):**
     - Nếu tile `16×16`: khuyến nghị `480×270` (zoom 4x sắc nét trên 1080p) hoặc `640×360` (zoom 3x, góc nhìn rộng hơn).
     - Nếu tile `32×32`: khuyến nghị `640×360` hoặc `960×540`.
   - **Cấu hình render Pixel Art trong `project.godot`:**
     - `rendering/textures/canvas_textures/default_texture_filter = 0` (**Nearest** — không bị mờ pixel).
     - `display/window/stretch/mode = "viewport"` (hoặc `"canvas_items"` nếu muốn UI độ phân giải cao riêng).
     - `display/window/stretch/scale_mode = "integer"` (tùy chọn khi chốt màn hình để tránh méo pixel).
   - **Quy tắc khung lưới:** Dùng `GridConstants.TILE_SIZE` (một hằng số tập trung trong `src/core/grid_constants.gd`) thay vì hardcode số `16` hay `32` rải rác trong code, giúp chuyển đổi kích thước tile dễ dàng nếu cần.

### 2.1. Quy chuẩn vẽ Pixel Art đồng bộ Sprout Lands (Bắt buộc cho mọi sprite vẽ thêm)
Mọi sprite vẽ mới (nhân vật, khinh khí cầu, đá/quặng, cây, Neo trời, lò nung, công trình, prop...) **tuyệt đối không dùng viền đen thuần `#000000` và không dùng cứng một màu viền nâu cho mọi chất liệu**. Bắt buộc dùng **Colored Soft-Outline** (viền cùng tông màu với chất liệu nhưng dịu/nhạt vừa phải, hòa với bảng màu Sprout Lands):
- **Đồ gỗ / rương / nhà / biển báo:** Viền nâu ấm dịu **`#90625d`** `(144, 98, 93)` (gỗ sáng `#e0b780`, trung `#bf8b58` / `#aa7959`, đậm `#a06d4c`).
- **Đá / quặng / vách đá:** Viền xám-xanh dịu **`#6b7470`** `(107, 116, 112)` (lấy mẫu từ `rock_stone_1.png`; thân đá `#c1c8b9`, `#9da89a`, `#818b83`).
- **Cây cối / tán lá xanh:** Viền xanh rêu dịu **`#5b7a62`** (cùng tông xanh lá nhưng trầm nhẹ).
- **Tinh thể / vật phẩm phép thuật:** Viền cùng tông màu chính dịu hơn (ví dụ tinh thể tím dùng viền tím dịu **`#685d9e`**).
- **Nhân vật / vật thể chính (cần nổi nhẹ 1 bậc):** Viền nâu ấm **`#865856`** `(134, 88, 86)`, mắt/điểm nhấn tối dịu **`#6a4452`**.
- **Bóng đổ & Hướng sáng:** Bóng đổ dưới chân dùng chính màu viền của vật thể với alpha `~55–64` (không vẽ bóng dính lên vật thể bay lơ lửng); ánh sáng chiếu từ **trên-trái** xuống dưới-phải; viền 1px liên tục, không anti-aliasing.

---

## 3. Kiến trúc Scene Tree & Autoload Managers

### Scene Tree tổng thể
```text
Main (Node)
├── WorldRoot (Node2D)
│   ├── IslandContainer (Node2D)
│   │   └── CurrentIsland (IslandScene / Node2D)
│   │       ├── GroundLayer (TileMapLayer)
│   │       ├── FarmSoilLayer (TileMapLayer)
│   │       ├── YSortEntities (Node2D, y_sort_enabled = true)
│   │       │   ├── Props / Buildings / Interactables
│   │       │   ├── ResourceNodes
│   │       │   ├── Crops
│   │       │   └── Player (CharacterBody2D)
│   │       ├── SpawnMarkers (Node2D)        # Marker2D cho Hybrid spawn
│   │       ├── ArrivalPoint (Marker2D)      # Điểm đáp khinh khí cầu
│   │       ├── TileCursor (Node2D)          # Khung highlight ô theo chuột
│   │       └── Camera2D
│   └── BalloonContainer (Node2D)            # Hoạt ảnh cất/hạ cánh
└── UI (CanvasLayer)
    ├── HUD
    ├── WorldMapUI
    ├── InventoryUI
    ├── CraftingUI
    ├── NotificationToast & Log
    └── PauseMenu
```

> **Quy tắc Godot 4.7:** Luôn dùng **`TileMapLayer`** (không dùng `TileMap` đã deprecated). Bật `y_sort_enabled = true` trên node chứa nhân vật, cây cối và công trình để nhân vật có thể đi ra sau/trước vật thể tự nhiên.

### Luồng phụ thuộc & Signal giữa các Autoload

```mermaid
flowchart LR
    TM[TimeManager] -- "day_started / hour_changed / day_limit_reached" --> IM[IslandManager]
    TM -- "day_started" --> FM[Farm / IslandScene]
    TM -- "time_changed" --> UI[HUD / WorldMap]
    IM -- "island_spawned / island_state_changed / island_anchored" --> UI
    IM -- "island_spawned / island_anchored" --> SM[SaveManager]
    GM[GameManager] -- "travel_started / travel_completed" --> UI
    GM -- "island_loaded" --> SM
    INV[InventoryManager] -- "inventory_changed / coins_changed" --> UI
```

### Hợp đồng Autoload & Signal

| Autoload | Trách nhiệm chính | Signals phát ra |
| :--- | :--- | :--- |
| **`GameManager`** | Quản lý trạng thái phiên chơi (`PLAYING`, `TRAVELING`, `UI_OPEN`, `PAUSED`), chuyển đảo, khóa/mở điều khiển nhân vật, giữ tham chiếu `current_island_id`. | `travel_started(from_id, to_id)`, `travel_completed(island_id)`, `control_lock_changed(locked: bool)` |
| **`TimeManager`** | Nguồn thời gian duy nhất (`day: int`, `minutes_in_day: int`, tốc độ thời gian, pause). Xử lý ngủ sang ngày mới và giới hạn cuối ngày (22:00). | `time_changed(day, hour, minute)`, `hour_changed(day, hour)`, `day_started(day)`, `day_limit_reached(day)` |
| **`IslandManager`** | Đăng ký `IslandData`, sinh đúng 1 đảo phụ/ngày (weighted random, chống lặp, lọc điều kiện, **không reroll khi load**), cập nhật lifecycle (`APPROACHING → ACCESSIBLE → DEPARTING → DEPARTED / ANCHORED`), kiểm tra hợp lệ điểm đến + trả về lý do từ chối, luật bảo vệ không gỡ đảo khi người chơi đang ở trên đảo. | `island_spawned(instance)`, `island_state_changed(instance_id, old_state, new_state)`, `island_warning(instance_id, reason)`, `island_anchored(instance_id)` |
| **`InventoryManager`** | Quản lý túi đồ (20 ô, stack 99), kho đảo chính, tiền (`coins`), hotbar slot đang chọn, thêm/trừ/kiểm tra đủ nguyên liệu, bảo vệ vật phẩm neo/nhiệm vụ khỏi bán nhầm. | `inventory_changed()`, `storage_changed()`, `hotbar_slot_changed(index)`, `coins_changed(amount)`, `inventory_full(item_id)` |
| **`SaveManager`** | Thu thập snapshot từ các manager, serialize JSON v1 ra `user://saves/`, ghi atomic (`.tmp` → `.bak` → `.json`), kiểm tra schema & khôi phục backup khi lỗi. | `save_completed(slot)`, `save_failed(slot, error_msg)`, `load_completed(slot)`, `load_failed(slot, error_msg)` |
| **`AudioManager`** | Phát nhạc nền theo khu vực & ngày/đêm, ambience và SFX với các AudioBus tách biệt (`Master`, `Music`, `Ambience`, `SFX`). | `music_changed(track_id)` |

---

## 4. Cơ chế Điều khiển kiểu Stardew Valley

### InputMap chuẩn (`project.godot`)
| Action | Phím mặc định | Mục đích |
| :--- | :--- | :--- |
| `move_up` / `move_down` / `move_left` / `move_right` | `W/S/A/D` & Phím mũi tên | Di chuyển nhân vật 8 hướng |
| `use_tool` | **Click chuột trái** | Dùng công cụ đang cầm (cuốc đất, tưới, chặt, đào) hoặc gieo hạt lên ô mục tiêu |
| `interact` | **Click chuột phải** (và phím `E` dự phòng) | Tương tác ngữ cảnh: thu hoạch, mở bến khí cầu, mở rương, bàn chế tạo, giường ngủ |
| `hotbar_1` .. `hotbar_9` | Phím `1`..`9` | Chọn nhanh ô hotbar |
| `hotbar_next` / `hotbar_prev` | Cuộn chuột lên/xuống | Chuyển nhanh ô hotbar |
| `toggle_inventory` | `Tab` / `I` | Mở/đóng túi đồ |
| `toggle_map` | `M` | Xem nhanh bản đồ (chỉ cho phép khởi hành khi đang ở bến khí cầu) |
| `pause` | `Escape` | Đóng UI đang mở hoặc mở Pause Menu |

### Cách hoạt động của `TileTargeter`
1. Lấy tọa độ thế giới của con trỏ chuột (`get_global_mouse_position()`), quy đổi sang tọa độ ô lưới `Vector2i`.
2. Tính khoảng cách từ ô nhân vật đang đứng tới ô con trỏ:
   - Nếu nằm trong bán kính tương tác (mặc định **1 ô xung quanh 8 hướng**, tức Chebyshev distance `<= 1` — có thể cấu hình): `TileCursor` bám chính xác vào ô chuột đang chỉ.
   - Nếu chuột ở xa hơn bán kính tương tác: kẹp (clamp) ô mục tiêu về ô gần nhất theo hướng từ nhân vật tới chuột (hoặc ẩn/đổi màu cursor sang trạng thái "ngoài tầm" tùy đối tượng).
3. **Phản hồi trực quan:**
   - Ô hợp lệ cho công cụ/tương tác: viền sáng rõ + hiển thị gợi ý nhỏ (ví dụ biểu tượng thu hoạch / mở bến).
   - Khi đang mở UI (`GameManager.is_control_locked()`), vô hiệu hóa `TileTargeter`, `use_tool`, và `interact`.

---

## 5. Mô hình Dữ liệu & Sinh Đảo Hybrid

### 5.1. Dữ liệu tĩnh (`Resource` trong `res://data/`)

- **`IslandData` (`src/resources/island_data.gd`)**
  - `island_id: StringName` (ID ổn định, dùng trong Save — không dùng đường dẫn file)
  - `display_name: String`
  - `archetype: IslandArchetype` (`HOME`, `FOREST`, `STONE_IRON`, `FERTILE`, `WILD`, `GOLD`, `CRYSTAL`, `SPECIAL_ANCHORABLE`)
  - `scene_variants: Array[PackedScene]` (1–2 scene dựng tay để chọn theo `seed`)
  - `spawn_weight: int`
  - `required_balloon_tier: int`
  - `unlock_flag: StringName` (rỗng nếu mở sẵn)
  - `can_anchor: bool`
  - `accessible_duration_days: int` (mặc định `2`)
  - `preview_resources: Array[StringName]` (danh sách `item_id` hiển thị trên thẻ bản đồ)
  - `spawn_table: Array[ResourceSpawnEntry]` (loại mỏ/cây/rương + trọng số sinh trên marker)

- **`ItemData` (`src/resources/item_data.gd`)**
  - `item_id: StringName`, `display_name: String`, `category: ItemCategory` (`TOOL`, `SEED`, `CROP`, `MATERIAL`, `ORE`, `BAR`, `RARE`, `ANCHOR`), `icon: Texture2D`, `max_stack: int` (1 cho tool, 99 cho vật phẩm), `sell_price: int`, `is_protected_from_sell: bool`, `tool_type: ToolType`, `tool_tier: int`.

- **`CropData` (`src/resources/crop_data.gd`)**
  - `crop_id: StringName`, `seed_item_id: StringName`, `harvest_item_id: StringName`, `harvest_min: int`, `harvest_max: int`, `days_per_stage: Array[int]`, `stage_textures: Array[Texture2D]`.

- **`RecipeData` (`src/resources/recipe_data.gd`)**
  - `recipe_id: StringName`, `station_type: StationType` (`WORKBENCH`, `SMELTER`, `UPGRADE_BENCH`), `ingredients: Dictionary` (`{item_id: count}`), `output_item_id: StringName`, `output_count: int`, `unlock_flag: StringName`.

### 5.2. Trạng thái động (`IslandInstance` — `src/core/island_instance.gd`)
Mỗi lần một đảo xuất hiện sẽ tạo ra đúng một `IslandInstance` (kể cả đảo chính có `instance_id = "home"`):
- `instance_id: String` (ví dụ `"day_003_forest_a1b2"`, hoặc `"home"`)
- `data_id: StringName` (trỏ tới `IslandData.island_id`)
- `seed: int` (khởi tạo 1 lần duy nhất khi spawn, lưu vào Save)
- `scene_variant_index: int`
- `spawn_day: int`
- `accessible_day: int` / `depart_day: int` / `depart_hour: int`
- `state: IslandState` (`APPROACHING`, `ACCESSIBLE`, `DEPARTING`, `DEPARTED`, `ANCHORED`)
- `node_states: Dictionary` (`{ marker_id: { "hp": int, "depleted": bool } }`)
- `farm_plots: Dictionary` (`{ "x,y": { "tilled": bool, "watered": bool, "crop_id": String, "stage": int, "days_in_stage": int } }`)
- `buildings: Array[Dictionary]` (`[{ "building_id": String, "cell": [x, y], "data": Dictionary }]`)

### 5.3. Quy trình dựng Đảo Hybrid (`IslandScene.hydrate(data, instance)`)
1. Khởi tạo `var rng := RandomNumberGenerator.new(); rng.seed = instance.seed`.
2. Duyệt danh sách `SpawnMarker` (`Marker2D` có `marker_id` duy nhất và `allowed_tags`) theo thứ tự cố định (sort theo tên node).
3. Với mỗi marker:
   - Dùng `rng` quyết định có spawn tài nguyên không và chọn loại tài nguyên từ `IslandData.spawn_table`.
   - Kiểm tra `instance.node_states.get(marker_id)`:
     - Nếu `depleted == true`: **không spawn** (đã khai thác/nhặt trước đó).
     - Nếu có `hp` còn lại: spawn node và gán đúng `hp` đã lưu.
4. Dựng lại các ô ruộng (`farm_plots`) và công trình đã đặt (`buildings`) từ `instance`.
5. Khi người chơi đánh/chặt/nhặt một `ResourceNode`, node cập nhật ngay vào `instance.node_states[marker_id]`, đảm bảo rời đảo quay lại hoặc tải save luôn giữ nguyên hiện trạng.

---

## 6. Lược đồ Lưu & Tải (`SaveManager` — JSON v1)

- **Thư mục lưu:** `user://saves/`
- **Tên file:** `slot_1.json` (file chính), `slot_1.json.bak` (bản dự phòng gần nhất), `slot_1.json.tmp` (file ghi tạm).
- **Quy trình ghi an toàn (Atomic Write):**
  1. Serialize toàn bộ state sang JSON string và ghi vào `slot_1.json.tmp` + flush.
  2. Kiểm tra đọc lại JSON hợp lệ từ `.tmp`.
  3. Nếu `slot_1.json` tồn tại, copy/rename sang `slot_1.json.bak`.
  4. Rename `slot_1.json.tmp` thành `slot_1.json`.
- **Quy trình đọc an toàn:**
  1. Đọc `slot_1.json`, kiểm tra `schema_version` và các khóa bắt buộc.
  2. Nếu lỗi/hỏng file: tự động thử đọc `slot_1.json.bak` và phát signal `load_failed` / thông báo UI rõ ràng — **tuyệt đối không âm thầm ghi đè bằng game mới**.

### Ví dụ JSON Schema v1
```json
{
  "meta": {
    "schema_version": 1,
    "save_id": "slot_1",
    "game_version": "0.1.0",
    "saved_at_game_day": 4,
    "saved_at_game_minute": 480
  },
  "world": {
    "day": 4,
    "minutes_in_day": 480,
    "weather": "clear",
    "world_seed": 982341,
    "last_spawned_day": 4,
    "unlock_flags": ["workbench_built"]
  },
  "player": {
    "current_island_instance_id": "home",
    "safe_position": [128.0, 96.0],
    "selected_hotbar_index": 0
  },
  "inventory": {
    "coins": 120,
    "bag_slots": [
      { "item_id": "tool_hoe", "count": 1 },
      { "item_id": "seed_turnip", "count": 8 }
    ],
    "storage_slots": []
  },
  "islands": {
    "home": {
      "data_id": "home_island",
      "seed": 1,
      "scene_variant_index": 0,
      "spawn_day": 1,
      "state": "ANCHORED",
      "node_states": {},
      "farm_plots": {
        "4,5": { "tilled": true, "watered": true, "crop_id": "turnip", "stage": 1, "days_in_stage": 1 }
      },
      "buildings": []
    }
  },
  "progression": {
    "balloon_tier": 1,
    "unlocked_recipes": ["wood_chest", "smelter"],
    "anchored_island_ids": [],
    "story_notes_read": []
  }
}
```

> **Chống reroll khi tải lại cùng ngày:** `world.last_spawned_day` ghi nhận ngày gần nhất đã rút đảo. Khi `TimeManager` đạt 07:00 hoặc khi tải save, `IslandManager` chỉ rút đảo mới nếu `world.day > world.last_spawned_day`.

---

## 7. Chiến lược Kiểm thử Headless (`res://tests/`)

- Sử dụng script runner gọn nhẹ `res://tests/run_tests.gd` (kế thừa `SceneTree`) chạy bằng lệnh:
  ```powershell
  godot --headless --path . -s res://tests/run_tests.gd
  ```
- Mỗi file test (`test_time_manager.gd`, `test_island_manager.gd`, `test_inventory_manager.gd`, `test_save_manager.gd`) kiểm tra các bất biến cốt lõi không cần giao diện:
  - `TimeManager`: chuyển giờ, ngủ sang ngày mới, chạm giới hạn 22:00.
  - `IslandManager`: mỗi ngày sinh đúng 1 đảo, load cùng ngày không reroll, fallback khi tập ứng viên rỗng, không gỡ đảo khi người chơi đang ở trên đảo, không cho neo đảo có `can_anchor == false`.
  - `InventoryManager`: cộng/trừ stack 99, túi đầy không xóa vật phẩm, bảo vệ vật phẩm không cho bán nhầm.
  - `SaveManager`: round-trip JSON v1 giữ nguyên `farm_plots`, `node_states`, `ANCHORED` island; khôi phục `.bak` khi file chính bị hỏng.
