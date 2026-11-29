# Skyanchor Farm: Horizons!

> **Nông trại nhỏ giữa quần đảo trên mây** — 2D top-down pixel art cozy farming & sky-island exploration game built with **Godot 4.7** (`GL Compatibility`, GDScript).

## Tổng quan

Trong **Skyanchor Farm: Horizons!**, bạn sống trên một hòn đảo bay nhỏ giữa tầng mây. Mỗi ngày, bầu trời mang đến đúng một hòn đảo phụ ngẫu nhiên tiến gần lại đảo chính. Bạn chăm sóc nông trại ở nhà, quan sát bản đồ, chọn điểm đến để khinh khí cầu tự động đưa bạn sang khám phá, khai thác tài nguyên và tìm kiếm những hòn đảo đặc biệt có thể neo lại vĩnh viễn để mở rộng quần đảo của riêng mình.

## Tài liệu Dự án

- [Game Design Document (`docs/GDD.md`)](docs/GDD.md)
- [Kiến trúc Kỹ thuật (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Kế hoạch Phát triển P0 → P5 (`docs/PLAN.md`)](docs/PLAN.md)
- [Theo dõi Tiến độ (`docs/PROGRESS.md`)](docs/PROGRESS.md)
- [Quy ước Git & GitHub PR (`docs/GIT_WORKFLOW.md`)](docs/GIT_WORKFLOW.md)

## Chạy Dự án & Kiểm thử

- **Engine:** Godot 4.7 (`GL Compatibility`)
- Mở `project.godot` trong Godot Editor để chạy thử.
- Chạy unit tests headless (logic lõi):
  ```powershell
  godot --headless --path . -s res://tests/run_tests.gd
  ```

---

## Credits & Asset License

Một phần/toàn bộ tài nguyên hình ảnh, UI, font và âm thanh trong thư mục `assets/` được sử dụng từ bộ **Sprout Lands** (Basic Pack, UI Basic Pack, Sorry Pack) của tác giả **Cup Nooble**:

- **Tác giả:** Cup Nooble
- **Nguồn:** [Sprout Lands Asset Pack trên itch.io](https://cupnooble.itch.io/sprout-lands-asset-pack)

### Điều khoản sử dụng tài nguyên của Cup Nooble (Basic Pack License)
Khi dự án này được chia sẻ công khai (open-source), các tài nguyên thuộc bộ **Sprout Lands** trong `assets/` vẫn tuân theo giấy phép gốc của **Cup Nooble**:
- Chỉ được sử dụng cho các dự án **phi thương mại (non-commercial)** (nếu muốn sử dụng thương mại, cần mua phiên bản Premium hoặc liên hệ trực tiếp Cup Nooble).
- Được phép chỉnh sửa để dùng trong dự án, nhưng **không được phép phân phối lại hoặc bán lại bộ asset như một asset pack độc lập** (kể cả sau khi đã chỉnh sửa).
- **Không được phép** sử dụng các tài nguyên này cho NFT hoặc huấn luyện AI (AI training).
- Yêu cầu ghi nguồn (Credit): **Cup Nooble**.
