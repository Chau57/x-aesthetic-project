# Tài Liệu Kiến Trúc Hệ Thống (Architecture.md)

Tài liệu này đặc tả chi tiết kiến trúc phần mềm hiện tại của ứng dụng **X-Aesthetic**. Hệ thống được xây dựng bằng sự kết hợp giữa **Kiến trúc Phân lớp Sạch (Clean Architecture)** làm nền tảng và **Kiến trúc Plugin Vi Nhân (Microkernel Plugin Architecture)** được định nghĩa sẵn làm hướng mở rộng quy tắc.

---

## 1. Phong Cách Kiến Trúc (Architectural Style)

Ứng dụng chia tách rạch ròi giữa phần **Nhân hệ thống (Core Engine)** và các lớp nghiệp vụ:
*   **Core Engine (Nhân ổn định)**: Quản lý vòng đời camera, nạp mô hình AI, đọc dữ liệu cảm biến, quản lý luồng chụp ảnh, lưu trữ thư viện, và điều phối trạng thái.
*   **Aesthetic Plugins (Hợp đồng mở rộng)**: Định nghĩa interface mở rộng (`AestheticPlugin`) phục vụ việc phát triển các quy tắc hướng dẫn nhiếp ảnh độc lập (như quy tắc đối xứng, hướng dẫn chân dung...). 
    *   *Lưu ý quan trọng*: Trong phiên bản hiện tại, cơ chế plugin (nằm trong `lib/core/plugin/`) được định nghĩa đầy đủ và kiểm thử độc lập trong bộ test (`test/core/plugin/base_plugin_test.dart`) để định hướng phát triển lâu dài. Ở luồng chạy runtime thực tế của camera screen, các chỉ dẫn trực quan (Lưới 1/3, Cân bằng đường chân trời, Khung viền chủ thể) được lập trình trực tiếp (hardcoded) để tối ưu hóa hiệu năng vẽ thời gian thực trên thiết bị di động.

---

## 2. Phân Tầng Trách Nhiệm (Layer Responsibilities)

Hệ thống được chia làm các lớp chính tương ứng với cấu trúc thư mục vật lý dưới `lib/`:

```mermaid
graph TD
    App[lib/app - Khởi tạo & Trạng thái] --> Presentation[lib/presentation - UI/UX & Widget]
    Presentation --> Services[lib/services - Nghiệp vụ, AI & Xử lý ảnh]
    Services --> Core[lib/core - Plugin contract, AI/Camera models & Config]
    Services --> Domain[lib/domain - Thực thể cốt lõi]
    Domain --> Data[lib/data - Persistent Storage]
```

### Chi tiết các lớp:

| Lớp (Layer) | Thư mục | Trách nhiệm chính |
| :--- | :--- | :--- |
| **App Bootstrap** | `lib/app` | Khởi tạo ứng dụng Flutter (`bootstrap.dart`, `app.dart`), quản lý trạng thái chia sẻ toàn cục thông qua `XAestheticController` và `XAestheticScope`. |
| **Presentation** | `lib/presentation` | Xây dựng các màn hình hiển thị (`CameraScreen`, `PhotoReviewScreen`, `DashboardScreen`, `GalleryScreen`) và hệ thống theme (`XTheme`, `XWidgets`). Lớp này chịu trách nhiệm hiển thị kính ngắm camera, vẽ các overlay chỉ dẫn và vẽ biểu đồ tiến độ. |
| **Services** | `lib/services` | Chứa triển khai nghiệp vụ cụ thể: xử lý ảnh HDR phần cứng/phần mềm (`SoftwareHdrProcessor`, `HardwareHdrCameraBridge`), cắt tỉ lệ ảnh (`AspectRatioProcessor`), cầu nối Pro Mode (`ProCameraBridge`), và các bộ đánh giá ảnh (`GeminiPhotoEvaluator`, `RuleBasedPhotoEvaluator`, `FastVisionProcessor`). |
| **Core** | `lib/core` | Định nghĩa các cấu trúc dùng chung: định nghĩa hợp đồng plugin (`AestheticPlugin`), các mô hình dữ liệu của camera frame/device pose, và cấu hình môi trường (`Env`). |
| **Domain** | `lib/domain` | Định nghĩa các thực thể nghiệp vụ thuần túy (`CapturedPhoto`, `PhotoEvaluation`, `CaptureMetadata`, `PhotoContext`) không phụ thuộc vào framework UI. |
| **Data** | `lib/data` | Thực hiện lưu trữ dữ liệu bền vững (Local Persistence) thông qua `AppGalleryStore` (lưu file ảnh thật vào thư mục ẩn nội bộ ứng dụng và ghi nhật ký điểm số vào tệp tin `metadata.json` cục bộ). |

---

## 3. Kiến Trúc Plugin Vi Nhân (Microkernel Plugin)

Hợp đồng plugin nằm trong `lib/core/plugin/` đóng vai trò là kiến trúc vi nhân định hướng mở rộng:

1.  **`AestheticPlugin`**: Interface bắt buộc mọi plugin hướng dẫn nhiếp ảnh phải cài đặt.
2.  **`PluginContext`**: Đối tượng truyền tải dữ liệu đầu vào cho plugin bao gồm camera preview frame, góc nghiêng của thiết bị (Horizon angle), danh sách đối tượng AI nhận diện được, và bối cảnh chụp.
3.  **`PluginOutput`**: Kết quả đầu ra của plugin, bao gồm các chỉ dẫn vẽ hình học (`OverlayInstruction`), thông điệp gợi ý bằng chữ (`GuidanceMessage`), và điểm số đánh giá cụ thể.
4.  **`PluginManager`**: Bộ điều phối quét toàn bộ các plugin trong `PluginRegistry`, kiểm tra điều kiện kích hoạt (`shouldActivate`), sắp xếp theo mức độ ưu tiên (`priority`), chạy song song các plugin hợp lệ, và tổng hợp kết quả.

*Cơ chế này hiện tại đã có bộ test hoàn chỉnh tại [base_plugin_test.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/test/core/plugin/base_plugin_test.dart) để đảm bảo tính sẵn sàng khi tích hợp các plugin mở rộng sau này.*

---

## 4. Luồng Chạy Runtime Thực Tế (Main Runtime Flows)

### Luồng Hướng Dẫn Trước Chụp (Pre-Capture Coaching Flow)

```text
Camera Preview Frame & Cảm biến gia tốc kế (Accelerometer Sensor)
  │
  ▼
Đọc góc nghiêng điện thoại từ cảm biến qua Accelerometer Stream
  │
  ▼
FastVisionProcessor.analyze() chạy trên mỗi khung hình preview:
  ├── Downscale ảnh về 160x120
  ├── Tính toán Luminance (độ sáng), Contrast, Color Temp, Motion Diff
  └── Phân tích mật độ cạnh biên Laplacian trên lưới 3x3 để định vị chủ thể (subjectPosition)
  │
  ▼
Cập nhật trạng thái hiển thị của CameraScreenState
  │
  ▼
Vẽ overlay trực quan lên Kính ngắm:
  ├── _XiaomiOverlayPainter vẽ Lưới 1/3 (nếu bật) & Khung viền chủ thể tại subjectPosition (nếu bật)
  └── _XiaomiHorizonIndicator xoay góc tương ứng để báo độ cân bằng thiết bị
```

### Luồng Đánh Giá Sau Chụp (Post-Capture Analysis Flow)

```text
Chụp ảnh & Lưu file ảnh tạm (Temporary Image File)
  │
  ▼
AspectRatioProcessor.crop() chạy trong background isolate để cắt ảnh gốc khớp tỷ lệ kính ngắm (3:4, 9:16, 1:1...)
  │
  ▼
Mở PhotoReviewScreen -> Gọi GeminiPhotoEvaluator.evaluate()
  │
  ▼
Thử kết nối Gemini API (Thử lần lượt qua 4 model: 2.5 Flash -> 3.5 Flash -> 2.5 Flash Lite -> 3.1 Flash Lite)
  ├── [Thành công] ──► Parse JSON trả về chứa 4 metric cốt lõi + Lời khuyên tối ưu hóa Pro Mode (nếu có)
  └── [Thất bại]    ──► Chuyển tiếp chạy offline cục bộ: RuleBasedPhotoEvaluator
                        ├── Tính toán độ sáng, độ lệch tương phản, độ nghiêng để chấm điểm
                        └── Nếu LocalAiEngine đã nạp thành công:
                              ├── Phân loại bối cảnh (Places365) trên ONNX Runtime
                              └── Sinh lời khuyên chỉ dẫn ngắn tiếng Việt qua model Gemma-3 (llama.cpp)
  │
  ▼
Đóng gói kết quả thành PhotoEvaluation & hiển thị lên giao diện đánh giá
  │
  ▼
Người dùng nhấn "Lưu ảnh" -> AppGalleryStore sao chép ảnh vào thư mục nội bộ & ghi đè metadata.json (sử dụng file tạm tránh hỏng dữ liệu)
  │
  ▼
DashboardScreen đọc metadata.json và tự động cập nhật biểu đồ lịch sử 7 ngày cùng deltas tiến trình
```

---

## 5. Quy Tắc Phụ Thuộc & Thiết Kế (Dependency Rules)

Để tránh hiện tượng phụ thuộc vòng (circular dependencies) và đảm bảo mã nguồn dễ bảo trì:
1.  **Lớp UI (Presentation) không chứa logic tính toán nặng hoặc truy cập trực tiếp ổ đĩa**: Tất cả tác vụ lưu trữ đi qua Controller (`XAestheticController`) hoặc Services.
2.  **Giả lập Pro Mode**: UI Kính ngắm sử dụng `ColorFiltered` và `ImageFiltered` để giả lập sự thay đổi thông số Pro Mode (WB, ISO, Shutter Speed, Focus) trực quan thời gian thực trên Flutter preview, trong khi việc thay đổi phần cứng thật được thực hiện bởi method channel `ProCameraBridge` khi nhấn chụp.
3.  **Tách biệt Interface**: Lớp `domain` chỉ định nghĩa các interface/contracts nghiệp vụ. Việc triển khai cụ thể (implementation) nằm ở lớp `services` hoặc `data`.
4.  **Xử lý bất đồng bộ an toàn**: Tất cả các tác vụ xử lý ảnh (cắt ảnh, tone-mapping HDR) đều được đẩy xuống chạy ở background isolate thông qua hàm `compute` để tránh gây đơ giật UI thread chính của ứng dụng.
