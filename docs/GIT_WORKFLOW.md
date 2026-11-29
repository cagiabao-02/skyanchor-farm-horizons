# Quy Ước Git, Commit, Push & GitHub PR — Skyanchor Farm: Horizons!

Tài liệu này quy định quy trình làm việc với Git và GitHub để giữ lịch sử repo sạch, dễ rollback và tránh xung đột file scene/resource trên **Godot 4.7**.

---

## 1. Chiến lược Nhánh (Branching Strategy)

Dự án dùng mô hình **Trunk-Based nhẹ (`main` + feature branches)**:

- **`main`**: Nhánh chính luôn ở trạng thái **chạy được, không lỗi parse/runtime**, toàn bộ headless tests đều pass. **Không push trực tiếp lên `main`** (trừ commit khởi tạo repo ban đầu).
- **Nhánh tính năng / sửa lỗi**: Luôn tách từ `main` mới nhất theo định dạng `<type>/<milestone-hoặc-ngữ-cảnh>-<mô-tả-ngắn>` (chữ thường, dùng dấu gạch nối `-`):

| Tiền tố | Mục đích | Ví dụ |
| :--- | :--- | :--- |
| `feat/` | Tính năng mới theo `docs/PLAN.md` | `feat/p0-player-movement`, `feat/p2-island-manager` |
| `fix/` | Sửa lỗi gameplay, UI hoặc save | `fix/p2-prevent-island-reroll` |
| `docs/` | Cập nhật tài liệu, GDD, tiến độ | `docs/update-architecture-assets` |
| `refactor/` | Tái cấu trúc code không đổi hành vi | `refactor/tile-targeter-cleanup` |
| `chore/` | Cấu hình `project.godot`, asset, test runner | `chore/pre-p0-setup-structure` |
| `test/` | Bổ sung/sửa unit tests headless | `test/save-manager-backup-recovery` |

---

## 2. Quy Ước Commit (Conventional Commits — Tiếng Anh)

Mọi commit message viết bằng **tiếng Anh** theo chuẩn Conventional Commits:

```text
<type>(<scope>): <short imperative summary>
```

### Các `type` hợp lệ
- `feat`: Thêm tính năng gameplay, scene, UI, resource mới.
- `fix`: Sửa lỗi.
- `refactor`: Cải thiện cấu trúc code, không đổi hành vi bên ngoài.
- `test`: Thêm hoặc sửa headless unit tests.
- `docs`: Sửa tài liệu (`docs/`, `AGENTS.md`, `CLAUDE.md`, `README.md`).
- `chore`: Cấu hình project, asset import, `.gitignore`, tooling.
- `style`: Định dạng code, không đổi logic.

### Các `scope` thường dùng
`setup`, `player`, `farming`, `time`, `islands`, `balloon`, `inventory`, `crafting`, `save`, `ui`, `audio`, `assets`, `docs`, `tests`

### Ví dụ chuẩn
- `feat(player): add 8-direction movement and Stardew-style tile cursor`
- `feat(farming): implement daily crop growth on day_started signal`
- `fix(islands): keep departing island alive while player is on it`
- `test(save): verify JSON v1 round-trip and backup fallback`
- `docs(progress): mark P1 farming tasks complete`

### Quy tắc viết commit
- Dùng động từ nguyên mẫu (imperative mood): `add`, `fix`, `implement`, `remove` (không dùng `added`, `fixed`).
- Dòng tiêu đề tối đa **72 ký tự**, không có dấu chấm cuối dòng.
- Mỗi commit chỉ giải quyết **một thay đổi trọn vẹn (atomic)** — tránh gộp thay đổi asset khổng lồ chung với sửa logic lõi nếu có thể tách.

---

## 3. Vệ sinh Git đặc thù cho Godot 4.7

| File / Thư mục | Commit vào Git? | Lý do |
| :--- | :---: | :--- |
| `.godot/` | **KHÔNG** | Cache cục bộ của Godot Editor; đã nằm trong `.gitignore`. |
| `*.uid` | **CÓ** | Godot 4.4+/4.7 dùng file `.uid` để giữ tham chiếu bền vững cho script/resource; thiếu `.uid` dễ gây lỗi tham chiếu khi pull nhánh khác. |
| `*.import` | **CÓ** | Lưu cấu hình import pixel art (ví dụ `filter=Nearest`, `compress/mode`); cần đồng bộ giữa các máy. |
| `user://saves/` | **KHÔNG** | Nằm ngoài thư mục repo; không copy file save cá nhân vào repo. |
| `*.tmp`, `*.bak` | **KHÔNG** | File tạm khi chạy test hoặc lưu save. |

> **Tránh xung đột file `.tscn` / `.tres`:** Giữ mỗi PR nhỏ gọn theo từng task trong `docs/PLAN.md`. Không mở và lưu lại các scene không liên quan trước khi commit.

---

## 4. Quy Trình Trước Khi Commit & Push

1. **Kiểm tra trạng thái file:**
   ```powershell
   git status
   git diff --stat
   ```
   Đảm bảo không lọt file rác, file `.godot/`, hay thay đổi ngoài phạm vi task.
2. **Chạy Headless Unit Tests** (từ mốc Pre-P0 trở đi):
   ```powershell
   godot --headless --path . -s res://tests/run_tests.gd
   ```
3. **Kiểm tra trong Godot Editor (nếu có đổi scene/UI):** Mở scene liên quan, chạy thử không có lỗi đỏ ở tab Debugger/Output.
4. **Cập nhật `docs/PROGRESS.md`:** Đánh dấu hoàn thành `[x]` cho đầu việc tương ứng trong cùng nhánh.
5. **Commit & Push lên nhánh feature:**
   ```powershell
   git push -u origin <branch-name>
   ```
   - **Tuyệt đối không** dùng `git push --force` lên `main`.
   - Chỉ dùng `git push --force-with-lease` trên nhánh feature cá nhân khi vừa rebase từ `main`.

---

## 5. Quy Trình Mở & Merge Pull Request (GitHub)

1. **Phạm vi PR:** 1 PR tương ứng với **1 đầu việc** (ví dụ `P1.3`) hoặc 1 nhóm nhỏ liên quan chặt trong `docs/PLAN.md`.
2. **Tiêu đề PR:** Dùng cùng chuẩn Conventional Commits như commit chính (ví dụ: `feat(islands): implement weighted random spawn and lifecycle`).
3. **Nội dung PR:** Điền đầy đủ theo mẫu `.github/pull_request_template.md`:
   - Tóm tắt ngắn gọn thay đổi và liên kết mã task (`P2.2`).
   - Kết quả chạy headless tests và các bước đã playtest thủ công.
   - Ảnh chụp màn hình / clip ngắn nếu có thay đổi UI hoặc gameplay trực quan.
4. **Merge PR:**
   - Ưu tiên **Squash and Merge** vào `main` để mỗi PR tương ứng đúng 1 commit sạch trên `main`.
   - Xóa nhánh feature trên remote sau khi merge xong.
   - Kéo `main` mới nhất về máy trước khi tách nhánh cho task tiếp theo:
     ```powershell
     git checkout main
     git pull origin main
     ```
