# SKYANCHOR FARM: HORIZONS! — GAME DESIGN DOCUMENT

> **Nông trại nhỏ giữa quần đảo trên mây**
>
> *Bản Markdown chuyển đổi từ tài liệu gốc `docs/Tiny_Island_Farm_GDD_VI.docx` để phục vụ quản lý phiên bản Git và làm nguồn sự thật (Single Source of Truth) cho lập trình viên & AI coding agents.*

| Định dạng | Nền tảng | Phiên bản | Trạng thái |
| :--- | :--- | :--- | :--- |
| 2D top-down pixel art | Godot 4.7 (`GL Compatibility`) | 1.0.1 • 29.11.2026 | GDD nền tảng (đã bổ sung quyết định kỹ thuật Pre-P0) |

Tài liệu xác định trải nghiệm chơi, luật thế giới, hệ thống nội dung và cấu trúc triển khai cho **Skyanchor Farm: Horizons!**. Lựa chọn đã thống nhất được giữ làm quy tắc nền tảng; các con số và chi tiết chưa chốt được ghi là thông số khởi điểm cần kiểm chứng qua prototype và playtest.

> **ĐỊNH HƯỚNG:** Nông trại là nhà; khinh khí cầu mở lối; mỗi ngày bầu trời mang đến một hòn đảo và một lựa chọn mới.

> **CÁCH ĐỌC:** **“Đã chốt”** chỉ lựa chọn nền tảng. **“Đề xuất”** là luật/số liệu để bắt đầu làm, cần điều chỉnh sau chơi thử.

---

## Mục lục

1. [Tổng quan dự án](#1-tổng-quan-dự-án)
2. [High concept và mục tiêu](#2-high-concept-và-mục-tiêu)
3. [Trụ cột thiết kế](#3-trụ-cột-thiết-kế)
4. [Core loop và nhịp ngày](#4-core-loop-và-nhịp-ngày)
5. [Hệ thống đảo và vòng đời](#5-hệ-thống-đảo-và-vòng-đời)
6. [Bản đồ và khinh khí cầu](#6-bản-đồ-và-khinh-khí-cầu)
7. [Gameplay trên đảo](#7-gameplay-trên-đảo)
8. [Nông trại, vật phẩm và chế tạo](#8-nông-trại-vật-phẩm-và-chế-tạo)
9. [Tài nguyên và kinh tế](#9-tài-nguyên-và-kinh-tế)
10. [Tiến trình](#10-tiến-trình)
11. [Thời gian và ngày đêm](#11-thời-gian-và-ngày-đêm)
12. [UI/UX và khả năng tiếp cận](#12-uiux-và-khả-năng-tiếp-cận)
13. [Thế giới, mỹ thuật và âm thanh](#13-thế-giới-mỹ-thuật-và-âm-thanh)
14. [Kiến trúc Godot 4.x](#14-kiến-trúc-godot-4x)
15. [Lưu và tải](#15-lưu-và-tải)
16. [Phạm vi MVP và phần loại trừ](#16-phạm-vi-mvp-và-phần-loại-trừ)
17. [Mốc phát triển và nghiệm thu](#17-mốc-phát-triển-và-nghiệm-thu)
18. [Rủi ro và hướng giảm thiểu](#18-rủi-ro-và-hướng-giảm-thiểu)
19. [Phụ lục: Thông số đề xuất & Bảng quyết định](#phụ-lục-thông-số-đề-xuất-cần-playtest)

---

## 1. Tổng quan dự án

| Thuộc tính | Mô tả |
| :--- | :--- |
| **Tên** | Skyanchor Farm: Horizons! |
| **Thể loại** | Mô phỏng nông trại, khám phá, chế tạo và quản lý tài nguyên; hướng cozy adventure. |
| **Hình ảnh** | 2D top-down pixel art; các đảo là khu vực độc lập trôi giữa tầng mây. |
| **Engine** | Godot 4.7, GDScript, scene-based, Resource-based data. |
| **Người chơi** | Một người; điều khiển trực tiếp nhân vật khi ở trên đảo. |
| **Nền tảng** | Đề xuất: PC trước; tay cầm có thể bổ sung sau khi chốt điều khiển. |
| **Đối tượng** | Người thích nông trại thư giãn, thu thập, chuyến khám phá ngắn và phát triển căn cứ. |

**Phạm vi GDD:** Tài liệu mô tả luật gameplay, vòng đời thế giới, dữ liệu lưu, kiến trúc triển khai, MVP và tiêu chí nghiệm thu. Con số chưa được người chơi chốt không được xem là cân bằng cuối.

---

## 2. High concept và mục tiêu

**Skyanchor Farm: Horizons!** là game nông trại 2D pixel art về một người sống trên đảo bay giữa tầng mây. Người chơi chăm vườn, phát triển căn cứ, quan sát bản đồ để chọn một hòn đảo phụ mới xuất hiện mỗi ngày, rồi đi bằng khinh khí cầu tự động. Trên đảo đích, người chơi trực tiếp khám phá và khai thác trước khi trở về. Đảo ghé thăm rời đi theo chu kỳ; đảo đặc biệt có thể được neo vĩnh viễn để mở rộng quần đảo riêng.

### Mục tiêu trải nghiệm
- Nông trại là nơi an toàn và tiến triển ổn định.
- Một cơ hội đảo mới xuất hiện mỗi ngày, nhưng không buộc người chơi phải đi.
- Chuyến đi có lựa chọn chuẩn bị và thời điểm, không đòi kỹ năng lái phương tiện.
- Tài nguyên mang về có công dụng cụ thể cho công cụ, nông trại và mở rộng đảo.

---

## 3. Trụ cột thiết kế

| Trụ cột | Nguyên tắc | Biểu hiện |
| :--- | :--- | :--- |
| **Nhà là nông trại** | Đảo chính là trung tâm hoạt động lặp lại. | Ruộng và căn cứ phát triển; việc chăm cây không bị chuyến đi lấn át. |
| **Khám phá có lựa chọn** | Thông tin trước chuyến đi phải đủ để cân nhắc. | Bản đồ tóm tắt sinh thái, tài nguyên dự kiến, trạng thái và hạn. |
| **Chuyến đi nhẹ nhàng** | Khinh khí cầu đảm nhiệm hành trình. | Chọn điểm đến; bay tự động; người chơi trực tiếp khám phá sau khi đáp. |
| **Thế giới lưu dấu** | Hành động làm thay đổi trạng thái đảo. | Mỏ đã khai thác, vật phẩm và công trình được lưu theo từng đảo. |

> **TIÊU CHUẨN CẢM XÚC:** Ấm áp, tò mò và có chủ đích. Thời hạn tạo nhịp nhẹ, luôn báo trước và có đường quay về an toàn.

---

## 4. Core loop và nhịp ngày

### Vòng lặp tổng thể
1. Bắt đầu ngày trên đảo chính; kiểm tra cây trồng, thời tiết và tin đảo mới.
2. Chọn ở nhà hay chuẩn bị chuyến đi; xem công cụ, thức ăn và chỗ trống trong túi.
3. Mở bản đồ, xem các đảo đang tiếp cận, chọn điểm đến phù hợp mục tiêu.
4. Khinh khí cầu tự bay; người chơi khám phá, khai thác và tìm vật phẩm trên đảo.
5. Trở về trước thời hạn; cất đồ, bán/chế tạo/nâng cấp và chăm vườn.
6. Ngủ để xử lý cây trồng, lịch đảo, sự kiện và ngày tiếp theo.

> **ĐÃ CHỐT:** Mỗi ngày có đúng một đảo phụ mới được chọn ngẫu nhiên để tiến đến khu vực đảo chính. Người chơi tự quyết định có đi thăm hay không.

### Nhịp ngày đề xuất

| Mốc đề xuất | Sự kiện | Mục đích |
| :--- | :--- | :--- |
| **06:00** | Bắt đầu ngày, cập nhật cây và thời tiết. | Mở nhịp sinh hoạt. |
| **07:00** | Rút đúng một đảo mới. | Nhất quán luật sinh đảo. |
| **08:00** | Đảo sẵn sàng tiếp cận; thông báo trên bản đồ. | Có thời gian chuẩn bị. |
| **18:00** | Nhắc đảo sắp rời nếu sắp hết chu kỳ. | Cảnh báo sớm. |
| **20:00–22:00** | Buổi tối và giờ giới hạn ngày đề xuất. | Gợi ý quay về/ngủ; tránh soft-lock. |

*Đề xuất:* Một ngày kéo dài 15–20 phút thực tế ở tốc độ mặc định. Bỏ qua chuyến đi không làm mất đảo chính hay tài nguyên đã nhận. Tải lại cùng ngày không rút đảo mới lần nữa.

---

## 5. Hệ thống đảo và vòng đời

| Nhóm | Vai trò | Vòng đời |
| :--- | :--- | :--- |
| **Đảo chính** | Nhà, ruộng, kho, xưởng, bến khí cầu. | Tồn tại liên tục; có thể mở rộng. |
| **Đảo ghé thăm** | Rừng, quặng, đất màu mỡ, đảo hoang/bí mật. | Tiến đến, mở tiếp cận, báo rời, rồi rời vùng trời. |
| **Đảo đặc biệt neo được** | Đảo có điều kiện neo, có thể thành căn cứ lâu dài. | Tuân chu kỳ ghé thăm cho đến khi kích hoạt neo hợp lệ. |
| **Đảo đã neo** | Không gian trồng trọt, xây dựng hoặc trang trí. | Vĩnh viễn; tiến trình lưu riêng. |

### Trạng thái đảo tạm

| Trạng thái | Quy tắc |
| :--- | :--- |
| `APPROACHING` | Đảo được tạo khi sang ngày; chưa thể khởi hành. |
| `ACCESSIBLE` | Trong tầm; bản đồ cho phép chọn và đi. |
| `DEPARTING` | Cảnh báo thời hạn; vẫn cho phép quay về. |
| `DEPARTED` | Sau khi người chơi rời; dữ liệu cần thiết ghi lại rồi giải phóng. |
| `ANCHORED` | Neo thành công; bỏ bộ đếm rời đi, tồn tại dài hạn. |

### Thời hạn và bảo vệ người chơi
- Đề xuất cửa sổ tiếp cận khoảng hai ngày trong game kể từ khi đảo sẵn sàng; từng đảo có thể khác sau playtest.
- Cảnh báo một ngày và khoảng hai giờ trước khi đảo rời. Luôn hiển thị chữ/biểu tượng, không chỉ dựa vào màu hoặc âm thanh.
- Nếu người chơi còn trên đảo khi hết chu kỳ, đảo chuyển sang `DEPARTING` nhưng **không bị gỡ** cho đến khi người chơi tự trở về. Không đẩy nhân vật và không xóa vật phẩm.
- Chuyến về không cần tài nguyên tiêu hao. Nếu chạm giới hạn ngày, chuyển nhân vật về bến chính an toàn.
- Tiến trình khai thác/nhặt được lưu. Đảo tạm rời đi không tái xuất thành bản sao đã reset trong cùng lịch sử.

### Sinh đảo weighted random
Mỗi ngày hệ thống chỉ rút một lần. Danh sách ứng viên được lọc theo mốc mở khóa, điều kiện tiến trình và chống lặp; sau đó chọn theo `spawn_weight`. Đảo hoang nghĩa là không có mỏ chính, không phải không có nội dung: vẫn có thể có cảnh quan, rương nhỏ, ghi chú hoặc dấu vết. Nếu tập ứng viên rỗng, dùng loại dự phòng hợp lệ để bảo đảm có đúng một đảo mới.

| Loại đảo khởi điểm | Trọng số minh họa | Nội dung |
| :--- | :---: | :--- |
| Rừng | 28 | Gỗ, hạt giống/dược liệu. |
| Đá và sắt | 28 | Đá, quặng sắt. |
| Đất màu mỡ | 15 | Đất trồng, hạt giống. |
| Đảo hoang | 12 | Khám phá, rương hoặc dấu vết. |
| Vàng | 8 | Quặng vàng hiếm. |
| Tinh thể | 5 | Tài nguyên khóa theo tiến trình. |
| Đảo đặc biệt neo được | 4 | Đảo độc nhất sau khi mở khóa. |

Trọng số là tỷ lệ tương đối trong các loại đủ điều kiện, không đảm bảo tỷ lệ chính xác sau một số ngày. Có thể dùng cơ chế chống xui có giới hạn để tránh chuỗi kết quả khóa tiến trình.

---

## 6. Bản đồ và khinh khí cầu

### Bản đồ
- Hiển thị đảo chính, đảo tạm theo trạng thái và đảo đã neo.
- Thẻ đảo có tên, loại, tài nguyên dự kiến, mức nguy hiểm nếu có, khả năng neo và thời gian còn lại.
- Đảo chưa thể đến có lý do cụ thể: đang tiến đến, đã rời vùng, thiếu cấp khinh khí cầu hoặc đang chuyển cảnh.
- Thông tin đủ để chọn có chủ đích; bí mật phụ nằm trong khám phá trực tiếp.

### Luồng di chuyển
1. Đến bến khí cầu và mở bản đồ.
2. Chọn đảo hợp lệ; xem tài nguyên, hạn và hành trang.
3. Xác nhận khởi hành; khóa điều khiển và phát hoạt ảnh cất cánh.
4. Tải khu vực đảo đích, đặt nhân vật tại điểm đáp, mở lại điều khiển.
5. Khám phá trực tiếp; trở lại bến, chọn quay về đảo chính.

> **ĐÃ CHỐT:** Người chơi chọn đảo trên bản đồ; khinh khí cầu tự động đưa người chơi đến đó. Không có điều khiển lái trực tiếp.

MVP dùng chuyển cảnh có hoạt ảnh thay vì mô phỏng hành trình. Thời lượng bay chỉ phục vụ nhịp hình ảnh; không được ăn vào thời hạn theo cách khiến lựa chọn bất công.

### Nâng cấp

| Cấp đề xuất | Khả năng | Mở khóa |
| :--- | :--- | :--- |
| **1 • Khởi đầu** | Đến đảo gần, khoang tiêu chuẩn. | Có sẵn. |
| **2 • Cải tiến** | Tăng sức chứa hoặc mở tuyến xa hơn. | Sắt, vải, tiền, xưởng. |
| **3 • Thám hiểm** | Mở đảo tinh thể/đặc biệt và tiện ích mới. | Vàng/tinh thể, mốc truyện. |

Số cấp và tên chưa chốt. Nâng cấp mở lựa chọn và tiện ích; không biến khả năng về nhà thành khoản phí lặp lại.

---

## 7. Gameplay trên đảo

### Điều khiển và tương tác
> **ĐÃ CHỐT (v1.0.1):** Trên PC MVP dùng điều khiển **ưu tiên chuột kiểu Stardew Valley**:
> - `WASD` / phím mũi tên để di chuyển 8 hướng, có va chạm ổn định.
> - Trỏ chuột trực tiếp vào ô xung quanh nhân vật (trong tầm với) kèm khung highlight ô mục tiêu.
> - **Click chuột trái:** Dùng công cụ đang chọn (cuốc đất, tưới cây, chặt cây, khai thác quặng) hoặc gieo hạt lên ô mục tiêu.
> - **Click chuột phải:** Tương tác ngữ cảnh (thu hoạch cây chín, mở bến khí cầu, mở rương, mở bàn chế tạo/lò nung, ngủ ở giường...).
> - Phím `1–9` hoặc cuộn chuột để chọn nhanh công cụ trên hotbar; phím mở túi đồ / bản đồ.

### Khám phá và khai thác
- Mỗi đảo có điểm đáp, silhouette dễ đọc, khu vực chơi giới hạn rõ ràng.
- Rương, vật thể nhặt, mỏ và đường đi phân biệt bằng hình khối/màu sắc.
- Cuốc khai thác đá/quặng; rìu chặt cây; mỗi nút có độ bền/số lượt và lưu trạng thái cạn.
- Cấp công cụ quyết định vật liệu có thể khai thác và số lần dùng. Âm thanh, hoạt ảnh, hiệu ứng hạt và phản hồi UI xác nhận mỗi lần đánh.

| Công cụ | Công dụng | MVP |
| :--- | :--- | :---: |
| Cuốc (Pickaxe) | Đá và quặng. | Có |
| Rìu (Axe) | Cây và gỗ. | Có |
| Cuốc đất (Hoe) | Xới ô đất. | Có |
| Bình tưới (Watering Can) | Tưới cây. | Có |
| Búa (Hammer) | Thu hồi/sửa công trình. | Sau MVP |

### Thất bại
MVP không cần chiến đấu hay hình phạt chết. Thử thách đến từ thời gian, độ bền công cụ, sức chứa túi và lựa chọn ưu tiên. Trở về muộn không xóa đồ hoặc phá trạng thái đảo. Địch và nguy hiểm nặng là hướng mở rộng sau khi vòng lặp chính hoạt động tốt.

---

## 8. Nông trại, vật phẩm và chế tạo

### Nông trại

| Hệ thống | Quy tắc khởi điểm |
| :--- | :--- |
| **Chu trình** | Xới đất → gieo hạt → tưới → tăng trưởng qua ngày → thu hoạch. |
| **Mùa vụ** | MVP dùng mùa trung tính; cây theo mùa để sau. |
| **Tưới** | Bỏ tưới làm cây chậm/không tiến triển, không chết ngay; cần playtest. |
| **Cây trồng** | 3–4 giống với chu kỳ và giá trị khác nhau. |
| **Trạng thái** | Mỗi ô lưu đất, hạt, giai đoạn cây, cờ đã tưới trong ngày. |
| **Mở rộng** | Mở thêm luống ở nhà; đảo neo có thể thêm đất hoặc không gian trang trí. |

Cây MVP đề xuất: củ cải chu kỳ ngắn, cà rốt, khoai tây và một cây dài ngày. Thời gian tăng trưởng, lợi nhuận và kích thước ruộng sẽ được cân bằng bằng chơi thử.

### Túi đồ, lưu trữ và chế tạo
- Đề xuất túi 20 ô, stack tối đa 99; kho đảo chính tách biệt.
- Khi túi đầy, vật phẩm không tự biến mất; cho đổi công cụ, cất bớt hoặc quay về.
- Bàn chế tạo tạo công cụ, rương và vật liệu; lò nung biến quặng thành thỏi.
- Công thức hiển thị nguyên liệu có/thiếu và xác nhận trước khi tiêu hao.
- Công trình đặt theo lưới, có xem trước và có thể tháo/dời vị trí; áp dụng cho cả đảo chính lẫn đảo neo và lưu cùng `IslandInstance.buildings`.
- **Trang trí cơ bản (MVP):** Ngoài công trình chức năng (Bàn chế tạo, Lò nung, Bàn nâng cấp, Rương kho), người chơi có thể chế tạo và đặt các món trang trí gọn nhẹ từ asset có sẵn (Hàng rào, Lối đi, Lửa trại, Nội thất gỗ cơ bản) để tự bày biện đảo chính và đảo neo.
- **Mở rộng đảo chính (Đã chốt — Hướng A):** Đảo chính khởi đầu nhỏ gọn, có 2 mảnh đất phụ kế bên nối qua **cầu gỗ gãy** (*Khu Vườn Đông* và *Khu Xưởng Tây*). Người chơi dùng gỗ, đá và xu kiếm được để tương tác sửa cầu, mở khóa thêm không gian trồng trọt, đặt xưởng và trang trí (lưu bằng `unlock_flags`).

| Công trình | Vai trò |
| :--- | :--- |
| **Bàn chế tạo** | Công cụ, rương, vật liệu cơ bản. |
| **Lò nung** | Quặng + nhiên liệu → thỏi. |
| **Bàn nâng cấp** | Công cụ/khinh khí cầu. |
| **Neo trời (Sky Anchor)** | Neo đảo đặc biệt đủ điều kiện. |

Không phải đảo nào cũng neo được; `IslandData` có cờ `can_anchor`. Điều kiện chế tạo Neo trời và giới hạn số đảo neo chưa chốt.

---

## 9. Tài nguyên và kinh tế

| Nhóm | Ví dụ | Nguồn và công dụng |
| :--- | :--- | :--- |
| **Nông sản** | Củ cải, cà rốt | Ruộng; bán, giao dịch về sau. |
| **Vật liệu cơ bản** | Gỗ, đá, sợi | Đảo phụ; công trình và công cụ. |
| **Kim loại** | Quặng sắt, thỏi, vàng | Mỏ/lò nung; nâng cấp và mở khóa. |
| **Hiếm** | Tinh thể, lõi neo, cổ vật | Đảo hiếm; neo và tiến trình. |
| **Tiền** | Xu | Bán nông sản; mua hạt giống/mở rộng. |

### Nguyên tắc cân bằng
- Mỗi tài nguyên có công dụng rõ trước khi thành hàng hóa bán.
- Vật phẩm nhiệm vụ/neo có bảo vệ khỏi bán nhầm hoặc yêu cầu xác nhận.
- Đảo hoang vẫn có giá trị khám phá; không bắt buộc mỗi chuyến đạt lợi nhuận tối đa.
- Nông trại là nguồn thưởng ổn định; chuyến đi cho phần thưởng biến thiên.
- Cân bằng bằng bảng dữ liệu trung tâm, không rải giá/công thức trong code.

Bảng giá, yields, số lần khai thác và chi phí nâng cấp chưa được chốt; cần cân bằng cùng số ô túi và nhịp ngày.

---

## 10. Tiến trình

| Giai đoạn | Trải nghiệm và mở khóa đề xuất |
| :--- | :--- |
| **Làm quen** | Hướng dẫn đảo chính, di chuyển, gieo/tưới; chuyến bay đầu. |
| **Vòng lặp đầu** | Rừng, đá-sắt, công cụ, bàn chế tạo. |
| **Tự chủ** | Lò nung, tiền, mở rộng ruộng, nâng cấp khinh khí cầu cấp 2. |
| **Mở quần đảo** | Tìm đảo đặc biệt, chế tạo Neo trời, chọn cách đầu tư đảo neo. |
| **Dài hạn** | Trang trí, đảo hiếm, truyện môi trường và nâng cấp cấp 3. |

Ba đường tiến triển song song: công cụ/hiệu suất, tiếp cận và neo đảo, không gian/tiện ích nông trại. Không bắt người chơi hoàn thành một đường trước mới được chơi hoạt động cốt lõi khác.

---

## 11. Thời gian và ngày đêm

- `TimeManager` là nguồn giờ/ngày duy nhất; UI, cây trồng và lịch đảo cùng đọc một trạng thái.
- Ngủ sớm kết thúc ngày; cập nhật cây, đảo, nhiệm vụ, lưu rồi sang ngày mới.
- Đúng một lần spawn ở ranh giới ngày; tải lại không gọi random thêm.
- Ngày/đêm đổi ánh sáng, palette, âm thanh; MVP không cần luật gameplay ban đêm riêng.
- Không dùng đồng hồ đời thực; thời hạn đảo chỉ tiến khi thời gian trong game tiến. Tạm dừng/thoát không làm đảo hết hạn.

---

## 12. UI/UX và khả năng tiếp cận

| Giao diện | Nội dung |
| :--- | :--- |
| **HUD** | Ngày/giờ, tiền, vật phẩm/hotbar, thời tiết, lời nhắc ngữ cảnh. |
| **Bản đồ** | Đảo theo trạng thái, thông tin và hạn, chọn điểm đến. |
| **Túi đồ** | Stack, chọn công cụ, kho, cảnh báo túi đầy. |
| **Nông trại** | Giai đoạn cây, đất khô/đã tưới, hành động gieo/thu hoạch. |
| **Chế tạo** | Công thức, nguyên liệu có/thiếu, đầu ra và xác nhận. |
| **Thông báo** | Đảo mới, cảnh báo rời, neo thành công, lỗi lưu; có nhật ký xem lại. |

- Không truyền thông tin thời hạn bằng màu đơn thuần; bổ sung nhãn và biểu tượng.
- Có phản hồi hình/âm cho hành động; tùy chọn giảm rung và chỉnh âm lượng riêng.
- Độ tương phản đủ giữa đất, cây, vật nhặt và nút tương tác; outline đối tượng đang chọn.
- Cho đổi phím cơ bản; thiết kế để hỗ trợ chuột, bàn phím và có thể mở rộng tay cầm.

---

## 13. Thế giới, mỹ thuật và âm thanh

### Thế giới và truyện
Quần đảo trôi giữa tầng mây nhờ các dòng khí và lõi khoáng tự nhiên. Người chơi kế thừa một nông trại nhỏ cùng bến khinh khí cầu cũ. Đảo trôi ngang vừa mang nguyên liệu, vừa lưu dấu cộng đồng từng sống trên cao. Truyện hé lộ qua thư, biển báo, vật phẩm và địa danh; không ngắt nhịp bằng tuyến nhiệm vụ dài bắt buộc.

### Mỹ thuật
- Pixel art top-down, khối hình rõ, palette ấm dịu; nền trời xanh tạo khoảng thở.
- Đảo chính có silhouette dễ nhớ: nhà, luống cây, cây cổ thụ, giếng, bến khí cầu.
- Mỗi archetype có palette/silhouette riêng để nhận ra trên bản đồ nhỏ.
- Animation ngắn cho nhân vật, cây, gió, mây, khinh khí cầu và khai thác; thống nhất pixel grid.
- UI gọn như bản đồ/sổ tay; ưu tiên đọc rõ hơn trang trí.

### Âm thanh
- Nhạc nhẹ theo khu vực, biến thể ngày/đêm.
- Gió, lá, chim, bến và đầu đốt khí cầu làm ambience.
- SFX riêng cho gieo, tưới, thu hoạch, khai thác và nhận vật phẩm.
- Cảnh báo đảo ngắn, không dồn dập; có điều chỉnh âm lượng riêng.

---

## 14. Kiến trúc Godot 4.x

*(Chi tiết kỹ thuật đầy đủ, cấu trúc thư mục, Signal contracts, Hybrid island generation và Save JSON schema xem tại [`docs/ARCHITECTURE.md`](ARCHITECTURE.md)).*

### Nguyên tắc
- Tách nội dung khỏi logic: `IslandData`, `ItemData`, `CropData`, `RecipeData` dùng `Resource`.
- Tách trạng thái lâu dài khỏi scene; scene được dựng từ `IslandInstance`.
- Autoload chỉ quản lý trạng thái/hệ thống toàn game; hành vi cục bộ nằm ở node chuyên trách.
- Dùng signal để giảm phụ thuộc gọi chéo. Mỗi đảo là khu vực riêng, không ghép toàn bộ thế giới vào một TileMap.

### Scene tree đề xuất
```text
Main (Node)
├── WorldRoot (Node2D)
│   ├── IslandContainer (Node2D)
│   │   └── CurrentIsland (Node2D)
│   │       ├── Ground (TileMapLayer)
│   │       ├── Props / Buildings / Interactables
│   │       ├── Player (CharacterBody2D)
│   │       └── Camera2D
│   └── BalloonContainer (Node2D)
└── UI (CanvasLayer)
	├── HUD / WorldMap / Inventory / Crafting
	└── Dialog / Notifications / PauseMenu
```

### Autoload managers

| Manager | Trách nhiệm | Signal tiêu biểu |
| :--- | :--- | :--- |
| `GameManager` | Scene, trạng thái phiên, khóa/mở điều khiển. | `travel_started`, `travel_completed` |
| `TimeManager` | Ngày, giờ, pause, chuyển ngày. | `day_started`, `time_changed` |
| `IslandManager` | Weighted spawn, lifecycle, kiểm tra điểm đến, neo. | `island_spawned`, `island_anchored` |
| `InventoryManager` | Túi, kho, stack, tiêu hao/tạo vật phẩm. | `inventory_changed` |
| `SaveManager` | Snapshot, đọc/ghi, version và backup. | `save_completed`, `save_failed` |
| `AudioManager` *(tùy chọn)* | Nhạc, mixer và SFX dùng chung. | `music_changed` |

### Node gameplay và dữ liệu
- `PlayerController`: input, di chuyển, animation; không quản lý ngày hay sinh đảo.
- `InteractionComponent`: chọn ô theo chuột (Stardew-style) và tìm đối tượng tương tác, hiện lời nhắc/tile cursor.
- `FarmPlot` / `Crop`: trạng thái ô đất/cây; tiến triển khi `day_started`.
- `ResourceNode`: độ bền, drop, trạng thái cạn; cập nhật `IslandInstance`.
- `BalloonDock`: mở bản đồ và xin khởi hành/về; quy tắc hết hạn ở `IslandManager`.
- `IslandScene`: dựng địa hình, vật thể và điểm xuất hiện từ `IslandData` + `IslandInstance` (mô hình **Hybrid**: `.tscn` dựng tay + `seed` sinh tài nguyên trên spawn markers).

`IslandData` là mẫu bất biến; `IslandInstance` giữ trạng thái một lần xuất hiện cụ thể. Không lưu trực tiếp node Godot; node dựng lại từ dữ liệu khi tải scene.

---

## 15. Lưu và tải

Đề xuất JSON có `schema_version` trong `user://saves/`. Save tham chiếu ID ổn định thay vì đường dẫn scene. Ghi file tạm rồi thay file chính, giữ một backup; không ghi mỗi frame.

| Khối | Dữ liệu cần giữ |
| :--- | :--- |
| `SaveMeta` | `schema_version`, `save_id`, `build`, `timestamp` trong game. |
| `WorldState` | `day`, giờ, thời tiết, `seed` và cờ mở khóa. |
| `PlayerState` | đảo hiện tại, vị trí an toàn, công cụ đang chọn. |
| `InventoryState` | túi, kho, tiền, stack theo `item_id`. |
| `IslandInstances` | `instance_id`, `data_id`, lifecycle, lịch, `seed`, mỏ, vật phẩm, cây, công trình. |
| `ProgressionState` | cấp khí cầu, công thức, mốc truyện, neo đảo. |

- Lưu sau khi sinh đảo, neo, đổi đảo, chuyển ngày và theo lệnh thủ công.
- Tải cùng ngày thì khôi phục đúng đảo; không reroll. Dùng `seed` để dựng lại bố cục khi phù hợp.
- Kiểm tra schema và ID; trường thiếu có mặc định kiểm soát.
- Nếu save lỗi, thử backup và thông báo; không âm thầm ghi đè bằng game mới.

---

## 16. Phạm vi MVP và phần loại trừ

### MVP

| Thành phần | Nội dung |
| :--- | :--- |
| **Đảo chính** | Một scene có nhà, ruộng, bến, kho, xưởng và 2 khu mở rộng bằng cách sửa cầu gỗ gãy. |
| **Đảo phụ** | Rừng, đá/sắt, hoang và một biến thể đặc biệt neo được. |
| **Spawn/lifecycle** | Một đảo mới/ngày; weighted random; cảnh báo và bảo vệ khi người chơi còn trên đảo. |
| **Di chuyển** | Bản đồ chọn, khí cầu tự động, hoạt ảnh chuyển scene. |
| **Gameplay** | Di chuyển, tương tác, chặt cây, khai thác, nhặt đồ, trở về. |
| **Nông trại** | 3–4 cây; gieo, tưới, tăng trưởng, thu hoạch. |
| **Kinh tế** | Túi, kho, tiền, cửa bán đơn giản. |
| **Chế tạo & Xây dựng** | Bàn chế tạo, lò nung, nâng cấp công cụ/khí cầu, Neo trời; đặt & tháo/dời công trình + trang trí cơ bản trên đảo chính và đảo neo. |
| **Neo đảo** | Neo một loại; ít nhất một công trình đặt được trên đảo neo. |
| **Save và UX** | Lưu/tải, HUD, bản đồ, thông báo, menu, art/audio cốt lõi. |

### Ngoài MVP
- Multiplayer, online, bảng xếp hạng.
- Lái khí cầu trực tiếp, chiến đấu/boss, phạt mất đồ.
- NPC đông, hội thoại nhánh lớn, thị trấn và questline dài.
- Mùa vụ phức tạp, chăn nuôi, câu cá, nấu ăn nhiều công thức.
- Nhiều đảo neo, cầu nối vật lý, mô phỏng quỹ đạo liên tục.
- Console/mobile trước khi xác nhận điều khiển và hiệu năng PC.

Tính năng mới chỉ vào MVP nếu làm rõ trụ cột hoặc kiểm chứng core loop; các tính năng khác nằm ở backlog sau MVP.

---

## 17. Mốc phát triển và nghiệm thu

| Mốc | Kết quả | Tiêu chí đạt |
| :--- | :--- | :--- |
| **P0 • Di chuyển** | Đảo xám/tilemap, nhân vật, tương tác. | Đi lại/va chạm ổn định; dùng công cụ cơ bản. |
| **P1 • Nông trại** | Ô đất, cây, ngày đêm. | Gieo, tưới, ngủ, tăng trưởng, thu hoạch. |
| **P2 • Đảo/bản đồ** | Weighted spawn, lifecycle và map. | Một lần chuyển ngày sinh đúng một instance; load không reroll. |
| **P3 • Chuyến đi** | Khí cầu, đảo phụ, khai thác. | Đi/về hoàn chỉnh; trạng thái mỏ được giữ. |
| **P4 • Tiến trình/save** | Chế tạo, neo, lưu/tải. | Neo vĩnh viễn sau ngày mới/load; công thức đúng. |
| **P5 • Alpha** | Art, audio, tutorial, cân bằng. | Người mới hoàn tất vòng lặp mà không cần giải thích ngoài game. |

### Tiêu chí nghiệm thu gameplay
1. Mỗi ngày hợp lệ tạo đúng một đảo; mở lại save cùng ngày không tạo đảo thứ hai.
2. Bản đồ thể hiện trạng thái và lý do từ chối điểm đến không hợp lệ.
3. Khí cầu bay tự động; người chơi điều khiển nhân vật trên đảo.
4. Đảo không xóa/đẩy nhân vật khi đang ở đó; cảnh báo và đường về rõ.
5. Đảo neo tồn tại qua ngày, chuyển scene và tải save; đảo thường không neo trái luật.
6. Cây, kho/túi, mỏ và công trình khôi phục nhất quán sau tải.
7. Người chơi mới hoàn thành vòng lặp từ xem đảo đến dùng tài nguyên nâng cấp.

---

## 18. Rủi ro và hướng giảm thiểu

| Rủi ro | Tác động | Giảm thiểu |
| :--- | :--- | :--- |
| **Thời hạn gây áp lực** | Người chơi bỏ nông trại hoặc thấy bị phạt. | Cửa sổ dài, cảnh báo, không mất đồ, không rời khi còn người chơi. |
| **Random bất lợi** | Tiến trình bị khóa hoặc chuyến đi lặp. | Loại dự phòng, lọc theo tiến trình, chống xui giới hạn. |
| **Lưu trạng thái phức tạp** | Mất tiến trình hoặc mỏ hồi sinh. | ID ổn định, save version, backup, serialize instance. |
| **Scope phình** | MVP chậm trước khi chứng minh core loop. | Giữ lát cắt nhỏ; mùa/NPC/chăn nuôi sau. |
| **Túi/kinh tế lệch** | Về quá sớm hoặc chỉ bán một món. | Playtest ô, stack, yields, công thức; hiển thị thông tin trước chuyến. |

---

## Phụ lục. Thông số đề xuất cần playtest

Các số liệu dưới đây là giả định để dựng prototype, không phải quyết định đã chốt. Mục tiêu là nhịp chơi thư giãn, chuyến đi đáng cân nhắc và kinh tế không ép tối ưu.

| Thông số | Khởi điểm | Câu hỏi test |
| :--- | :--- | :--- |
| Độ dài ngày | 15–20 phút; 06:00–22:00 | Có đủ chăm vườn và một hoạt động chính? |
| Giờ tạo đảo | 07:00; sẵn sàng 08:00 | Có đủ thời gian xem map và chuẩn bị? |
| Cửa sổ đảo | Khoảng 2 ngày game | Có đủ cơ hội mà vẫn tạo nhịp thay đổi? |
| Cảnh báo | Một ngày và hai giờ trước | Có rõ mà không phiền? |
| Đảo tạm đồng thời | Tự nhiên khoảng 2; có thể hơn nếu người chơi còn ở lại | Map có đọc được khi nhiều đảo? |
| Túi | 20 ô, stack 99 | Quyết định mang gì thú vị hay vụn vặt? |
| Độ bền mỏ | 2–5 lượt dùng ở công cụ đầu | Nhịp khai thác có thỏa mãn? |
| Neo đảo | Sau khi có sắt/vàng đầu tiên | Có tạo lựa chọn đầu tư đáng giá? |

### Bảng quyết định

| Đã chốt theo yêu cầu | Đề xuất chưa chốt |
| :--- | :--- |
| Godot 4.7; 2D top-down pixel art. | PC trước; độ dài ngày và giờ cụ thể. |
| Đảo chính có nông trại; người chơi tự điều khiển nhân vật. | Số ô túi, cây, giá, yields và công thức. |
| Điều khiển PC ưu tiên chuột kiểu Stardew Valley (`WASD` + trỏ ô + Click trái/phải). | Trọng số, thời gian tiếp cận và thời hạn. |
| Mỗi ngày đúng một đảo phụ mới được chọn ngẫu nhiên. | Số cấp khí cầu, sức chứa, tầm bay. |
| Bản đồ chọn đảo; khí cầu tự động, không lái trực tiếp. | Nguyên liệu neo, giới hạn đảo neo. |
| Đảo phụ dựng theo mô hình Hybrid (`.tscn` dựng tay + `seed` sinh tài nguyên). | Cơ chế chi tiết ở giờ giới hạn và nhịp nhắc. |
| Đảo tạm và đảo đặc biệt có thể neo vĩnh viễn. | |
| Đảo tạm không biến mất khi còn người chơi; phải cảnh báo/có cơ hội về. | |
| Mở rộng đảo chính bằng sửa cầu gỗ mở khóa khu đất phụ (Hướng A) + đặt/tháo công trình & trang trí cơ bản trong MVP. | Chi phí gỗ/đá/xu cho từng cầu mở rộng và danh sách món trang trí. |
| Thời tiết ngày (Nắng/Mưa/Gió/Tuyết; trời mưa tự tưới luống cây), Năng lượng (`100/100`, hồi `+2/giờ`), ngủ gật `01:00` mất `10%` xu (giữ nguyên vật phẩm). | Hệ thống nấu ăn/ăn nông sản hồi năng lượng (lên kế hoạch ở P6). |
| Cơ chế **Đảo Bí Ẩn** (`discovered = false` cho đảo mới đến; ẩn tên/thông tin `???` và chỉ mở khóa khi bay sang lần đầu). | Bách khoa toàn thư / Bộ sưu tập khám phá (lên kế hoạch ở P6). |
| 3 trạm chế tạo (Bàn chế tạo, Lò nung, Đe nâng cấp) là vật phẩm nhặt/đặt tự do trên đảo chính, đảo mở rộng và đảo đã Neo. | Thêm biến thể bản đồ đảo phụ & Đảo Vàng / Đảo Đất màu mỡ (P6). |

> **Kết luận thiết kế:** Skyanchor Farm: Horizons! đặt sự ổn định của đảo nhà cạnh sự thay đổi của bầu trời. Nếu MVP khiến việc xem bản đồ, chọn chuyến đi, trực tiếp khám phá rồi mang thành quả về phát triển nông trại trở nên dễ hiểu và đáng mong chờ, dự án đã chứng minh bản sắc cốt lõi.
