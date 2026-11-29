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
