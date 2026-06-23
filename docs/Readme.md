# Hướng Dẫn Phát Triển Ứng Dụng X-Aesthetic (Readme.md)

Chào mừng bạn đến với tài liệu hướng dẫn khởi chạy và phát triển dự án di động **X-Aesthetic**. Tài liệu này giúp bạn làm quen nhanh với dự án, thiết lập môi trường, chạy thử nghiệm, và chạy ứng dụng trên các thiết bị.

---

## 1. Tổng Quan Dự Án

**X-Aesthetic** là một ứng dụng camera thông minh hỗ trợ người dùng cải thiện kỹ năng chụp ảnh thông qua trí tuệ nhân tạo. Ứng dụng cung cấp các hướng dẫn bố cục thời gian thực khi ngắm chụp (pre-capture) và đánh giá, chấm điểm chi tiết kèm lời khuyên chỉnh sửa sau khi chụp (post-capture).

---

## 2. Công Nghệ & Thành Phần Tích Hợp

Dự án được xây dựng dựa trên các công nghệ cốt lõi:
*   **Framework chính**: [Flutter](https://flutter.dev) (Dart) hỗ trợ đa nền tảng.
*   **Giao diện (UI)**: Được tùy biến theo ngôn ngữ thiết kế camera Xiaomi cao cấp, hỗ trợ điều chỉnh bù sáng (EV dial), zoom đa chế độ, lấy nét điểm kèm vòng lấy nét phản hồi, và hai chế độ chụp: *Chuyên nghiệp* (Pro) & *Nghiệp dư* (Amateur).
*   **Trí tuệ nhân tạo đám mây (Cloud AI)**: Sử dụng **Gemini API** để gửi ảnh đánh giá sau chụp. Hệ thống tích hợp cơ chế tự động thử lại luân phiên qua 4 model (`gemini-2.5-flash` → `gemini-3.5-flash` → `gemini-2.5-flash-lite` → `gemini-3.1-flash-lite`) để phòng tránh lỗi quá tải hoặc nghẽn mạng.
*   **Trí tuệ nhân tạo cục bộ (Local AI - Fallback)**:
    *   **ONNX Runtime**: Chạy model phân loại bối cảnh cục bộ `ResNet18 Places365` (`models/resnet18_places365.onnx`) để nhận diện cảnh offline.
    *   **Llama.cpp**: Phục vụ model ngôn ngữ nhỏ cục bộ `Gemma-3` (định dạng GGUF chạy trên CPU) để sinh lời khuyên chụp ảnh offline mà không cần kết nối mạng.

---

## 3. Thiết Lập Môi Trường Phát Triển

Để thiết lập dự án trên máy phát triển của bạn, vui lòng thực hiện các bước sau:

### Bước 1: Cài đặt Flutter & Dart SDK
Đảm bảo bạn đã cài đặt phiên bản Flutter SDK ổn định (Stable Channel) trên máy. Kiểm tra bằng lệnh:
```bash
flutter doctor
```

### Bước 2: Chuẩn bị thư viện ONNX Runtime
Để chạy các bài kiểm tra (tests) và suy luận mô hình cục bộ trên nền Linux hoặc các thiết bị di động, dự án cần file thư viện chia sẻ `libonnxruntime.so.1.22.0`.
*   Đảm bảo file `libonnxruntime.so.1.22.0` có mặt ở thư mục gốc của dự án.
*   Khi chạy test hoặc biên dịch trên Linux, hệ thống cần biến môi trường để tìm thấy file này. Hãy thiết lập bằng cách xuất biến `LD_LIBRARY_PATH`:
    ```bash
    export LD_LIBRARY_PATH=$PWD
    ```

### Bước 3: Cấu hình Khóa API Gemini (Gemini API Key)
Ứng dụng sử dụng khóa API riêng tư để kết nối với Google AI Studio.
1. Mở file [env.dart](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/lib/core/config/env.dart).
2. Thiết lập giá trị cho hằng số `geminiApiKey` bằng khóa API của bạn:
   ```dart
   static const String geminiApiKey = 'TEST';
   ```
   *(Lưu ý: File này chứa cấu hình môi trường bảo mật, vui lòng không push khóa API thực tế lên các kho lưu trữ public).*

---

## 4. Biên Dịch & Chạy Thử

### 1. Tải các thư viện phụ thuộc (Dependencies)
Chạy lệnh sau tại thư mục gốc dự án:
```bash
flutter pub get
```

### 2. Phân tích tĩnh mã nguồn (Static Analysis)
Kiểm tra xem mã nguồn có lỗi cú pháp hoặc cảnh báo linter nào không bằng cách chạy:
```bash
flutter analyze
```

### 3. Chạy Bộ Kiểm Thử (Unit & Widget Tests)
Để đảm bảo toàn bộ logic nghiệp vụ (thuật toán góc nghiêng, luồng fallback Gemini, parser JSON, các xử lý ảnh...) hoạt động bình thường, hãy chạy bộ test:
```bash
LD_LIBRARY_PATH=$PWD flutter test
```
*(Yêu cầu phải khai báo `LD_LIBRARY_PATH=$PWD` để ONNX Runtime Test có thể nạp thư viện chia sẻ thành công trên Linux).*

### 4. Chạy Ứng Dụng (Run App)
Kết nối thiết bị di động thật (Android/iOS) hoặc máy ảo và chạy:
```bash
flutter run
```
*Khuyến nghị: Nên chạy trên thiết bị thật vì các tính năng liên quan đến camera phần cứng, cảm biến gia tốc kế (horizon angle) và bộ tăng tốc AI hoạt động tốt nhất trên phần cứng vật lý.*

---

## 5. Tài Liệu Tham Khảo Thêm
*   Kiến trúc phân tầng chi tiết: **[Architecture.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Architecture.md)**
*   Danh sách tính năng & Cơ chế thực hiện: **[Feature.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Feature.md)**
*   Bản đồ mã nguồn & Kịch bản test: **[Codebase.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Codebase.md)**
