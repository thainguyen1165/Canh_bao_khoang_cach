# Mô phỏng cảnh báo khoảng cách theo vận tốc

Dự án dùng Verilog để quyết định LED, còi và tín hiệu phanh từ khoảng cách **mét** và vận tốc **km/h**. Giao diện web chạy qua Python; giao diện SwiftUI dành cho macOS.

## Quy tắc

| Vận tốc v (km/h) | LED xanh | LED vàng | LED đỏ + còi | Phanh tự động |
|---|---|---|---|---|
| 0 ≤ v < 80 | d ≥ 35 m | 20 < d < 35 m | d ≤ 20 m | d < 10 m |
| 80 ≤ v < 100 | d ≥ 55 m | 40 < d < 55 m | d ≤ 40 m | d < 30 m |
| 100 ≤ v ≤ 300 | d ≥ 75 m | 45 ≤ d < 75 m | d < 45 m | d < 35 m |

Khi phanh, LED đỏ và còi vẫn bật. Đúng 10/30/35 m chưa phanh.
Ví dụ: 60 km/h, 20 m → đỏ + còi; 9 m → phanh.
80 km/h, 40 m → đỏ + còi; 29 m → phanh.
100 km/h, 45 m → vàng; 44 m → đỏ + còi; 34 m → phanh.
Dải dưới 80 km/h, kể cả 0, dùng cùng ngưỡng đã thống nhất, không có ngoại lệ xe đứng yên.

Khoảng cách nhập là số nguyên 0–400 m; vận tốc là số nguyên 0–300 km/h.
Mất dữ liệu hoặc dữ liệu ngoài dải: `level=3`, `valid=0`, vàng + đỏ, còi và phanh tắt. Đây là quy ước mô phỏng, không phải chiến lược xử lý lỗi của xe thật.

## Chạy giao diện

Cần Python 3.9+ và Icarus Verilog, với `iverilog` và `vvp` trong PATH.

```powershell
py run.py
```

Trên macOS dùng `python3 run.py`. Giao diện có khoảng cách, vận tốc hiện tại, ngưỡng đang áp dụng, LED, còi và phanh. Chọn **Bật âm thanh còi** để nghe còi trên trình duyệt; chọn **Giả lập mất dữ liệu** để thử trạng thái lỗi. Ctrl+C dừng máy chủ.

Giao diện SwiftUI: `make gui` trên macOS 14+ có Xcode Command Line Tools. Giao diện này hiển thị tín hiệu còi; âm thanh trình duyệt chỉ có ở giao diện web.

## Kiểm thử

```powershell
py run.py --test
py run.py --test --clock 50
py sim/test_dashboard.py
node sim/test_ui.cjs
```

Hoặc `make sim`, `make sim CLK_MHZ=50`.
Testbench có 87 trường hợp: mốc an toàn/đỏ/phanh và hai phía của mốc, chuyển dải vận tốc 79/80 và 99/100, giữ kết quả giữa các mẫu, mất dữ liệu, dữ liệu ngoài dải, phục hồi và reset khi phanh.
Dạng sóng mới ghi vào `build/obstacle_warning.vcd`.
Các tệp trong `ket-qua/` là kết quả cũ của phiên bản HC-SR04 theo cm, không xác nhận phiên bản theo vận tốc này.

## Giao diện RTL

Module `obstacle_warning` nhận:

- `clk`, reset đồng bộ mức cao `rst`.
- `distance_m[15:0]`, `speed_kmh[15:0]`: mét và km/h nguyên.
- `sample_ready`: chốt một mẫu tại cạnh lên clock.
- `sample_valid`: cả khoảng cách và vận tốc của mẫu hợp lệ.

Ngõ ra `level[1:0]`: 0 an toàn, 1 cảnh báo, 2 nguy hiểm, 3 lỗi; `valid`, ba LED, `buzzer`, `brake` (mức cao tích cực).
`result_ready` phản ánh mẫu được chốt, trễ một cạnh clock. Phát `sample_ready` một chu kỳ để có xung kết quả một chu kỳ. Giữ kết quả đến mẫu tiếp theo hoặc reset; bên cấp dữ liệu phải gửi mẫu không hợp lệ khi mất dữ liệu, module không có bộ phát hiện mẫu cũ.
`CLK_MHZ` được giữ để tương thích cấu hình kiểm thử; logic quyết định không dùng bộ đếm thời gian.

Phiên bản này thay giao diện `echo/trig` bằng đầu vào khoảng cách và vận tốc trực tiếp, không còn mô phỏng đo HC-SR04. Mọi bộ tích hợp dùng cổng cũ cần cập nhật. Cảm biến và bộ nhận dữ liệu thực tế nằm ngoài phạm vi thay đổi.

**Phanh chỉ là tín hiệu mô phỏng**, không kết nối hoặc điều khiển phanh xe thật. Chưa có mô hình giảm tốc, cơ cấu chấp hành hay kiểm chứng cho vận hành thực tế.
