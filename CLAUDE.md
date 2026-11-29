# CLAUDE.md

File này là điểm vào nhanh cho Claude Code khi làm việc trên **Skyanchor Farm: Horizons!** (Godot 4.7, GDScript, 2D top-down pixel art).

## Đọc bắt buộc trước khi thực hiện thay đổi
Toàn bộ quy chuẩn kỹ thuật, bất biến thiết kế và quy trình làm việc được tập trung tại **[`AGENTS.md`](AGENTS.md)** (nguồn quy chuẩn chung để tránh lệch tài liệu).

Các tài liệu cốt lõi trong `docs/`:
- [`docs/GDD.md`](docs/GDD.md) — Luật game, MVP và tiêu chí nghiệm thu.
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Cấu trúc `res://`, hướng dẫn nạp `res://assets/`, Autoload/Signal contracts, điều khiển Stardew Valley, đảo Hybrid và Save JSON v1.
- [`docs/PLAN.md`](docs/PLAN.md) — Kế hoạch chia task `Pre-P0 → P5`.
- [`docs/PROGRESS.md`](docs/PROGRESS.md) — Tiến độ hiện tại & Decision Log (cập nhật trong cùng PR khi xong task).
- [`docs/GIT_WORKFLOW.md`](docs/GIT_WORKFLOW.md) — Quy ước nhánh, Conventional Commits tiếng Anh, vệ sinh file `.uid`/`.import` và quy trình PR.

## Tóm tắt nhanh các quy tắc tối quan trọng
- **Ngôn ngữ:** Phản hồi & tài liệu bằng **tiếng Việt**; code GDScript, identifier, comment kỹ thuật và commit message bằng **tiếng Anh**.
- **Godot 4.7:** Bắt buộc static typing, dùng `TileMapLayer` (không dùng `TileMap`), đọc `GridConstants.TILE_SIZE` thay vì hardcode, mọi số cân bằng đặt trong `Resource` (`res://data/`).
- **Bất biến GDD:** Đúng 1 đảo phụ/ngày; tải save cùng ngày không reroll; khí cầu tự động (không lái tay); không gỡ đảo/xóa đồ khi người chơi còn trên đảo; điều khiển chuột kiểu Stardew Valley (`WASD` + trỏ ô + Left-Click tool / Right-Click interact).
- **Kiểm thử headless:**
  ```powershell
  godot --headless --path . -s res://tests/run_tests.gd
  ```
- **Git & PR:** Không push thẳng `main`; commit `.uid` và `.import`, không commit `.godot/`; điền mẫu `.github/pull_request_template.md` khi mở PR.
