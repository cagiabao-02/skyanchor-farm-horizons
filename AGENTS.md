# AGENTS.md — Hướng Dẫn Làm Việc Cho AI Coding Agents

Tài liệu này là bộ quy chuẩn bắt buộc cho mọi AI coding agent (Antigravity, Claude Code, Codex, Cursor...) làm việc trên dự án **Skyanchor Farm: Horizons!**.

---

## 1. Tổng quan Dự án & Công nghệ

- **Tên dự án:** Skyanchor Farm: Horizons! (2D top-down pixel art cozy farming & sky-island exploration)
- **Engine:** **Godot 4.7** (`GL Compatibility`, GDScript)
- **Ngôn ngữ quy ước:**
  - Tài liệu (`docs/*.md`, `PROGRESS.md`, phản hồi với người dùng): **Tiếng Việt**.
  - Mã nguồn GDScript (tên file, class, biến, hàm, signal, comment kỹ thuật) và Git commit message: **Tiếng Anh**.

### Bản đồ Tài liệu (Đọc trước khi code)
1. [`docs/GDD.md`](docs/GDD.md) — Luật game, cốt lõi MVP, tiêu chí nghiệm thu, phân biệt **Đã chốt** vs **Đề xuất**.
2. [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Cấu trúc `res://`, hướng dẫn nạp asset pack, Autoloads, Signal contracts, điều khiển Stardew Valley, đảo Hybrid (`IslandData`/`IslandInstance`) và Save JSON v1.
3. [`docs/PLAN.md`](docs/PLAN.md) — Lộ trình chia lát cắt từ `Pre-P0` đến `P5`.
4. [`docs/PROGRESS.md`](docs/PROGRESS.md) — Trạng thái hiện tại, các task đã/chưa làm, decision log.
5. [`docs/GIT_WORKFLOW.md`](docs/GIT_WORKFLOW.md) — Quy ước nhánh, Conventional Commits, vệ sinh Git cho Godot 4.7 và quy trình PR.

---

## 2. Bất Biến Thiết Kế (Non-Negotiable Invariants)

**Tuyệt đối không vi phạm** các quy tắc đã chốt sau trong bất kỳ PR nào:

1. **Đúng 1 đảo phụ mới mỗi ngày:** `IslandManager` chỉ rút đúng 1 đảo phụ/ngày (mặc định 07:00). Tải lại save trong cùng ngày (`world.day <= world.last_spawned_day`) **không bao giờ reroll** ra đảo khác.
2. **Khinh khí cầu bay tự động:** Chọn đảo trên bản đồ → chuyển cảnh có hoạt ảnh → người chơi trực tiếp điều khiển nhân vật trên đảo. **Không làm cơ chế lái khí cầu thủ công.**
3. **Bảo vệ người chơi khỏi soft-lock / mất đồ:**
   - Khi đảo tạm hết hạn mà người chơi còn trên đảo, đảo chuyển `DEPARTING` nhưng **không bị gỡ/đẩy người chơi** cho đến khi người chơi tự về.
   - Chuyến về đảo chính luôn miễn phí. Chạm giới hạn ngày (22:00) đưa nhân vật về bến chính an toàn, không xóa vật phẩm.
   - Túi đầy không làm biến mất vật phẩm vừa thu hoạch/khai thác.
4. **Tách dữ liệu tĩnh khỏi trạng thái động:**
   - `IslandData`, `ItemData`, `CropData`, `RecipeData` là `Resource` bất biến (`.tres` trong `res://data/`).
   - `IslandInstance` lưu trạng thái riêng của từng lần đảo xuất hiện (`seed`, `state`, `node_states`, `farm_plots`, `buildings`). Không serialize trực tiếp node Godot.
5. **Đảo phụ Hybrid:** Mỗi loại đảo dùng scene dựng tay (`.tscn`) + `RandomNumberGenerator` khởi tạo từ `IslandInstance.seed` để sinh tài nguyên trên `Marker2D`, sau đó áp đè `node_states` đã lưu.
6. **Điều khiển PC kiểu Stardew Valley:** `WASD` di chuyển 8 hướng; trỏ chuột vào ô quanh nhân vật (`TileCursor`); **Click chuột trái** dùng công cụ / gieo hạt; **Click chuột phải** (và `E` dự phòng) tương tác ngữ cảnh.
7. **Không rải số cân bằng trong code:** Giá bán, số ngày lớn, độ bền mỏ, công thức, trọng số spawn phải nằm trong file `Resource` (`res://data/`), không hardcode rải rác trong script.
8. **Không vượt phạm vi MVP:** Không tự ý thêm multiplayer, chiến đấu/HP/chết, NPC đông, mùa vụ phức tạp, chăn nuôi hay câu cá khi đang làm `P0 → P5`.

---

## 3. Quy Chuẩn GDScript & Godot 4.7

- **Static Typing bắt buộc:** Khai báo rõ kiểu cho biến, tham số và giá trị trả về (`var speed: float = 90.0`, `func can_travel(id: String) -> Dictionary:`). Dùng `:=` khi kiểu rõ ràng.
- **Dùng `TileMapLayer`:** Godot 4.7 đã bỏ/deprecated `TileMap` cũ — luôn dùng `TileMapLayer`.
- **Quy ước đặt tên:**
  - File & thư mục: `snake_case` (`player_controller.gd`, `home_island.tscn`).
  - `class_name` & tên Node trong Scene Tree: `PascalCase` (`PlayerController`, `BalloonDock`, `GroundLayer`).
  - Biến, hàm, signal: `snake_case` (`day_started`, `select_hotbar_slot`).
  - Hằng số & giá trị enum: `UPPER_SNAKE_CASE` (`TILE_SIZE`, `IslandState.ANCHORED`).
- **Giảm phụ thuộc (Decoupling):**
  - Giao tiếp giữa các hệ thống qua **Signals** (xem bảng Signal trong `docs/ARCHITECTURE.md`).
  - Tránh `get_node("../../../...")`. Dùng `@export` để gắn tham chiếu node hoặc dùng Autoload theo đúng trách nhiệm.
- **Kích thước ô lưới & Asset:**
  - Luôn đọc kích thước ô từ `GridConstants.TILE_SIZE` thay vì hardcode `16` hoặc `32`.
  - Khi người dùng thêm asset pack vào `res://assets/`, kiểm tra kích thước thực tế trước khi cấu hình `TileSet` và viewport.
  - **Quy chuẩn vẽ Pixel Art đồng bộ Sprout Lands (Colored Soft-Outline):** Khi vẽ thêm sprite mới, **không dùng viền đen và không ép chung 1 màu viền cho mọi chất liệu** — bắt buộc dùng viền dịu cùng tông với màu chính của vật thể (đá: xám-xanh `#6b7470`, gỗ/rương: nâu ấm `#90625d`, cây/lá: xanh lá dịu `#5b7a62`, tinh thể tím: `#685d9e`, nhân vật: `#865856`) theo Mục 2.1 của `docs/ARCHITECTURE.md`.
- **Save/Load an toàn:**
  - Save JSON tham chiếu `item_id` / `data_id` ổn định, **không lưu đường dẫn `res://...` trực tiếp** làm khóa định danh.
  - Ghi atomic (`.tmp` → validate → xoay `.bak` → rename `.json`). Không âm thầm ghi đè save lỗi bằng game mới.

---

## 4. Quy Trình Làm Việc Của Agent

Khi nhận một task mới, thực hiện đúng trình tự sau:

1. **Đọc ngữ cảnh:** Kiểm tra `docs/PLAN.md` và `docs/PROGRESS.md` để nắm rõ task hiện tại và các phần đã hoàn thành.
2. **Tạo nhánh đúng chuẩn:** Không code trực tiếp trên `main`. Tách nhánh `feat/...`, `fix/...`, `chore/...` hoặc `docs/...` theo `docs/GIT_WORKFLOW.md`.
3. **Triển khai lát cắt nhỏ gọn:** Chỉ sửa đúng phạm vi task đang làm; không tự ý refactor ngoài phạm vi nếu không cần thiết.
4. **Kiểm thử bắt buộc trước khi báo xong:**
   - Chạy bộ unit tests đầy đủ có Autoloads (`10/10` suite, chạy cả trên GitHub Actions CI):
     ```powershell
     godot --headless --path . res://tests/test_runner.tscn
     ```
   - Kiểm tra boot scene chính không có lỗi script/parse:
     ```powershell
     godot --headless --path . --quit-after 3
     ```
   - Với các thay đổi logic lõi (`TimeManager`, `IslandManager`, `InventoryManager`, `SaveManager`), luôn bổ sung hoặc cập nhật unit test tương ứng.
   - Nếu không chạy được Godot CLI trong môi trường hiện tại, phải nêu rõ trong báo cáo và cung cấp checklist playtest thủ công ngắn gọn để người dùng kiểm chứng trong Godot Editor.
5. **Cập nhật tiến độ & vệ sinh Git:**
   - Đánh dấu `[x]` và cập nhật bảng tổng quan trong `docs/PROGRESS.md`.
   - Kiểm tra `git status`: đảm bảo không commit `.godot/`, có commit file `.uid`/`.import` hợp lệ.
   - Commit theo **Conventional Commits tiếng Anh** (`feat(scope): ...`).
