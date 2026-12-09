# Kế Hoạch Phát Triển (Development Plan) — Skyanchor Farm: Horizons!

Kế hoạch triển khai bám sát 6 mốc phát triển trong [`docs/GDD.md`](GDD.md) và kiến trúc tại [`docs/ARCHITECTURE.md`](ARCHITECTURE.md). Mỗi đầu việc được chia thành **lát cắt mỏng, kiểm thử độc lập và gọn trong 1 PR**.

> **Nguyên tắc thực thi:** Không mở rộng tính năng ngoài MVP trước khi hoàn thành vòng lặp cốt lõi ở `P4`. Mọi số liệu cân bằng phải nằm trong file `Resource` (`res://data/`), không hardcode trong script.

---

## Tổng quan Lộ trình

```mermaid
flowchart LR
    Pre["Pre-P0: Setup & Assets"] --> P0["P0: Di chuyển & Tương tác"]
    P0 --> P1["P1: Nông trại & Ngày đêm"]
    P1 --> P2["P2: Hệ thống Đảo & Bản đồ"]
    P2 --> P3["P3: Khinh khí cầu & Khai thác"]
    P3 --> P4["P4: Chế tạo, Neo đảo & Save"]
    P4 --> P5["P5: Alpha Polish & Cân bằng"]
```

---

## Pre-P0 — Khởi tạo Dự án, Git & Khung Kiến trúc

**Mục tiêu:** Sẵn sàng môi trường code sạch, cấu trúc thư mục chuẩn, cấu hình `project.godot` và khung chạy test headless.

- **Pre-0.1 — Khởi tạo Git & cấu trúc thư mục:**
  - Chạy `git init`, kết nối remote GitHub, commit bộ tài liệu nền tảng lên nhánh `main`.
  - Tạo đầy đủ thư mục `src/`, `scenes/`, `data/`, `assets/`, `tests/` theo `ARCHITECTURE.md`.
- **Pre-0.2 — Cấu hình `project.godot` & Asset Pack:**
  - Nạp asset pack vào `res://assets/` (nếu người dùng đã sẵn sàng) và đo kích thước tile/sprite để chốt `GridConstants.TILE_SIZE`, base viewport, stretch mode và `default_texture_filter = Nearest`.
  - Thiết lập `InputMap` chuẩn kiểu Stardew Valley (`move_*`, `use_tool`, `interact`, `hotbar_1..9`, `hotbar_next/prev`, `toggle_inventory`, `toggle_map`, `pause`).
- **Pre-0.3 — Khung Autoload & Headless Test Runner:**
  - Tạo khung rỗng các Autoload (`GameManager`, `TimeManager`, `IslandManager`, `InventoryManager`, `SaveManager`, `AudioManager`) và đăng ký trong `project.godot`.
  - Tạo `res://tests/run_tests.gd` xác nhận chạy được `godot --headless --path . -s res://tests/run_tests.gd`.

**Tiêu chí đạt Pre-P0:** Project mở sạch trên Godot 4.7 không cảnh báo lỗi; headless test runner trả exit code `0`.

---

## P0 — Di chuyển & Tương tác Lõi (Stardew-style)

**Mục tiêu:** Nhân vật di chuyển mượt trên đảo chính, trỏ chuột highlight ô lưới chính xác, dùng công cụ (Click trái) và tương tác ngữ cảnh (Click phải).

- **P0.1 — Scene Đảo chính cơ bản (`home_island.tscn` & `main.tscn`):**
  - Dựng `Main` (`WorldRoot` + `IslandContainer` + `UI` CanvasLayer).
  - Dựng đảo chính với `GroundLayer` (`TileMapLayer`), viền va chạm bờ đảo (không đi rơi khỏi đảo), điểm đáp khí cầu, khu ruộng và nhà.
- **P0.2 — `PlayerController` & `Camera2D`:**
  - Di chuyển 8 hướng bằng `WASD`/phím mũi tên, chuẩn hóa vector chéo, va chạm `CharacterBody2D` ổn định.
  - Bật `y_sort_enabled` để nhân vật đi trước/sau vật thể tự nhiên; `Camera2D` bám mượt trong giới hạn đảo.
- **P0.3 — `TileTargeter` & Tương tác Click trái/phải:**
  - Tính ô lưới theo con trỏ chuột trong tầm với quanh nhân vật; hiển thị `TileCursor` rõ ràng.
  - Chuẩn hóa interface/nhóm `Interactable` (Right-Click) và `ToolAction` (Left-Click) với phản hồi hình ảnh tạm (flash/particle/log) cho 4 công cụ MVP (`Hoe`, `WateringCan`, `Axe`, `Pickaxe`).
- **P0.4 — Hotbar sơ khai:**
  - Thanh hotbar chọn công cụ bằng phím `1–9` hoặc cuộn chuột, hiển thị công cụ đang cầm.

**Kiểm thử P0:**
- *Playtest:* Đi lại 8 hướng không kẹt góc, không đi xuyên bờ đảo; rê chuột quanh người thấy khung chọn ô; Click trái dùng đúng công cụ đang chọn; Click phải kích hoạt được đối tượng mẫu (ví dụ biển báo/giường).

---

## P1 — Nông trại, Vật phẩm & Nhịp Ngày Đêm

**Mục tiêu:** Hoàn chỉnh vòng lặp nông trại trên đảo chính: xới đất → gieo hạt → tưới → ngủ qua ngày → cây lớn → thu hoạch.

- **P1.1 — Hệ thống `TimeManager` & Nhịp ngày đêm:**
  - Đồng hồ ngày/giờ (`06:00 → 22:00`, tốc độ mặc định 15–20 phút thực/ngày, có hằng số chỉnh nhanh để debug).
  - Tương tác giường ngủ để kết thúc ngày sớm, phát `day_started(day)`; xử lý chạm mốc 22:00 an toàn (không phạt mất đồ).
  - Đổi ánh sáng/tint màn hình nhẹ theo buổi sáng/chiều/tối.
- **P1.2 — Resource `ItemData`, `CropData` & `InventoryManager` lõi:**
  - Tạo 4 công cụ MVP + 4 giống cây trồng MVP (Củ cải, Cà rốt, Khoai tây, Cây dài ngày) bằng file `.tres` trong `res://data/`.
  - `InventoryManager`: túi 20 ô, stack tối đa 99, hotbar đọc từ hàng đầu của túi, cảnh báo túi đầy không làm mất đồ.
- **P1.3 — Hệ thống Ruộng (`FarmPlot` & `Crop`):**
  - Click trái với Cuốc đất (`Hoe`) xới ô đất hợp lệ; với Hạt giống gieo lên ô đã xới; với Bình tưới (`WateringCan`) đánh dấu ô đã tưới (đổi visual đất ẩm).
  - Khi `day_started`: chỉ cây đã tưới mới tăng `days_in_stage` / chuyển giai đoạn; cây không tưới không chết, chỉ dừng lớn; reset cờ `watered = false`.
  - Click phải lên cây chín để thu hoạch vào túi.
- **P1.4 — HUD cơ bản & Unit Tests:**
  - HUD hiển thị Ngày, Giờ, Tiền, Hotbar, gợi ý tương tác.
  - Viết `tests/test_time_manager.gd` và `tests/test_inventory_manager.gd`.

**Kiểm thử P1:**
- *Headless Tests:* `TimeManager` tăng ngày đúng, không bỏ sót sự kiện giờ; `InventoryManager` stack/split/túi đầy đúng.
- *Playtest:* Xới đất → gieo củ cải → tưới → ngủ → hôm sau cây lớn lên đúng giai đoạn → thu hoạch ra nông sản trong túi. Bỏ tưới 1 ngày → cây không lớn nhưng không chết.

---

## P2 — Hệ thống Đảo & Bản đồ Thế giới

**Mục tiêu:** Mỗi ngày bầu trời sinh đúng 1 đảo phụ mới theo weighted random; Bản đồ hiển thị đầy đủ trạng thái, hạn và lý do khóa.

- **P2.1 — Resource `IslandData` & Lớp `IslandInstance`:**
  - Định nghĩa `IslandData` (`.tres`) cho đảo chính và 4 loại đảo phụ MVP: **Rừng**, **Đá & Sắt**, **Đảo hoang**, **Đảo đặc biệt neo được** (`can_anchor = true`).
  - Định nghĩa `IslandInstance` chứa toàn bộ trạng thái động (`instance_id`, `seed`, `state`, `spawn_day`, `depart_day`, `node_states`, `farm_plots`, `buildings`).
- **P2.2 — `IslandManager` (Weighted Random & Lifecycle):**
  - Rút đúng 1 đảo/ngày lúc `07:00` (`APPROACHING`), mở tiếp cận lúc `08:00` (`ACCESSIBLE`), cửa sổ mặc định 2 ngày.
  - Lọc theo điều kiện mở khóa + chống lặp + fallback loại hợp lệ nếu tập ứng viên rỗng.
  - Ghi nhận `last_spawned_day` để đảm bảo **tải lại cùng ngày không reroll**.
  - Cập nhật cảnh báo 1 ngày và 2 giờ trước khi rời (`island_warning`), chuyển `DEPARTING → DEPARTED` **nhưng giữ nguyên đảo nếu người chơi đang ở trên đó**.
  - Hàm `can_travel_to(instance_id)` trả về `{ allowed: bool, reason: String }`.
- **P2.3 — UI Bản đồ (`WorldMapUI`) & Thông báo:**
  - Hiển thị đảo chính, danh sách đảo tạm theo trạng thái (biểu tượng + nhãn chữ rõ, không chỉ dựa vào màu) và đảo đã neo.
  - Thẻ chi tiết đảo: tên, loại, tài nguyên dự kiến, khả năng neo, thời gian còn lại, nút "Khởi hành" hoặc lý do bị khóa.
  - Toast thông báo + nhật ký xem lại cho sự kiện đảo mới và cảnh báo rời đi.
- **P2.4 — Unit Tests `IslandManager`:**
  - Viết `tests/test_island_manager.gd`: test sinh đúng 1 đảo/ngày, không reroll, fallback, bảo vệ khi người chơi còn trên đảo, kiểm tra `can_anchor`.

**Kiểm thử P2:**
- *Headless Tests:* Toàn bộ rule của `IslandManager` pass 100%.
- *Playtest:* Ngủ qua 5 ngày liên tiếp → mỗi ngày bản đồ xuất hiện đúng 1 đảo mới; đảo quá hạn chuyển trạng thái rõ ràng; chọn đảo chưa sẵn sàng hoặc thiếu cấp khí cầu thấy lý do cụ thể.

---

## P3 — Khinh khí cầu, Đảo phụ Hybrid & Khai thác

**Mục tiêu:** Hoàn chỉnh chuyến đi từ bến khí cầu đến đảo phụ, khai thác tài nguyên lưu trạng thái vào `IslandInstance` và trở về an toàn.

- **P3.1 — `BalloonDock` & Luồng di chuyển tự động:**
  - Click phải vào bến khí cầu trên đảo chính để mở `WorldMapUI` ở chế độ chọn điểm đến.
  - Xác nhận khởi hành → `GameManager` khóa điều khiển → chạy hoạt ảnh cất cánh ngắn → load scene đảo đích + `hydrate(data, instance)` → đặt nhân vật ở `ArrivalPoint` → mở khóa điều khiển.
  - Bến khí cầu trên đảo phụ cho phép quay về đảo chính bất cứ lúc nào (miễn phí). Nếu chạm 22:00 trên đảo phụ, tự động đưa người chơi về bến chính an toàn không mất đồ.
- **P3.2 — Dựng 4 Scene Đảo phụ Hybrid:**
  - Tạo `.tscn` cho: `forest_01`, `stone_iron_01`, `wild_01`, `special_anchorable_01` với địa hình/silhouette đặc trưng và hệ thống `SpawnMarker` (`Marker2D`).
  - Triển khai `IslandScene.hydrate()` dùng `RNG(instance.seed)` sinh cây, đá, quặng sắt/vàng, rương nhỏ và áp dụng lại `instance.node_states`.
- **P3.3 — `ResourceNode` & Khai thác:**
  - Cây (chặt bằng Rìu), Đá/Quặng (đào bằng Cuốc), Rương/Vật nhặt (tương tác mở/nhặt).
  - Kiểm tra cấp công cụ (`tool_tier`), độ bền nút tài nguyên, hiệu ứng đánh/rơi vật phẩm và ghi ngay `hp`/`depleted` vào `IslandInstance.node_states`.
- **P3.4 — Kho Đảo chính (Storage Chest) & Bảo vệ túi đầy:**
  - Đặt rương kho trên đảo chính tách biệt với túi 20 ô; hỗ trợ chuyển đồ qua lại.
  - Khi túi đầy lúc khai thác/nhặt: vật phẩm rơi trên đất hoặc hiện cảnh báo rõ, không tự biến mất.

**Kiểm thử P3:**
- *Playtest:* Bay sang đảo Rừng → chặt nửa số cây → bay về đảo chính cất gỗ vào kho → bay quay lại đúng đảo Rừng đó → các cây đã chặt **vẫn biến mất**, cây chưa chặt vẫn còn nguyên. Ở lại đảo đến khi hết giờ → thấy cảnh báo `DEPARTING`, đảo không biến mất, vẫn về nhà an toàn không mất đồ.

---

## P4 — Chế tạo, Kinh tế, Mở rộng Đảo, Neo Đảo & Lưu/Tải

**Mục tiêu:** Khép kín toàn bộ vòng lặp MVP: bán nông sản → chế tạo/nung quặng → nâng cấp công cụ & khinh khí cầu → đặt/trang trí công trình & mở rộng đảo chính → chế tạo Neo trời → neo đảo vĩnh viễn → lưu/tải trọn vẹn.

- **P4.1 — Kinh tế đơn giản (Bán nông sản & Mua hạt giống):**
  - Thùng bán/cửa bán trên đảo chính để bán nông sản lấy Xu và mua hạt giống.
  - Bảo vệ vật phẩm hiếm/nhiệm vụ (`is_protected_from_sell = true`) khỏi bán nhầm.
- **P4.2 — Hệ thống Chế tạo (`RecipeData` & UI):**
  - Bàn chế tạo (công cụ, rương, vật liệu, đồ trang trí cơ bản: hàng rào, lối đi, lửa trại, và **Neo trời / Sky Anchor**).
  - Lò nung (quặng + gỗ/nhiên liệu → thỏi sắt/vàng).
  - Bàn nâng cấp (nâng cấp công cụ cấp 2, nâng cấp khinh khí cầu cấp 2 mở tuyến đảo hiếm/neo được).
  - UI hiển thị rõ nguyên liệu có/thiếu và nút xác nhận trước khi tiêu hao.
- **P4.3 — Đặt công trình, Trang trí cơ bản & Hệ thống Neo Đảo:**
  - Hệ thống `PlacementController` đặt công trình chức năng (Rương, Lò nung, Bàn chế tạo, Bàn nâng cấp) và 4–5 món trang trí cơ bản (Hàng rào, Lối đi, Lửa trại...) theo lưới có khung xem trước, kèm tháo/dời vị trí; hoạt động trên **cả đảo chính lẫn đảo đã neo** và lưu vào `IslandInstance.buildings`.
  - Mang **Neo trời** lên đảo có `can_anchor == true`, kích hoạt tại vị trí neo → đảo chuyển vĩnh viễn sang `ANCHORED`, bỏ bộ đếm rời đi.
  - Đảo thường (`can_anchor == false`) từ chối neo có thông báo rõ.
- **P4.4 — Mở rộng Đảo chính (Hướng A — Sửa cầu gỗ mở khu đất phụ):**
  - Thêm 2 khu đất phụ kế bên đảo chính (*Khu Vườn Đông* mở rộng ruộng & *Khu Xưởng Tây* đặt xưởng/trang trí), ban đầu bị chặn bởi **cầu gỗ gãy** (dùng `wood_bridge.png`).
  - Tương tác vào cầu gãy hiển thị nguyên liệu cần thiết (Gỗ + Đá + Xu); khi đủ và xác nhận → sửa cầu, mở va chạm đi qua và lưu cờ vào `unlock_flags`.
- **P4.5 — `SaveManager` (JSON v1, Atomic Write & Backup):**
  - Lưu tự động sau khi sinh đảo, neo đảo, đổi đảo, mở rộng cầu, ngủ sang ngày mới; và nút Lưu thủ công trong Pause Menu.
  - Ghi `.tmp` → kiểm tra → xoay vòng `.bak` → đổi tên `.json`. Nếu file lỗi, thử `.bak` và thông báo UI.
  - Viết `tests/test_save_manager.gd`.

**Kiểm thử P4:**
- *Headless Tests:* `SaveManager` lưu và tải lại khớp 100% `WorldState` (kể cả `unlock_flags` mở cầu), `InventoryState`, `farm_plots`, `node_states`, `buildings`, `ANCHORED` island; khôi phục được khi file chính bị hỏng.
- *Playtest:* Sửa cầu mở rộng đảo chính, đặt công trình/trang trí lên đảo chính và đảo neo → ngủ qua 3 ngày → thoát game mở lại từ Save → cầu đã sửa, đảo neo, công trình, cây trồng, mỏ đã đào, túi/kho và đảo phụ trong ngày giữ nguyên 100% (không reroll đảo mới).

---

## P5 — Alpha Polish, Art/Audio & Cân bằng

**Mục tiêu:** Đạt bản Alpha chơi mượt từ đầu đến cuối cho người chơi mới mà không cần giải thích ngoài game.

- **P5.1 — Tích hợp đầy đủ Pixel Art & Animation:**
  - Hoàn thiện tileset, sprite nhân vật (đi 8 hướng + vung công cụ), 4 giai đoạn cây trồng, hiệu ứng hạt (đất, gỗ, tia lửa quặng), khinh khí cầu bay giữa mây.
- **P5.2 — Âm thanh (`AudioManager`):**
  - Nhạc nền nhẹ theo ngày/đêm, ambience gió/mây/bến khí cầu, SFX đầy đủ cho từng hành động, thanh chỉnh âm lượng riêng trong Settings.
- **P5.3 — Onboarding nhẹ & Accessibility:**
  - Hướng dẫn gọn trong game (chữ gợi ý trên đảo chính ngày 1 + thư giới thiệu mở đầu), tùy chọn giảm rung màn hình, đổi phím cơ bản.
- **P5.4 — Playtest & Tinh chỉnh Cân bằng:**
  - Kiểm chứng toàn bộ 8 thông số ở Phụ lục GDD (độ dài ngày, cửa sổ đảo, số ô túi, giá bán, yields, công thức Neo trời) và cập nhật file `.tres`.
  - Nghiệm thu toàn bộ **7 tiêu chí nghiệm thu gameplay** trong `docs/GDD.md` Mục 17.

---

## Lộ Trình Sau MVP (Post-MVP Roadmap: P6 → P8)

Sau khi hoàn tất **Alpha MVP (Pre-P0 → P5)** và thiết lập **GitHub Actions CI (`ci.yml`)**, việc phát triển tiếp theo được chia thành 3 mốc rõ ràng để **tăng chiều sâu lối chơi có kiểm soát, không phình scope**:

### Mốc P6 — Chiều Sâu Nội Dung & Động Lực Dài Hạn (Content Expansion)
- **Mục tiêu:** Giải quyết vòng lặp năng lượng khi đi đảo dài, mở tiến trình Cấp 3 và tạo mục tiêu sưu tầm lâu dài.
- **P6.1 — Ăn nông sản & Nấu ăn nhẹ (Food & Energy Recovery):**
  - Cho phép ăn trực tiếp nông sản/nấm hoặc chế biến món ăn nhẹ tại Lửa trại / Bếp để hồi năng lượng giữa chuyến đi (`ItemData.energy_restore`).
- **P6.2 — Mở rộng Biomes & Tiến trình Cấp 3:**
  - Thêm **Đảo Vàng** (quặng vàng → Thỏi vàng → Công cụ Cấp 3 & Khinh khí cầu Cấp 3) và **Đảo Đất Màu Mỡ** (hạt giống hiếm giá trị cao).
  - Thêm biến thể layout thứ 2 (`forest_02.tscn`, `stone_iron_02.tscn`) cho các đảo bay để tăng độ bất ngờ khi khám phá Đảo Bí Ẩn.
- **P6.3 — Tab Bách Khoa / Bộ Sưu Tập (Collection & Discovery Log):**
  - Thêm tab thứ 5 trong `GameMenuUI` kiểu Stardew Valley để ghi nhận các đảo đã khám phá, nông sản đã thu hoạch, khoáng sản & công thức đã mở khóa.
- **P6.4 — Mở rộng Trang trí & Tiện ích Đảo Neo:**
  - Thêm 4–6 món trang trí mới (đèn lồng phát sáng ban đêm, ghế gỗ, chậu hoa, thùng ủ/cọc biển báo tùy chỉnh) và cho phép đặt trên cả Đảo Nhà lẫn Đảo đã Neo.

### Mốc P7 — Hoàn Thiện Sản Phẩm & Phát Hành (Beta & Release Pipeline)
- **Mục tiêu:** Đóng gói game thành sản phẩm hoàn chỉnh để người chơi ngoài có thể tải về hoặc chơi trực tiếp trên web.
- **P7.1 — Màn hình Tiêu đề & Nhiều Slot Lưu (`TitleScreen` + Save Slots 1–3):**
  - Tách màn hình mở đầu (Tiếp tục / Chọn Slot Lưu / Chơi mới / Cài đặt / Thoát), hỗ trợ đổi tên nông trại.
- **P7.2 — Tùy chỉnh Phím (Keybinding) & Accessibility:**
  - Cho phép đổi phím di chuyển/tương tác cơ bản trong Tab Cài đặt và lưu vào `user://settings.cfg`.
- **P7.3 — Đóng gói & CD Tự động (`export_presets.cfg` + `release.yml`):**
  - Cấu hình export **Windows (`.exe`)**, **Linux** và **Web (HTML5)**; tạo GitHub Actions `release.yml` tự build & đăng bản chơi lên **GitHub Releases** (và tùy chọn **itch.io / GitHub Pages**) mỗi khi gắn tag `v*.*.*`.

### Mốc P8 — Mở Rộng Cozy Tùy Chọn (Backlog Dài Hạn)
Chỉ triển khai sau khi **P7** đã có bản chơi Beta ổn định và phản hồi thực tế từ người chơi:
- **P8.1 — Thương nhân Khinh khí cầu / Sự kiện đặc biệt:** Thương nhân ghé bến theo chu kỳ ngày bán đồ trang trí/hạt giống hiếm.
- **P8.2 — Mùa vụ nhẹ (Xuân / Hạ / Thu / Đông):** Đổi bảng màu lá/cỏ, tỉ lệ thời tiết theo mùa và 1–2 giống cây đặc trưng mỗi mùa.
- **P8.3 — Câu cá trên mây (Sky Fishing) hoặc Nuôi thú nhỏ trên đảo nhà.**

---

## Lộ Trình Post-v1.2.0 (`P9 → P13`, `v1.3.0 → v1.7.0`)

### Mốc P9 (`v1.3.0`) — NPC Tưới Cây, Máy Chế Biến & Hệ Thống Nhiệm Vụ 3 Tầng
- **P9.1 — NPC Thuê Tưới Cây (`HelperNPC`):**
  - Mở khóa khi đạt **Mùa Hạ Năm 1 (`day >= 8`) VÀ Khinh khí cầu Cấp 2 (`balloon_tier >= 2`)**.
  - Giá thuê cố định **`250 Xu/ngày`** (tăng lên **`350 Xu/ngày`** vào ngày thời tiết **Tuyết**). Tự động trừ đầu ngày nếu hợp đồng còn bật (không đủ tiền → tự tạm ngưng + thông báo, không âm tiền).
  - Ngày thường: tự tìm ô đất đã xới/gieo chưa tưới trên Đảo Nhà và tưới mỗi **10–20 phút game** (ngẫu nhiên).
  - Ngày **Mưa**: vẫn trừ tiền bình thường (`250 Xu`), nhưng NPC đứng yên **che ô và cười thầm** kèm thoại trêu nhẹ!
- **P9.2 — Máy Chế Biến Nông Sản & Nấu Ăn Mở Rộng:**
  - Máy làm Phô mai (`Sữa Bò → Phô Mai Mây`), Máy làm Mayonnaise (`Trứng Gà → Sốt Mayonnaise Mây`), + 3 món nấu từ Cá Mây.
- **P9.3 — Hệ Thống Nhiệm Vụ 3 Tầng (`QuestManager`):**
  - Nhiệm vụ Ngày (Daily, không reroll cùng ngày), Nhiệm vụ Tiến trình (Story), và Nhiệm vụ Vĩnh Viễn (Permanent Endgame nhiều điều kiện khó).

### Mốc P10 (`v1.4.0`) — QoL Túi/Kho, Sự Kiện Mùa & Đánh Bóng
- **P10.1:** Nút Sắp xếp tự động (Sort) & Cất nhanh (Quick Stack) cho Túi/Rương kho + ghim tiến độ nhiệm vụ lên HUD.
- **P10.2:** Sự kiện cuối mùa (Ngày 7 mỗi mùa: Phiên Chợ Mây & Mưa Sao Băng rơi Bụi Sao) + đặt tên & mở rộng sức chứa chuồng thú.
- **P10.3:** Nhạc nền theo mùa/ban đêm & đánh bóng hiệu ứng thị giác.

### Mốc P11 (`v1.5.0`) — Cơ Chế Chiến Đấu Cozy & 3 Đảo Khinh Khí Cầu Cấp 3
- **P11.1:** Thanh HP nhân vật, Vũ khí (Kiếm Gỗ / Sắt / Tinh Thể), chém vòng cung theo chuột + knockback + i-frames. **Bảo vệ người chơi:** Hết HP tự về bến Đảo Nhà an toàn, trừ **`20% Xu`**, **không bao giờ mất vật phẩm**.
- **P11.2:** 3 loài quái vật đảo bay (`Slime Mây`, `Golem Đá Cổ`, `Bóng Ma Tinh Thể`) sinh theo `seed`, lưu trạng thái đã hạ gục trong ngày.
- **P11.3:** 3 đảo yêu cầu **KKC Cấp 3** (`Đảo Tàn Tích Cổ`, `Đảo Đỉnh Băng Tinh`, `Đảo Thánh Địa Anh Đào` neo được) + tài nguyên quý & vật phẩm đặc biệt.

### Mốc P12 (`v1.6.0`) — Endgame, Tay Cầm & Phát Hành Web (HTML5)
- **P12.1:** Nhiệm vụ vĩnh viễn gắn Chiến đấu & Đảo KKC Cấp 3 + Cúp kỷ niệm trang trí.
- **P12.2:** Hỗ trợ Tay cầm (Gamepad/Controller).
- **P12.3:** Xuất bản bản Web (HTML5) song song Windows `.exe` / Linux qua `release.yml`.

### Mốc P13 (`v1.7.0`) — Hỗ Trợ Di Động & Đóng Gói Android / iOS (Mobile Release)
> Có thể kéo lên ưu tiên sớm hơn bất cứ lúc nào sau P9/P10 vì game đã dùng `GL Compatibility` (tương thích tốt OpenGL ES 3.0 / Metal-ANGLE trên Mobile).
- **P13.1 — Điều khiển Cảm ứng & Giao diện Responsive (`TouchControlsOverlay`):**
  - Tự động bật khi phát hiện màn hình cảm ứng (`DisplayServer.is_touchscreen_available()`) kèm công tắc bật/tắt trong Tab Cài đặt để test trực tiếp trên PC.
  - **Virtual Joystick** (bên trái) di chuyển 8 hướng + 2 nút hành động lớn (bên phải): **Dùng công cụ / Gieo hạt** (Left-Click) và **Tương tác / Ăn** (Right-Click / `E`); hỗ trợ **Chạm trực tiếp vào ô đất / NPC / máy / thú nuôi** xung quanh nhân vật và nút chạm cho minigame câu cá (`FishingUI`).
  - Xử lý **Safe Area** (tai thỏ / Dynamic Island / thanh home bar trên iOS & Android) qua `DisplayServer.get_display_safe_area()`, phóng vùng chạm đủ thoải mái cho Hotbar, Menu Tab, Cửa hàng, Bản đồ và Rương kho ở chế độ màn hình ngang (`landscape`).
  - **Tự động lưu khi vào nền (`NOTIFICATION_APPLICATION_PAUSED`)** và xử lý nút Back trên Android (`NOTIFICATION_WM_GO_BACK_REQUEST`) để không bao giờ mất tiến độ khi người chơi chuyển ứng dụng.
- **P13.2 — Đóng gói Android (`.apk` / `.aab`) & CI/CD Tự động (`release.yml`):**
  - Thêm preset **Android** vào `export_presets.cfg` (`arm64-v8a` + `armeabi-v7a`, icon & adaptive icon Sprout Lands, quyền lưu trữ nội bộ `user://`).
  - Tích hợp job build **Android `.apk`** (ký bằng debug/release keystore qua GitHub Secrets) vào `.github/workflows/release.yml` để mỗi tag `v*.*.*` tự động đăng kèm file cài đặt Android lên GitHub Releases (hỗ trợ xuất `.aab` khi phát hành Google Play).
- **P13.3 — Đóng gói iOS (Unsigned `.ipa`) & Hỗ trợ PWA trên Safari:**
  - Thêm preset **iOS** vào `export_presets.cfg` (Bundle ID, bộ icon App Store, khóa hướng ngang Landscape, cấu hình `GL Compatibility`).
  - Thêm job chạy trên runner `macos-latest` trong `.github/workflows/release.yml` để tự động build & đóng gói **unsigned `.ipa`** (`xcodebuild` với `CODE_SIGNING_ALLOWED=NO`, đóng gói `Payload/*.app` → `.ipa`) đăng trực tiếp lên GitHub Releases để người dùng iPhone cài miễn phí qua **AltStore / Sideloadly / SideStore** (và sẵn sàng bật ký tự động **TestFlight / App Store** khi gắn Apple Developer Certificate + Provisioning Profile vào GitHub Secrets).
  - Bật metadata **PWA (Thêm vào Màn hình chính)** cho bản Web HTML5 (P12.3) kết hợp Touch Controls (P13.1) để người chơi iOS có thể mở chơi toàn màn hình miễn phí trên Safari mà không bị giới hạn 7 ngày.

### Nguyên Tắc Giữ Hướng (Anti-Scope-Creep Guardrails)
1. **Mỗi lát cắt P6.x / P7.x = 1 nhánh `feat/...` + 1 PR nhỏ gọn**, có unit test đi kèm và qua sạch **GitHub Actions CI**.
2. **Không phá vỡ 8 Bất Biến Thiết Kế** trong `AGENTS.md` (1 đảo/ngày không reroll, KKC tự động, không xóa đồ khi đầy túi/01:00, tách `Resource` dữ liệu tĩnh khỏi `IslandInstance`).
3. **Không làm đồng thời 2 hệ thống lớn** (hoàn thiện & playtest xong từng lát cắt rồi mới sang lát cắt tiếp theo).

---

## Lộ Trình Độc Bản Post-v1.7 (`P14 → P16`, `v1.8.0 → v2.0.0`)

> **Tầm nhìn:** Khai thác bản sắc riêng chỉ game nông trại đảo bay mới có — **khác biệt hoàn toàn với công thức Stardew Valley truyền thống**, xoay quanh **độ cao tầng mây**, **cộng hưởng quần đảo neo** và **hệ sinh thái sinh vật bầu trời**.

### Mốc P14 (`v1.8.0`) — Lõi Khinh Đảo (`Skyheart Core`) & 3 Tầng Độ Cao Mây
- **Cỗ máy trung tâm — Lõi Khinh Đảo (`Skyheart Core`):**
  - Trụ đá cổ khảm tinh thể gió đặt trên Đảo Nhà (mở khóa bằng công thức chế tạo tại Bàn Chế Tạo / Lò Nung hoặc sửa chữa trên Đảo Nhà), cho phép người chơi chủ động **nâng / hạ toàn bộ Đảo Nhà giữa 3 tầng mây**:
    1. **Tầng Sương Mù (`1.000m`):** Khí hậu ẩm mát, sương mù dịu; **50% đất đã xới tự giữ ẩm qua đêm**, nấm/rêu phát sáng mọc dồi dào, ưu tiên xuất hiện các đảo Rừng Ẩm.
    2. **Tầng Nắng Gió (`2.500m`):** Tầng tiêu chuẩn cân bằng cho nông trại, cây trồng 4 mùa và chăn nuôi.
    3. **Tầng Cực Quang (`4.500m`):** Tầng cao lạnh & quang đãng; ban đêm có **cực quang & mưa sao băng gấp 3 lần**, cây trồng thu hoạch tại đây có tỉ lệ đột biến thành **Biến thể Tinh Tú (`Astral`)** bán giá trị cao (đánh đổi: đất khô nhanh hơn).
- **Hiệu ứng chuyển động như đang di chuyển hòn đảo thật (`Island Ascent / Descent Sequence`):**
  - Rung nhẹ địa chấn khởi động (tôn trọng cài đặt `reduce_screen_shake`) kết hợp âm thanh cơ khí trầm ấm + tiếng gió rít xuyên mây.
  - Các lớp mây nền (`CloudParallax`) **trôi ngược chiều thẳng đứng mạnh** (nâng đảo lên → mây ào ào trôi xuống; hạ đảo xuống → mây vọt ngược lên) kèm các **vệt gió dọc (`WindStreak`)** lướt qua màn hình.
  - Camera / đảo hơi **nhún xuống lấy đà rồi nâng bổng mượt mà** (`ease-in-out`), bảng màu bầu trời & `DaylightModulate` chuyển dần sang sắc độ tầng mây mới.
  - Đồng hồ đo độ cao trượt số trực tiếp trên màn hình (`2.500m → 4.500m`) trong suốt ~2.2 giây chuyển tầng.
- **Lưu trữ & Kiểm thử:**
  - Lưu trạng thái `altitude_layer` (`0 = Sương Mù`, `1 = Nắng Gió`, `2 = Cực Quang`) và `skyheart_unlocked` vào `SaveManager` JSON v1.
  - Bổ sung unit test `tests/test_p14_skyheart_altitude.gd`.

### Mốc P15 (`v1.9.0`) — Cộng Hưởng Quần Đảo Neo (`Archipelago Wind-Conduit Synergy`)
- Các đảo đặc biệt đã được neo bằng **Neo Trời** (*Thánh Địa Tinh Thể*, *Đỉnh Băng Tinh*, *Thánh Địa Anh Đào*, *Tàn Tích Cổ*) có thể kích hoạt **Dây Gió Cộng Hưởng** nối trực tiếp về Đảo Nhà.
- Hiển thị dây gió lấp lánh trên **Bản Đồ Trời (`WorldMapUI`)** và biểu tượng buff đang kích hoạt trên HUD.
- Hiệu ứng sinh thái & công thức độc quyền theo từng đảo neo:
  - **Thánh Địa Tinh Thể:** Năng lượng tinh thể giúp máy chế biến (Phô mai / Mayonnaise) hoạt động nhanh gấp đôi + phát sáng dịu về đêm.
  - **Đỉnh Băng Tinh:** Luồng khí lạnh thổi về Đảo Nhà, mở khóa chế biến **Đồ Lạnh** (*Kem Tuyết Mây*, *Phô Mai Băng*).
  - **Thánh Địa Anh Đào:** Hút đàn bướm mây về tự thụ phấn, tăng tỉ lệ thu hoạch nông sản hiếm chất lượng cao.
  - **Tàn Tích Cổ:** Tăng tỉ lệ rơi cổ vật & quặng quý khi khai thác trên các đảo phụ.
- Lưu danh sách `conduit_linked_islands` trong `SaveManager` JSON v1 + unit test `tests/test_p15_archipelago_synergy.gd`.

### Mốc P16 (`v2.0.0`) — Hệ Sinh Thái Sinh Vật Mây Hoang Dã (`Sky-Creature Companions`)
- Chế tạo **Chuông Gió (`Wind Chime`)** để dụ 3 loài sinh vật mây kỳ ảo xuất hiện trên các đảo tầng cao / đảo neo về sinh sống cùng nông trại Đảo Nhà:
  - **Sứa Mây (`Cloud Jelly`):** Bay lơ lửng hút sương đêm tạo giọt *Nước Mây* tự tưới các ô đất xung quanh vào sáng sớm.
  - **Cừu Sấm (`Storm Ram`):** Tích điện vào ngày Mưa/Gió hoặc Tầng Cực Quang để nhả ra *Tơ Ánh Sáng* dùng chế tạo đồ cao cấp.
  - **Rùa Đảo Mini (`Terrapin Isle`):** Cõng 1 chậu đất mini trên mai, tự đi tìm vùng nắng đẹp trên Đảo Nhà giúp hạt giống trồng trên lưng lớn nhanh gấp đôi.
- Lưu trạng thái sinh vật mây vào `SaveManager` JSON v1 + tích hợp Bách khoa + unit test `tests/test_p16_sky_creatures.gd`.

---

## Lộ Trình Mở Rộng Post-v2.0 (`P17 → P19`, `v2.1.0 → v2.3.0`)

> **Tầm nhìn:** Tạo vòng lặp liên kết hoàn chỉnh giữa **không gian sống ấm cúng trong nhà (`P17`)**, **thám hiểm chiều sâu hầm mỏ khí quyển (`P18`)** và **cộng đồng du khách bầu trời gắn kết (`P19`)**. Tài nguyên tìm được ở `P18` dùng để trưng bày tại `P17` hoặc rèn bùa công cụ tại `P19`, còn bản vẽ/quà kỷ niệm từ `P19` lại làm đẹp thêm Ngôi Nhà `P17`.

### Mốc P17 (`v2.1.0`) — Nội Thất Nhà Trên Mây & Tủ Đồ (`Sky Cottage & Wardrobe`)
- **Không gian bên trong Ngôi Nhà (`cottage_interior.tscn`):**
  - Tương tác cửa Ngôi Nhà trên Đảo Nhà để bước vào bên trong (và bước ra cửa để trở lại sân Đảo Nhà, giữ nguyên đồng hồ & trạng thái thế giới).
  - **Giường ngủ ấm áp:** Ngủ sang ngày mới ngay trong phòng ngủ.
  - **Bếp Nấu Chuyên Nghiệp (`Cottage Kitchen`):** Nấu tất cả món Lửa Trại + mở khóa 2 món đặc sản cao cấp (*Bánh Tart Khế Sao*, *Lẩu Mây Bốn Mùa* hồi đầy 100 Năng lượng).
  - **Tủ Đồ (`Wardrobe`):** Đổi **4 phong cách trang phục / phụ kiện** cho nhân vật (*Nông Dân Mây*, *Mũ Rơm Nắng*, *Áo Choàng Cực Quang*, *Mũ Hoa Anh Đào*) chuẩn pixel art Sprout Lands.
  - **Trang trí nội thất & Kệ Trưng Bày:** Tận dụng `PlacementController` trong nhà với 5 món nội thất mới (*Thảm Dệt Mây*, *Bàn Trà Gỗ*, *Kệ Sách Nhỏ*, *Chậu Cây Trong Nhà*, *Kệ Trưng Bày Cổ Vật/Cúp*).
- **Lưu trữ & Kiểm thử:**
  - Lưu bố cục nội thất nhà (`cottage_interior` instance) và `player_outfit_id` trong `SaveManager` JSON v1 + unit test `tests/test_p17_sky_cottage.gd`.

### Mốc P18 (`v2.2.0`) — Hầm Mỏ Khí Quyển 10 Tầng (`Cloud Cavern Expedition`)
- **Lối vào Hầm Mỏ Mây (`Cloud Cavern Entrance`):**
  - Mở khóa lối xuống hầm mỏ tầng ngầm gồm **10 tầng (`Tầng 1 → Tầng 10`)**, mỗi tầng sinh tài nguyên và quái vật theo `seed` ngày + số tầng (không reroll khi tải lại trong cùng ngày).
- **Cơ chế thám hiểm Cozy & An toàn:**
  - Đập đá/quặng tìm **Cầu Thang Mây** đi xuống tầng kế tiếp; **Thang Máy Mây** tự động mở khóa vĩnh viễn tại **Tầng 5** và **Tầng 10** (`cavern_max_floor`) để các ngày sau đi thẳng xuống.
  - Ánh sáng hang động dịu ấm, **2 khoáng sản độc quyền tầng sâu** (*Tinh Thể Sấm*, *Ngọc Thiên Thanh*), và **Rương Báu Tầng 5 & Tầng 10**.
  - **Bảo vệ người chơi:** Có thể rút về bất cứ lúc nào bằng Thang Dây; hết HP hoặc chạm 01:00 vẫn giữ nguyên 100% vật phẩm!
- **Lưu trữ & Kiểm thử:**
  - Lưu `cavern_max_floor` và trạng thái rương tầng sâu trong `SaveManager` JSON v1 + unit test `tests/test_p18_cloud_cavern.gd`.

### Mốc P19 (`v2.3.0`) — Bến Cảng Mây & Du Khách Bầu Trời (`Sky Port & Visitors`)
- **2 NPC Du Khách Mây ghé thăm theo lịch chu kỳ** (kèm sprite `32×32` & chân dung `24×24` chuẩn Sprout Lands):
  - **Lumi — Họa Sĩ Mây** (ghé mỗi 4 ngày): Bán bộ nội thất/tranh phong cảnh độc quyền trang trí Ngôi Nhà (`P17`).
  - **Bram — Thợ Rèn Bầu Trời** (ghé mỗi 5 ngày): Dùng *Tinh Thể Sấm*, *Ngọc Thiên Thanh* (`P18`) và *Tơ Ánh Sáng* (`P16`) để **Khảm Bùa Công Cụ (`Tool Enchantments`)**: *Bền Bỉ* (`-25%` tiêu hao năng lượng), *Bội Thu* (`+20%` rơi thêm tài nguyên), *Nhanh Nhẹn* (`+12%` tốc độ di chuyển).
- **Độ Thân Thiết & Quà Tặng Cozy (`0–5 Tim`):**
  - Tặng tối đa 1 món quà/ngày cho **Pip, Tí Mây, Lumi, Bram**; đạt mốc **3 Tim** & **5 Tim** mở khóa giảm giá 15%, thoại đặc biệt và **Quà Kỷ Niệm** trưng bày được trong Ngôi Nhà.
- **Lưu trữ & Kiểm thử:**
  - Lưu `npc_friendships`, `npc_gifted_today`, `tool_enchantments` trong `SaveManager` JSON v1 + unit test `tests/test_p19_sky_visitors.gd`.

---

## Lộ Trình Độc Bản Post-v2.3 (`P20 → P22`, `v2.4.0 → v2.6.0`)

> **Tầm nhìn:** Khai thác sâu bản sắc riêng của game nông trại đảo bay — biến người chơi thành **Thuyền Trưởng Quần Đảo Bầu Trời**: phái hạm đội khinh khí cầu trinh sát (`P20`), kéo & ghép các mảnh đảo vệ tinh mang vi khí hậu riêng (`P21`), và chào đón Đoàn Tàu Bay Chợ Đêm cùng Nghi Thức Thả Đèn Trời (`P22`).

### Mốc P20 (`v2.4.0`) — Hạm Đội Khinh Khí Cầu Trinh Sát (`Scout Balloon Fleet`)
- **Bến Khinh Khí Cầu Trinh Sát (`Scout Dock`):**
  - Chế tạo & mở khóa tối đa **3 Khinh Khí Cầu Trinh Sát Mini** neo tại bến phụ trên Đảo Nhà (sprite chuẩn Sprout Lands, có hoạt ảnh cất cánh bay đi & trở về).
- **3 Hải Trình Thám Hiểm Theo Hướng Gió:**
  1. **Săn Kho Báu Mây (`Cloud Treasure`):** Mang về Xu, Cổ Vật, Bụi Sao & *Mảnh Bản Đồ Vệ Tinh*.
  2. **Khai Thác Quặng Sâu (`Deep Ore Run`):** Mang về Quặng Sắt, Vàng, *Tinh Thể Sấm* & *Ngọc Thiên Thanh*.
  3. **Giao Thương Thành Phố Mây (`Sky City Trade`):** Mang về Xu lớn, Hạt giống quý & nguyên liệu đặc sản.
- **Đồng hành Sinh Vật Mây (`P16` Synergy):** Cử 1 Sinh Vật Mây (*Sứa Mây / Cừu Sấm / Rùa Đảo Mini*) đi cùng chuyến bay để tăng **`+25%` cơ hội Nhận Thưởng Lớn (Jackpot)**!
- **Lưu trữ & Kiểm thử:**
  - Lưu `scout_balloons_unlocked`, `scout_missions` trong `SaveManager` JSON v1 + unit test `tests/test_p20_scout_fleet.gd`.

### Mốc P21 (`v2.5.0`) — Ghép Mảnh Đảo Vệ Tinh (`Satellite Island Grafting`)
- **3 Mảnh Đảo Vệ Tinh có thể kéo & xích neo sát rìa Đảo Nhà** (mở khóa bằng *Mảnh Bản Đồ Vệ Tinh* từ `P20` hoặc chế tạo Dây Xích Neo, nối thẳng bằng cầu gỗ nhỏ):
  1. **Mảnh Suối Nước Nóng Mây (`Cloud Hot Spring`):** Ngâm mình hồi đầy `100` Năng Lượng & `100` HP miễn phí **1 lần/ngày**.
  2. **Mảnh Vườn Băng Vĩnh Cửu (`Permafrost Garden`):** Vi khí hậu lạnh cho phép trồng & thu hoạch cây Mùa Đông quanh năm bất kể mùa hiện tại.
  3. **Mảnh Đài Hoa Anh Đào (`Sakura Glade`):** Vi khí hậu xuân vĩnh viễn + cánh hoa bay, giúp vật nuôi tăng tim nhanh gấp đôi & tăng chất lượng thu hoạch.
- **Lưu trữ & Kiểm thử:**
  - Lưu `grafted_satellites`, `hot_spring_used_day` trong `SaveManager` JSON v1 + unit test `tests/test_p21_satellite_grafting.gd`.

### Mốc P22 (`v2.6.0`) — Đoàn Tàu Bay Chợ Đêm & Lễ Hội Thả Đèn Trời (`Floating Night Market & Sky Lanterns`)
- **Đoàn Tàu Bay Chợ Đêm (`Floating Night Market`):**
  - Cập sát rìa Đảo Nhà vào **đêm Ngày 5 & Ngày 7 mỗi mùa (`19:00 → 00:30`)** (hoặc bất kỳ đêm nào khi Đảo Nhà ở Tầng Cực Quang `4.500m`), với chuỗi khinh khí cầu thắp đèn lồng lấp lánh trên nền trời sao.
  - Mở sạp hàng hiếm ban đêm & cổ vật đặc biệt.
- **Nghi Thức Thả Đèn Trời (`Sky Lantern Release`):**
  - Chọn **màu đèn lồng** (Vàng Nắng / Hồng Anh Đào / Xanh Cực Quang) + **1 trong 3 Điều Ước**: *Ước Mùa Màng* (`+25%` sản lượng thu hoạch), *Ước Tài Lộc* (`+20%` giá bán), *Ước Kho Báu* (`+25%` thưởng Khinh Khí Cầu Trinh Sát & mỏ quặng).
  - Hiệu ứng hàng chục đèn trời pixel bay vút lên giữa bầu trời sao & kích hoạt **Buff Chúc Phúc kéo dài 3 ngày** (hiển thị trên HUD).
- **Lưu trữ & Kiểm thử:**
  - Lưu `lantern_wish_id`, `lantern_wish_expire_day` trong `SaveManager` JSON v1 + unit test `tests/test_p22_night_market_lanterns.gd`.

---

## Lộ Trình Đánh Bóng & Ra Mắt Web/Quốc Tế Post-v2.6 (`P23 → P26`, `v2.7.0 → v2.10.0`)

> **Tầm nhìn:** Tối ưu hóa trải nghiệm phát hành thực tế trên Web (`itch.io` / GitHub Pages) và đa nền tảng để kéo & giữ chân người chơi toàn cầu — bảo vệ dữ liệu lưu trữ trên trình duyệt (`P23`), mở rộng sang song ngữ Việt/Anh (`P24`), tự động hóa pipeline deploy web (`P25`), và đánh bóng trải nghiệm 15 phút đầu cùng cảm giác chơi (`P26`).

### Mốc P23 (`v2.7.0`) — Xuất / Nhập File Save Di Động (`.json`) cho Web & Mobile (`Portable Save Export/Import`)
- **Bảo vệ dữ liệu người chơi Web/Mobile:**
  - Bổ sung nút **Xuất Save (`.json`)** và **Nhập Save (`.json`)** trực tiếp trên từng Save Slot ở `TitleScreen` và trong Tab Cài đặt (`GameMenuUI`).
  - Trên **Web HTML5**: dùng `JavaScriptBridge` kích hoạt tải file `.json` về máy (`Blob` download) và mở hộp thoại chọn file trình duyệt (`<input type="file">`) để khôi phục.
  - Trên **Desktop / Mobile**: dùng `FileDialog` (hoặc lưu vào thư mục người dùng) với tên file chuẩn hóa (`skyanchor_slot1_dayXX.json`).
- **An toàn & Kiểm thử:**
  - Luôn kiểm tra cấu trúc JSON hợp lệ (`SaveManager.validate_save_dict`) trước khi ghi đè; tự động xoay bản sao lưu `.bak` trước khi nạp đè slot.
  - Unit test `tests/test_p23_portable_save.gd` (export/import round-trip, từ chối JSON hỏng/sai phiên bản, giữ nguyên dữ liệu cũ khi import lỗi).

### Mốc P24 (`v2.8.0`) — Hệ Thống Song Ngữ Việt / Anh (`Bilingual Localization VI/EN`)
- **Chuyển đổi ngôn ngữ mượt mà:**
  - Xây dựng `LocaleManager` (hoặc `TranslationServer` nhẹ) kèm bảng dịch đầy đủ `VI / EN` cho toàn bộ giao diện người chơi (`TitleScreen`, `HUD`, `GameMenuUI`, `WorldMapUI`, `ShopUI`, `CraftUI`, `NightMarketUI`, `ScoutFleetUI`, `SatelliteGraftUI`, `SkyheartUI`, `VisitorUI`, `NewGameIntroOverlay`, thông báo Toast, tên vật phẩm/đảo/nhiệm vụ cốt lõi).
  - Thêm công tắc đổi ngôn ngữ **`Tiếng Việt / English`** ngay tại `TitleScreen` và Tab Cài đặt; lưu tùy chọn vào `user://settings.cfg` và tự nhận diện ngôn ngữ hệ thống/trình duyệt lần đầu mở game.
- **Kiểm thử:**
  - Unit test `tests/test_p24_localization.gd` (đảm bảo mọi khóa dịch đều có đủ cả `vi` và `en`, chuyển đổi runtime không mất khóa, persist cài đặt).

### Mốc P25 (`v2.9.0`) — Tự Động Hóa Deploy Web (`GitHub Pages` & `itch.io butler`)
- **CI/CD Web không cần upload tay:**
  - Bổ sung workflow `.github/workflows/deploy-web.yml` tự động chạy headless export preset `"Web"` và deploy thẳng lên **GitHub Pages** mỗi khi merge vào `main` hoặc phát hành tag `v*.*.*`.
  - Tích hợp bước tùy chọn đẩy tự động bản HTML5 lên **itch.io** qua `butler` (kích hoạt khi repo có `BUTLER_API_KEY` trong GitHub Secrets).
- **Tối ưu trải nghiệm tải trang HTML5:**
  - Tùy biến thanh loading / icon / màu nền khởi động của bản Web đồng bộ thẩm mỹ Sprout Lands, cập nhật hướng dẫn vận hành trong `README.md` & `docs/GIT_WORKFLOW.md`.

### Mốc P26 (`v2.10.0`) — Đánh Bóng 15 Phút Đầu & Game Feel (`FTUE & Juice Polish`)
- **Trải nghiệm người mới (Ngày 1–7):**
  - Tinh chỉnh gợi ý khởi đầu, bảng hướng dẫn nhanh các tính năng mở rộng (`P14–P22`) để người chơi mới dễ nắm bắt mà không bị ngợp.
  - Điều chỉnh cân bằng kinh tế & nhịp độ đầu game dựa trên phản hồi thực tế từ bản chơi thử Web/itch.io.
- **Cảm giác chơi (`Juice` & Âm thanh):**
  - Bổ sung SFX & micro-VFX cho các điểm nhấn mới: thả đèn trời, mở rương tầng sâu, cất cánh hạm đội trinh sát, ngâm suối nước nóng, ghép đảo vệ tinh, số nổi `+Xu` / `+Năng lượng` mượt mà.
  - Unit test `tests/test_p26_polish_balance.gd` kiểm chứng các mốc cân bằng & trạng thái hướng dẫn.
