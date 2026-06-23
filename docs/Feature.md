# Đặc Tả Chức Năng & Hiện Thực (Feature.md)

Tài liệu này đặc tả toàn bộ các tính năng hiện tại của ứng dụng **X-Aesthetic** và giải thích chi tiết cách thức hiện thực (implementation) dưới tầng mã nguồn Dart/Flutter.

---

## 1. Giao Diện Kính Ngắm Camera Kiểu Xiaomi (Xiaomi Camera UI)

Ứng dụng hiện thực giao diện điều khiển chụp ảnh cao cấp lấy cảm hứng từ dòng điện thoại Xiaomi để tạo trải nghiệm chuyên nghiệp cho người dùng.

### Kính ngắm tùy biến tỉ lệ khung hình (Aspect Ratio Viewfinder)
*   **Chức năng**: Hỗ trợ 4 tỷ lệ khung hình: `1:1` (Square), `3:4`, `9:16`, và `Full`. Khi chuyển đổi, vùng hiển thị preview camera sẽ tự động thay đổi kích thước mượt mà để khớp chính xác mà không làm biến dạng tỷ lệ khung hình thật.
*   **Cách hiện thực**: Định nghĩa tại `_XiaomiCameraViewport` trong [camera_screen.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/presentation/camera/camera_screen.dart). Hệ thống tính toán kích thước khả dụng trong `LayoutBuilder` và áp dụng công thức tỉ lệ để điều chỉnh kích thước viewport phù hợp, che phủ các phần thừa bằng dải viền đen điện ảnh.

### Bảng cài đặt thả xuống (Top Controls & Dropdown Settings)
*   **Chức năng**:
    *   **Thanh điều khiển nhanh**: Bật/tắt đèn Flash, mở bảng cài đặt nâng cao.
    *   **Bảng cài đặt nâng cao**: Cho phép tùy chọn tỉ lệ ảnh, hẹn giờ chụp (Timer), chọn chế độ chụp HDR, bật/tắt các đường lưới bổ trợ (`Lưới bố cục`, `Đường chân trời`, `Viền chủ thể`), và chuyển đổi nhanh tông màu sáng/tối.
*   **Cách hiện thực**: Bảng cài đặt sử dụng widget `_XiaomiSettingsPanel` kết hợp hiệu ứng `AnimatedSize` để đóng/mở mượt mà, tránh lỗi xung đột ràng buộc kích thước (`unbounded constraints`).

### Điều chỉnh bù sáng (EV Controller) & Lấy nét chạm (Tap to Focus)
*   **Chức năng**:
    *   **EV Thường**: Người dùng nhấn vào nút EV trên kính ngắm để hiển thị một thước đo cuộn ngang (EV dial/ruler). Vuốt ngang thước đo này để bù hoặc giảm sáng (từ -2.0 đến +2.0). Nút reset nhanh cho phép đưa EV về 0.0.
    *   **Lấy nét chạm**: Khi chạm tay lên kính ngắm, một khung lấy nét màu vàng (`_XiaomiFocusBox`) xuất hiện tại điểm chạm trong 1.8 giây để phản hồi thị giác và thiết lập điểm đo sáng (metering point). Việc điều chỉnh bù sáng vẫn được thực hiện qua EV dial hoặc bảng thông số Pro Mode để giữ giao diện tối giản.
*   **Cách hiện thực**: Thước cuộn EV được hiện thực qua `_XiaomiEvDial` sử dụng `NotificationListener<ScrollNotification>` để lắng nghe vị trí vuốt và cập nhật giá trị bù sáng vào `CameraController`. Hàm chạm lấy nét được điều hướng bởi `_handleViewfinderTap` gọi trực tiếp API `setFocusPoint` và `setExposurePoint` của camera.

### Phân chế độ chụp: Chuyên nghiệp (Pro Mode) & Nghiệp dư (Amateur Mode)
*   **Chức năng**: Thanh cuộn chế độ chụp nằm sát nút chụp ảnh giúp chuyển đổi giữa:
    *   **Nghiệp dư**: Chụp tự động hoàn toàn.
    *   **Chuyên nghiệp (Pro)**: Mở thêm các thông số thủ công: Tốc độ màn trập (Shutter Speed), Cân bằng trắng (WB), ISO, và Lấy nét tay (Focus).
*   **Cách hiện thực**: 
    *   **Giả lập Kính ngắm (Preview Simulation)**: Để người dùng thấy trực quan thay đổi thông số trước khi bấm chụp, ứng dụng bọc preview camera trong `_CameraPreviewCover`. Lớp này sử dụng bộ lọc `ColorFiltered` với ma trận chuyển đổi kênh màu để mô phỏng Cân bằng trắng (WB) & ISO/Shutter Speed, kết hợp mặt nạ mờ `ShaderMask` + `ImageFiltered` để giả lập lấy nét tay (Focus Blur) thời gian thực.
    *   **Áp dụng phần cứng thật**: Khi người dùng nhấn nút chụp trên Android, hệ thống gọi Method Channel `ProCameraBridge` để điều khiển trực tiếp các API Camera2/CameraX, ghi các thông số phơi sáng và lấy nét thực tế lên cảm biến của điện thoại.

---

## 2. Bộ Xử Lý Ảnh Đa Chế Độ (Image Processing Pipeline)

Bộ xử lý ảnh hoạt động bất đồng bộ ở lớp dịch vụ camera giúp tối ưu hóa ảnh chụp trước khi chuyển qua màn hình đánh giá.

### Xử lý HDR phần cứng & phần mềm
*   **Chức năng**: Nâng cao dải tương phản động (HDR) khi chụp trong bối cảnh chênh sáng mạnh.
*   **Cách hiện thực**:
    *   **Hardware HDR**: Thông qua [hardware_hdr_camera_bridge.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/services/camera/hardware_hdr_camera_bridge.dart) gọi method channel kích hoạt chế độ phơi sáng HDR gốc của thiết bị trên Android.
    *   **Software HDR**: Nếu thiết bị không hỗ trợ phần cứng hoặc xảy ra lỗi (như trả về ảnh đen do 3A chưa hội tụ), ứng dụng gọi [software_hdr_processor.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/services/camera/software_hdr_processor.dart). Thuật toán này chạy trong một background isolate để thực hiện:
        1.  Nâng vùng tối thông minh (Shadow Lift) và Nén vùng sáng quá gắt (Highlight Compression).
        2.  Áp dụng đường cong tương phản cục bộ (S-Curve) trên mỗi kênh màu.
        3.  Tăng cường độ rực rỡ màu sắc thông minh (Smart Vibrance) dựa trên độ bão hòa gốc.
        4.  Áp dụng bộ lọc tích chập (Convolution Sharpening Kernel) để tăng độ sắc nét chi tiết của các cạnh.

### Cắt ảnh theo tỉ lệ (Crop Aspect Ratio)
*   **Chức năng**: Đảm bảo tệp tin ảnh chụp lưu vào thư viện khớp chính xác với tỷ lệ khung hình người dùng đã chọn trên kính ngắm.
*   **Cách hiện thực**: Sử dụng hàm `compute` gọi `_cropInIsolate` trong [aspect_ratio_processor.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/services/camera/aspect_ratio_processor.dart). Thuật toán giải mã bytes ảnh, xoay ảnh theo đúng chiều xoay phần cứng (`bakeOrientation`), cắt xén pixel theo tỷ lệ mục tiêu (`3:4`, `9:16`, `1:1`) tính từ tâm ảnh, rồi mã hóa lại thành tệp JPG để tránh nghẽn luồng UI chính.

---

## 3. Đánh Giá Ảnh Sau Chụp (Post-Capture Photo Evaluation & Coaching)

Sau khi chụp, ảnh được phân tích dựa trên **4 tiêu chí**: `Ánh sáng`, `Bố cục`, `Chủ thể`, và `Hậu cảnh` trong màn hình [photo_review_screen.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/presentation/photo_review/photo_review_screen.dart).

### Đánh giá qua Gemini API (Mặc định khi có mạng)
*   **Cách hiện thực**: Nằm trong [gemini_photo_evaluator.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/services/analysis/gemini_photo_evaluator.dart).
    *   **Payload gửi đi**: Ảnh mã hóa Base64 kết hợp với các siêu dữ liệu camera (góc nghiêng điện thoại, EV, WB, Focus, Shutter Speed, ISO) và bối cảnh được yêu cầu.
    *   **Hành vi đánh giá Pro Mode**: Nếu phát hiện ảnh chụp bằng chế độ chuyên nghiệp với các thông số thủ công chưa chuẩn (ví dụ: ISO quá cao gây nhiễu, shutter speed quá chậm gây nhòe), Gemini sẽ phân tích và đưa ra chỉ dẫn cụ thể trong danh sách suggestions để người dùng rút kinh nghiệm (ví dụ: *"Hạ ISO xuống dưới 400"*).
    *   **Dự phòng lỗi (Fallback Model Chain)**: Nếu API trả về lỗi quá tải (503 hoặc 429), trình đánh giá tự động thử lại luân phiên qua chuỗi model: `gemini-2.5-flash` → `gemini-3.5-flash` → `gemini-2.5-flash-lite` → `gemini-3.1-flash-lite`.

### Đánh giá cục bộ (Local Evaluator Fallback - Khi ngoại tuyến hoặc lỗi API)
*   **Cách hiện thực**: Khi mất kết nối mạng hoặc toàn bộ API Gemini gặp lỗi, ứng dụng tự động chuyển sang [rule_based_photo_evaluator.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/services/analysis/rule_based_photo_evaluator.dart).
    *   **Chấm điểm toán học (Rule-Based)**: Trích xuất độ sáng trung bình (mean luminance), độ tương phản (standard deviation of grayscale pixels), độ bão hòa màu trung bình, và góc lệch đường chân trời để tự động chấm điểm cho 4 tiêu chí cốt lõi.
    *   **Phân loại bối cảnh offline**: Sử dụng `LocalAiEngine` để chạy mô hình mạng `ResNet18 Places365` trên thư viện ONNX Runtime (`models/resnet18_places365.onnx`) để phân loại bối cảnh của ảnh (như phong cảnh, đường phố, kiến trúc...).
    *   **Lời khuyên offline qua Gemma-3**: Gọi mô hình ngôn ngữ Gemma-3 (dưới dạng GGUF thông qua llama.cpp trên CPU) để sinh lời khuyên nhiếp ảnh ngắn gọn bằng tiếng Việt dựa vào các chỉ số độ sáng, tiêu cự và góc nghiêng của ảnh.
    *   *Tính năng an toàn*: Bộ nạp mô hình Gemma-3 được bảo vệ chặt chẽ. Nếu thiếu thư viện FFI chia sẻ hoặc file mô hình không tồn tại, trình nạp sẽ ghi log cảnh báo và trả về lời khuyên trống thay vì gây crash ứng dụng.

---

## 4. Thư Viện Lưu Trữ Nội Bộ Ứng Dụng (App Gallery Store)

*   **Chức năng**: Khi người dùng nhấn lưu ảnh, bức ảnh và toàn bộ kết quả đánh giá (điểm số, gợi ý) sẽ được sao chép vào bộ nhớ cục bộ riêng của ứng dụng (Internal Documents), không hiển thị trực tiếp ở ứng dụng Ảnh hệ thống để bảo mật dữ liệu học tập.
*   **Cách hiện thực**: Triển khai tại [app_gallery_store.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/data/local/app_gallery_store.dart). 
    *   Ảnh được lưu trữ trong thư mục ẩn `x_aesthetic_library/`.
    *   Nhật ký điểm số và thông số chụp được ghi vào file cấu hình tập trung `metadata.json`.
    *   **Giao dịch ghi an toàn**: Hệ thống ghi đè thông tin bằng cách tạo file tạm `metadata.json.tmp`, đồng bộ đĩa cứng, sau đó đổi tên ghi đè file gốc để tránh tình trạng mất mát hoặc hỏng file cấu hình nếu ứng dụng bị ép tắt đột ngột.

---

## 5. Màn Hình Tiến Độ & Cải Thiện Kỹ Năng (Progress Dashboard)

Màn hình tiến độ giúp người dùng theo dõi biểu đồ tiến bộ của mình theo thời gian thực dựa trên toàn bộ lịch sử ảnh chụp trong thư viện.

*   **Cách hiện thực**: Triển khai tại [dashboard_screen.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/presentation/dashboard/dashboard_screen.dart).
    *   **Tính toán thống kê (`_ProgressStats`)**: Lọc toàn bộ ảnh có kết quả đánh giá trong 7 ngày qua để tính điểm trung bình tuần này, đối chiếu với tuần trước để ra giá trị chênh lệch (Delta).
    *   **Biểu đồ 7 ngày**: Sử dụng widget tự vẽ `XLineChart` thể hiện xu hướng điểm số theo đường cong mịn kèm hiệu ứng đổ bóng mượt mà.
    *   **Cải thiện theo yếu tố**: Sắp xếp các tiêu chí có delta tăng nhiều nhất hoặc điểm trung bình tốt nhất để hiển thị dưới dạng thẻ thông tin delta màu xanh dương/xanh lá.
    *   **Cần luyện thêm**: Phát hiện tiêu chí cốt lõi (trong 4 tiêu chí) có điểm số trung bình thấp nhất để nhắc nhở người dùng tập trung cải thiện (hiển thị màu cam nổi bật kèm điểm số).
