# Theo Dõi Tiến Độ (Progress Tracker) — Skyanchor Farm: Horizons!

> Cập nhật file này **trong cùng PR** mỗi khi hoàn thành một đầu việc hoặc chuyển trạng thái mốc phát triển.

## Tổng quan Mốc Phát Triển

| Mốc | Nội dung | Trạng thái | Tiến độ | Ghi chú |
| :--- | :--- | :---: | :---: | :--- |
| **Docs** | Bộ tài liệu nền tảng trước khi code | 🟢 Done | 8/8 | Hoàn tất sau phiên review GDD |
| **Pre-P0** | Khởi tạo Git, thư mục, `project.godot`, test runner | 🟢 Done | 3/3 | Đã nạp Sprout Lands (16×16), cấu hình 480×270 & `git init` |
| **P0** | Di chuyển & Tương tác lõi (Stardew-style) | 🟢 Done | 4/4 | Nhánh `feat/p0-home-island-movement` |
| **P1** | Nông trại, Vật phẩm & Nhịp ngày đêm | 🟢 Done | 4/4 | Nhánh `feat/p1-farming-day-night` |
| **P2** | Hệ thống Đảo & Bản đồ thế giới | 🟢 Done | 4/4 | Nhánh `feat/p2-islands-world-map` |
| **P3** | Khinh khí cầu, Đảo phụ Hybrid & Khai thác | 🟢 Done | 4/4 | Nhánh `feat/p3-balloon-visiting-islands` |
| **P4** | Chế tạo, Kinh tế, Mở rộng Đảo, Neo đảo & Save/Load | 🟢 Done | 5/5 | Nhánh `feat/p4-economy-crafting-anchor` |
| **P5** | Alpha Polish, Art/Audio & Cân bằng | 🟢 Done | 4/4 | Đã merge vào `main` |
| **CI** | GitHub Actions CI & Full Test Suite (10/10) | 🟢 Done | 1/1 | `.github/workflows/ci.yml` + `test_runner.tscn` (151/151 pass) |
| **P6** | Post-MVP: Content Expansion (Food, Tier 3, Collection, Decor) | 🟢 Done | 4/4 | Hoàn thành toàn bộ P6 (P6.1 → P6.4) |
| **P7** | Post-MVP: Beta & Release Pipeline (Title, Slots, Export) | 🟢 Done | 3/3 | Hoàn thành TitleScreen, 3 Save Slots, Keybinding, `export_presets.cfg` & `release.yml` |
| **P8** | Post-MVP: Mở Rộng Cozy (Thương nhân, Mùa vụ, Câu cá mây & Chăn nuôi) | 🟢 Done | 4/4 | Hoàn thành trọn bộ P8 & phát hành `v1.2.0` |
| **P9** | Post-v1.2.0: NPC Tưới Cây, Máy Chế Biến & Nhiệm Vụ 3 Tầng | 🟢 Done | 3/3 | Hoàn thành trọn bộ P9 & phát hành `v1.3.0` |
| **P10** | Post-v1.2.0: QoL Túi/Kho, Sự Kiện Mùa & Đánh Bóng | 🟢 Done | 3/3 | Hoàn thành trọn bộ P10 (Sort/Quick Stack/Pin HUD, Phiên Chợ Mây & Mưa Sao Băng, Chuồng 10 bé & Đổi tên, Nhạc mùa/đêm & Đom đóm/Cánh hoa/Sao băng) |
| **P11** | Post-v1.2.0: Chiến Đấu Cozy & 3 Đảo KKC Cấp 3 | 🟢 Done | 3/3 | Hoàn thành trọn bộ P11 (HP/3 Kiếm/Cứu hộ -20% Xu, 3 Quái vật đảo bay & 3 Đảo KKC Cấp 3) |
| **P12** | Post-v1.2.0: Endgame, Tay Cầm & Web HTML5 | 🟢 Done | 3/3 | Hoàn thành trọn bộ P12 (2 Nhiệm vụ Endgame + Cúp Chân Trời, Hỗ trợ Tay cầm Gamepad & Web HTML5 PWA) |
| **P13** | Post-v1.2.0: Di Động (Touch UI, Android `.apk`/`.aab` & iOS) | 🟢 Done | 3/3 | Hoàn thành trọn bộ P13 (TouchControlsOverlay + Safe Area + Auto-save vào nền, Android `.apk` & iOS unsigned `.ipa` trên `release.yml`) |

---

## Chi tiết Đầu việc

### Pre-P0 — Khởi tạo Dự án, Git & Khung Kiến trúc
- [x] **Pre-0.1** Khởi tạo Git (`git init`), cấu trúc thư mục `src/`, `scenes/`, `data/`, `assets/`, `tests/`
- [x] **Pre-0.2** Nạp asset pack vào `res://assets/`, chốt kích thước tile/viewport và `InputMap` trong `project.godot`
- [x] **Pre-0.3** Dựng khung Autoloads và headless test runner (`res://tests/run_tests.gd`)

### P0 — Di chuyển & Tương tác Lõi
- [x] **P0.1** Scene `main.tscn` và `home_island.tscn` (`TileMapLayer` + va chạm bờ đảo)
- [x] **P0.2** `PlayerController` 8 hướng, `y_sort_enabled`, `Camera2D`
- [x] **P0.3** `TileTargeter` theo chuột + `TileCursor` + Left-Click tool / Right-Click interact
- [x] **P0.4** Thanh Hotbar cơ bản (`1–9` & cuộn chuột)

### P1 — Nông trại, Vật phẩm & Nhịp Ngày Đêm
- [x] **P1.1** `TimeManager` (06:00–22:00, ngủ sang ngày, tint ánh sáng ngày/đêm)
- [x] **P1.2** `ItemData` / `CropData` (`.tres`) & `InventoryManager` lõi (20 ô, stack 99)
- [x] **P1.3** `FarmPlot` & `Crop` (xới → gieo → tưới → lớn qua ngày → thu hoạch)
- [x] **P1.4** HUD cơ bản & Unit tests (`test_time_manager.gd`, `test_inventory_manager.gd`, `test_farming.gd`)

### P2 — Hệ thống Đảo & Bản đồ Thế giới
- [x] **P2.1** `IslandData` (`.tres` cho 4 đảo phụ MVP) & `IslandInstance`
- [x] **P2.2** `IslandManager` (weighted random, 1 đảo/ngày, chống reroll, lifecycle & luật bảo vệ)
- [x] **P2.3** `WorldMapUI` (trạng thái, thời hạn, lý do khóa) & Toast/Nhật ký thông báo
- [x] **P2.4** Unit tests `test_island_manager.gd`

### P3 — Khinh khí cầu, Đảo phụ Hybrid & Khai thác
- [x] **P3.1** `BalloonDock` & luồng bay tự động + chuyển cảnh + tự về an toàn lúc 01:00
- [x] **P3.2** 4 scene đảo phụ Hybrid (`forest`, `stone_iron`, `wild`, `special_anchorable`) + `hydrate(seed)`
- [x] **P3.3** `ResourceNode` (chặt cây, đào đá/quặng, mở rương) lưu `node_states` vào `IslandInstance`
- [x] **P3.4** Kho đảo chính (Storage Chest) & xử lý túi đầy an toàn

### P4 — Chế tạo, Kinh tế, Mở rộng Đảo, Neo Đảo & Lưu/Tải
- [x] **P4.1** Thùng bán/mua hạt giống & cơ chế bảo vệ vật phẩm không cho bán nhầm
- [x] **P4.2** `RecipeData`, Bàn chế tạo (công cụ, trang trí cơ bản, Neo trời), Lò nung, Bàn nâng cấp
- [x] **P4.3** Đặt/tháo công trình & trang trí cơ bản trên đảo chính/đảo neo + Neo đảo đặc biệt vĩnh viễn
- [x] **P4.4** Mở rộng Đảo chính (Hướng A: sửa cầu gỗ mở khóa Khu Vườn Đông & Khu Xưởng Tây, lưu `unlock_flags`)
- [x] **P4.5** `SaveManager` (JSON v1, atomic write, backup `.bak`) & `test_save_manager.gd`

### P5 — Alpha Polish, Art/Audio & Cân bằng
- [x] **P5.1** Hoàn thiện pixel art, animation 8 hướng, hiệu ứng hạt & mây trời
- [x] **P5.2** `AudioManager` (nhạc nền ngày/đêm, ambience, SFX, cài đặt âm lượng)
- [x] **P5.3** Onboarding ngày 1, tùy chọn giảm rung & đổi phím cơ bản
- [x] **P5.4** Playtest cân bằng Phụ lục GDD & nghiệm thu 7 tiêu chí gameplay

### CI & Lộ Trình Sau MVP (Post-MVP: P6 → P7)
- [x] **CI** Thiết lập `.github/workflows/ci.yml` & `tests/test_runner.tscn` (10/10 suite — **151/151 pass**)
- [x] **P6.1** Ăn nông sản & nấu ăn nhẹ hồi năng lượng (`ItemData.energy_restore`, 3 món ăn Lửa Trại, `test_food_energy.gd`)
- [x] **P6.2** Thêm Đảo Vàng (`gold_island`), Đảo Đất Màu Mỡ (`fertile_island`), hạt Khế Sao hiếm, tiến trình Cấp 3 & biến thể layout thứ 2 (`forest_02`, `stone_iron_02`)
- [x] **P6.3** Tab Bách khoa / Bộ sưu tập (Collection Tab) trong `GameMenuUI` (Nông sản, Khoáng sản, 6 Đảo bay, Công thức + lưu Save JSON v1 & `test_p6_3_collection.gd`)
- [x] **P6.4** Mở rộng trang trí & tiện ích Đảo Neo (Đèn lồng gỗ & Lửa trại phát sáng ban đêm, Ghế gỗ, Chậu hoa đất nung, Cọc biển báo gỗ, Bụi hoa trang trí & `test_p6_4_decor_glow.gd`)
- [x] **P7.1** Màn hình Tiêu đề (`TitleScreen`) & Save Slots 1–3 (đặt tên Nông trại, nút Tiếp tục, Xóa slot, nút Về màn hình chính)
- [x] **P7.2** Tùy chỉnh phím (Keybinding) trong Tab Cài đặt (`AudioManager` lưu `user://settings.cfg` + Đặt lại mặc định)
- [x] **P7.3** Cấu hình `export_presets.cfg` (Windows / Linux / Web) + CD `.github/workflows/release.yml` & `test_p7_beta_release.gd`
- [x] **P8.1** Thương nhân Khinh khí cầu Pip (ghé Đảo Nhà mỗi 3 ngày, 4 món hàng hiếm giới hạn + 3 Đơn hàng ×1.6 Xu, lưu Save JSON v1, `MerchantUI` & `test_p8_1_sky_merchant.gd`) + Kiểm kê & dọn asset thừa (`docs/ASSETS_LICENSE.md`)
- [x] **P8.2** Mùa vụ nhẹ (Xuân / Hạ / Thu / Đông — 7 ngày/mùa, đổi tint ánh sáng, tỉ lệ thời tiết theo mùa, thưởng `+1` sản lượng cây đúng mùa & `test_p8_2_seasons.gd`)
- [x] **P8.3** Câu cá trên mây (Sky Fishing): Cần câu mây (`tool_fishing_rod` + công thức Bàn chế tạo + bán tại Cửa hàng), 5 loài Cá Mây theo mùa/thời tiết/giờ, `FishingUI` timing minigame, tích hợp Bách khoa & `test_p8_3_sky_fishing.gd`
- [x] **P8.4** Hệ thống Chăn nuôi Cozy trên Đảo Nhà: Gà Mây, Bò Sữa, Heo Đất (mua tại Cửa hàng, tự đi dạo, vuốt ve hàng ngày → sáng hôm sau thu Trứng / Sữa / Nấm Cục Quý, lưu Save JSON v1 & `test_p8_4_livestock.gd`)

---

## Nhật ký Quyết định (Decision Log)

| Ngày | Quyết định | Lý do |
| :--- | :--- | :--- |
| 2026-11-29 | Chọn mô hình dựng đảo phụ **Hybrid** (`.tscn` dựng tay + `seed` sinh tài nguyên trên marker) | Giữ được silhouette đẹp, dễ đọc trên từng đảo nhưng vẫn đa dạng tài nguyên và tái lập chính xác từ save. |
| 2026-11-29 | Chọn điều khiển PC **ưu tiên chuột kiểu Stardew Valley** (`WASD` + trỏ ô + Left-Click tool / Right-Click interact) | Thao tác nông trại và khai thác trực quan, quen thuộc với người chơi cozy farming trên PC. |
| 2026-11-29 | Dùng **headless GDScript unit test** cho logic lõi + checklist playtest thủ công | Nhẹ, không cần cài addon ngoài, đảm bảo các bất biến quan trọng (không reroll, bảo vệ người chơi, save/load). |
| 2026-11-29 | Cấu hình tile size và viewport theo **asset pack thực tế** khi nạp vào `res://assets/` | Tránh phải làm lại tileset/camera scale sau khi nạp art pack. |
| 2026-11-29 | Chốt `TILE_SIZE = 16`, viewport `480×270` (`1440×810` window override), filter `Nearest` | Dựa theo kích thước chuẩn `16×16` của bộ Sprout Lands đã nạp vào `res://assets/`. |
| 2026-11-29 | Đổi tên chính thức sang **Skyanchor Farm: Horizons!** & thay sprite nhân vật chính thành Cô gái nông dân trên mây | Tránh trùng tên game đã có; tạo bản sắc riêng phù hợp cơ chế Neo trời & khám phá chân trời. |
| 2026-11-29 | Kéo dài khung giờ trong ngày thành **06:00 → 01:00 hôm sau** & đồng bộ viền nâu ấm Sprout Lands (`#865856` / `#90625d`) | Ngày chơi dài và thư giãn hơn (19 giờ game); nhân vật & biển báo hòa màu đồng nhất với nhà và cây Sprout Lands. |
| 2026-11-29 | Đưa **đặt/tháo công trình & trang trí cơ bản** + **Mở rộng Đảo chính theo Hướng A** (sửa cầu gỗ mở Khu Vườn Đông & Khu Xưởng Tây) vào mốc **P4** | Tăng động lực khai thác tài nguyên về phát triển đảo nhà; tận dụng sẵn `IslandInstance.buildings`, `unlock_flags` và asset `wood_bridge.png` mà không làm phình scope MVP. |
| 2026-11-30 | Bổ sung trọn bộ hoàn thiện **P5 Alpha MVP**: Thời tiết ngày (Nắng/Mưa/Gió/Tuyết), Năng lượng (`100/100`, hồi `+2/giờ`), Menu tab kiểu Stardew Valley, 3 trạm chế tạo đặt/nhặt tự do, Đảo Bí Ẩn khám phá lần đầu, ngủ gật `01:00` (mất 10% xu, giữ nguyên đồ), nhạc nền `.ogg` & 18 SFX riêng | Hoàn thiện cảm giác chơi mượt mà, có chiều sâu quản lý năng lượng–khám phá và đồng nhất thẩm mỹ pixel art Sprout Lands trước khi chốt bản Alpha MVP. |

| 2026-11-30 | Thiết lập **GitHub Actions CI (`ci.yml`)** & nâng cấp `tests/test_runner.tscn` chạy đủ 10/10 test suite có Autoloads (151/151 pass), đồng thời chốt lộ trình **Post-MVP P6 → P8** trong `PLAN.md` | Đảm bảo mọi PR sau MVP đều được kiểm thử tự động trên Godot 4.7.2 và phát triển tiếp có lộ trình rõ ràng, tránh phình scope. |
| 2026-12-04 | Bổ sung **Mốc P13 (`v1.7.0`) — Hỗ trợ Di động (Android & iOS)** vào `PLAN.md` & `PROGRESS.md` | Tận dụng renderer `GL Compatibility` sẵn có để hỗ trợ điều khiển cảm ứng, Safe Area, auto-save khi vào nền và xuất bản tự động Android `.apk`/`.aab` + iOS Xcode project qua `release.yml`. |

---

## Ghi chú Playtest & Cân bằng (Playtest Log)

- `P5 Alpha MVP`: đã kiểm chứng đầy đủ vòng lặp cốt lõi (cuốc đất tự do, trồng/tưới tự động ngày mưa, khai thác tài nguyên phân bố đều trên Đảo Nhà `28×18`, 2 đảo mở rộng `26×16` và các đảo bay `26×18`/`24×16`, khám phá Đảo Bí Ẩn, ngủ gật `01:00`, lưu/tải JSON v1 và unit tests `151/151 pass`).

---

## Vấn đề tồn đọng / Blockers

- Không có blocker — **Alpha MVP (Pre-P0 → P5)** đã merge vào `main`. Bước tiếp theo sau khi merge PR CI & Docs: tách nhánh `feat/p6-1-food-energy` để bắt đầu **P6.1**.
