# Tài Liệu Bản Đồ Codebase (Codebase.md)

Tài liệu này cung cấp cái nhìn chi tiết về cấu trúc mã nguồn vật lý, các lớp (classes) cốt lõi chịu trách nhiệm xử lý nghiệp vụ, cách thức cấu hình dự án, và cấu trúc của bộ kiểm thử (test suite).

---

## 1. Cấu Trúc Thư Mục Chi Tiết

Mã nguồn của ứng dụng được tổ chức khoa học dưới thư mục `lib/` và `test/`:

```text
lib/
├── main.dart                      # Điểm khởi chạy ứng dụng (Entrypoint)
├── app/
│   ├── app.dart                   # Định nghĩa Widget MaterialApp chính, AppShell & Routing
│   ├── bootstrap.dart             # Khởi chạy ứng dụng Flutter (ensureInitialized)
│   └── x_aesthetic_controller.dart # Quản lý trạng thái camera, danh sách ảnh, cấu hình thiết bị
├── core/
│   ├── ai/                        # Định nghĩa thực thể AI (aesthetic_attributes.dart, detection_result.dart)
│   ├── camera/                    # Lớp mô tả frame ảnh, góc hướng camera (camera_frame.dart, camera_pose.dart)
│   │   └── horizon_math.dart      # Hàm toán học tính toán góc nghiêng từ cảm biến
│   ├── common/                    # Lớp hỗ trợ đóng gói lỗi (result.dart, app_exception.dart)
│   ├── config/
│   │   └── env.dart               # Lưu trữ Khóa API Gemini tập trung
│   └── plugin/                    # Toàn bộ hợp đồng plugin vi nhân và lớp điều phối PluginManager
├── data/
│   └── local/
│       └── app_gallery_store.dart # Quản lý đọc/ghi tệp tin metadata.json và sao chép ảnh thư viện
├── domain/
│   └── entities/                  # Chứa thực thể nghiệp vụ tinh khiết (captured_photo.dart, photo_context.dart...)
├── presentation/
│   ├── camera/                    # Màn hình camera chính và kính ngắm Xiaomi (camera_screen.dart)
│   ├── dashboard/                 # Màn hình tiến độ kỹ năng và tính toán deltas (dashboard_screen.dart)
│   ├── gallery/                   # Màn hình hiển thị danh sách ảnh thư viện (gallery_screen.dart)
│   ├── photo_review/              # Màn hình hiển thị kết quả đánh giá 4 tiêu chí (photo_review_screen.dart)
│   ├── preview/                   # Màn hình xem thử chẩn đoán bố cục (preview_screen.dart)
│   └── shared/
│       ├── x_theme.dart           # Hệ thống token màu sắc đồng bộ sáng/tối
│       └── x_widgets.dart         # Các widget dùng chung như XCard, MetricTile, XLineChart
└── services/
    ├── ai/
    │   └── local_ai_engine.dart   # Nạp mô hình ResNet18 (ONNX) và Gemma-3 (Llama) phục vụ offline AI
    ├── analysis/
    │   ├── fast_vision_processor.dart # Trích xuất nhanh dữ liệu histogram, độ sáng, chủ thể từ ảnh preview
    │   ├── gemini_photo_evaluator.dart # Điều phối đánh giá ảnh qua Gemini API đám mây (có dự phòng)
    │   └── rule_based_photo_evaluator.dart # Bộ đánh giá ảnh toán học cục bộ khi không có mạng
    └── camera/
        ├── aspect_ratio_processor.dart # Cắt ảnh vật lý khớp với tỉ lệ kính ngắm
        ├── hardware_hdr_camera_bridge.dart # Cầu nối bật HDR phần cứng thiết bị (Method Channel)
        ├── pro_camera_bridge.dart # Cầu nối thay đổi thông số cảm biến thủ công (Method Channel)
        └── software_hdr_processor.dart # Bộ xử lý HDR bằng phần mềm trên background isolate
```

---

## 2. Các Lớp Lập Trình Quan Trọng (Key Classes)

### `FastVisionProcessor` (services/analysis/fast_vision_processor.dart)
*   **Nhiệm vụ**: Phân tích thời gian thực từng khung hình preview camera để cung cấp thông tin cho bộ hiển thị kính ngắm (coaching overlay).
*   **Cách hoạt động**:
    *   Downscale ảnh preview về kích thước 160x120 để tối ưu hóa CPU.
    *   Duyệt pixel chuyển về grayscale, tính toán độ sáng trung bình (`meanLuminance`) và độ lệch chuẩn tương phản.
    *   Sử dụng toán tử Laplacian 3x3 để tính mật độ biên độ (edge density) trên lưới 3x3 của khung hình nhằm xác định khu vực phức tạp nhất, gọi đó là vị trí chủ thể (`subjectPosition`).
    *   Tính toán khác biệt ảnh giữa các khung hình kề nhau để phát hiện rung lắc của thiết bị (`motionDifference`).

### `GeminiPhotoEvaluator` (services/analysis/gemini_photo_evaluator.dart)
*   **Nhiệm vụ**: Mã hóa hình ảnh và đính kèm siêu dữ liệu cảm biến, gửi lên Google AI Studio.
*   **Cách hoạt động**: Gửi yêu cầu HTTPS dạng JSON. Chứa danh sách tĩnh `_candidateModels` để tự động thử lại luân phiên khi gặp lỗi 503. Sử dụng bộ phân tích chuỗi regex an toàn để trích xuất JSON trong cặp dấu ngoặc nhọn `{}` phòng trường hợp mô hình trả về text tự do kèm markdown block.

### `RuleBasedPhotoEvaluator` (services/analysis/rule_based_photo_evaluator.dart)
*   **Nhiệm vụ**: Thực thi logic chấm điểm hình học, ánh sáng và bố cục mà không cần internet.
*   **Cách hoạt động**: Chấm điểm dựa trên kênh màu, độ sáng trung bình và góc nghiêng điện thoại. Nếu `LocalAiEngine` đã nạp thành công mô hình cục bộ, nó sẽ gọi ONNX Places365 để lấy nhãn bối cảnh và Gemma-3 để lấy lời khuyên.

### `LocalAiEngine` (services/ai/local_ai_engine.dart)
*   **Nhiệm vụ**: Quản lý bộ nạp và giải phóng bộ nhớ của các mô hình học máy cục bộ.
*   **Cách hoạt động**: Nạp mô hình `ResNet18 Places365` trên ONNX Runtime (`OrtSession`) và model ngôn ngữ `Gemma-3 GGUF` thông qua llama.cpp FFI. Để tránh nghẽn luồng UI, tất cả các lời gọi suy luận chỉ được thực thi sau khi cờ `isInitialized` chuyển sang true và được thực thi trên CPU.

### `AppGalleryStore` (data/local/app_gallery_store.dart)
*   **Nhiệm vụ**: Quản lý đọc/ghi cơ sở dữ liệu tệp tin thư viện ảnh cục bộ.
*   **Cách hoạt động**: Sao chép ảnh chụp sang thư mục ẩn `x_aesthetic_library/`. Nhật ký điểm số được ghi vào file cấu hình tập trung `metadata.json`. Sử dụng cơ chế ghi tệp tin tạm (`metadata.json.tmp`) rồi đổi tên để tránh hiện tượng mất hoặc hỏng tệp tin cấu hình khi ứng dụng bị tắt đột ngột lúc đang ghi đĩa.

### `XAestheticController` (app/x_aesthetic_controller.dart)
*   **Nhiệm vụ**: Quản lý State trung tâm của ứng dụng.
*   **Cách hoạt động**: Lưu trữ danh sách ảnh đã nạp, cấu hình camera hoạt động, chế độ xem hiện tại. Phát thông báo thay đổi (`notifyListeners`) đến các widget con để cập nhật UI đồng bộ.

---

## 3. Cấu Hình Khóa Môi Trường (Environment Config)

Việc quản lý API key được tách biệt tại [env.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/core/config/env.dart):

```dart
class Env {
  static const String geminiApiKey = 'TEST';
}
```

Lập trình viên có thể thay thế API Key hoặc nạp khóa động từ cấu hình xây dựng mà không làm ảnh hưởng đến mã nguồn logic nghiệp vụ của `GeminiPhotoEvaluator`.

---

## 4. Danh Sách Bộ Kiểm Thử (Test Suite)

Dự án duy trì bộ kiểm thử tự động phong phú dưới thư mục `test/` để ngăn ngừa lỗi hồi quy (regression):

| File Kiểm Thử | Thành Phần Được Test | Phạm Vi Kiểm Tra |
| :--- | :--- | :--- |
| **[gemini_photo_evaluator_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/services/gemini_photo_evaluator_test.dart)** | `GeminiPhotoEvaluator` | Kiểm tra luồng tự động chuyển về đánh giá cục bộ (Local Fallback) khi file ảnh không tồn tại, hoặc khi toàn bộ máy chủ API của Gemini trả về lỗi (400, 503). |
| **[local_ai_engine_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/local_ai_engine_test.dart)** | `LocalAiEngine` | Kiểm tra việc khởi tạo LocalAiEngine thành công, nạp ResNet18 ONNX để phân loại ảnh ảo trong bộ nhớ, và sinh lời khuyên thông qua mô hình ngôn ngữ Gemma-3. |
| **[onnx_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/onnx_test.dart)** | ONNX Runtime | Kiểm thử khả năng liên kết động thư viện `libonnxruntime.so` của Dart và thực thi nạp file mô hình `.onnx` trên hệ thống Linux. |
| **[horizon_math_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/core/camera/horizon_math_test.dart)** | Thuật toán góc nghiêng | Xác thực toán học tính toán góc nghiêng điện thoại từ vector gia tốc của cảm biến thiết bị. |
| **[aspect_ratio_processor_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/services/camera/aspect_ratio_processor_test.dart)** | `AspectRatioProcessor` | Kiểm tra thuật toán cắt xén pixel ảnh đầu ra đảm bảo giữ nguyên tỷ lệ khung hình mong muốn. |
| **[base_plugin_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/core/plugin/base_plugin_test.dart)** | `PluginManager` | Kiểm thử logic đăng ký, lọc và kích hoạt plugin của PluginManager bằng cách giả lập một Rule of Thirds plugin mẫu. |
