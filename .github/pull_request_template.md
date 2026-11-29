## Tóm tắt thay đổi
<!-- Mô tả ngắn gọn PR này giải quyết việc gì và tại sao -->

- **Mốc / Task trong `docs/PLAN.md`:** <!-- ví dụ: P1.3 - Hệ thống Ruộng (FarmPlot & Crop) -->

## Loại thay đổi
- [ ] `feat` — Tính năng mới
- [ ] `fix` — Sửa lỗi
- [ ] `refactor` — Tái cấu trúc code
- [ ] `test` — Bổ sung / cập nhật unit tests
- [ ] `docs` — Cập nhật tài liệu
- [ ] `chore` — Cấu hình / Assets / Tooling

## Kiểm thử & Xác minh
### Headless Unit Tests
- [ ] Đã chạy `godot --headless --path . -s res://tests/run_tests.gd` — Pass
- [ ] Không áp dụng (chỉ thay đổi tài liệu / assets)

### Playtest thủ công trong Godot 4.7
<!-- Liệt kê các kịch bản đã chạy thử trong Godot Editor -->
- [ ] Đã chạy thử scene liên quan, không có lỗi/cảnh báo đỏ trong Output/Debugger

## Checklist Godot & Tài liệu
- [ ] Đã tuân thủ quy chuẩn GDScript (static typing, `TileMapLayer`, không hardcode số cân bằng)
- [ ] Đã giữ đúng các bất biến GDD (1 đảo/ngày, không reroll, không xóa đồ khi hết hạn...)
- [ ] Đã kiểm tra `git status`: không commit `.godot/`, có commit file `.uid`/`.import` cần thiết
- [ ] Đã cập nhật trạng thái trong `docs/PROGRESS.md`
