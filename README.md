# X-Aesthetic Mobile App

Ứng dụng camera Flutter hỗ trợ chụp ảnh, đánh giá bố cục (Gemini API + fallback local), gallery và dashboard tiến độ.

**Luồng chính:** Camera → chụp ảnh → Photo Review → lưu → Gallery → Dashboard

Tài liệu chi tiết: [docs/Readme.md](docs/Readme.md) · [docs/Feature.md](docs/Feature.md) · [docs/Architecture.md](docs/Architecture.md)

---

## Yêu cầu

| Thành phần | Ghi chú |
|------------|---------|
| Flutter SDK | Stable, Dart ^3.5 — kiểm tra: `flutter doctor` |
| Android | Android Studio (SDK + Command-line Tools) hoặc SDK cài thủ công |
| Java | **JDK 17** (macOS: `brew install openjdk@17`) |
| iOS (tùy chọn) | Xcode + CocoaPods — chỉ cần nếu build iPhone |
| Gemini API key | Lấy tại [Google AI Studio](https://aistudio.google.com/apikey) — dùng cho chấm điểm ảnh sau chụp |

> App chỉ chạy trên **Android / iOS**, không chạy trên macOS desktop hay Chrome.

---

## Thiết lập lần đầu

Clone repo và vào thư mục project:

```bash
git clone <repo-url>
cd x-aesthetic-project
```

### 1. Java 17 (macOS)

```bash
brew install openjdk@17
echo 'export PATH="/opt/homebrew/opt/openjdk@17/bin:$PATH"' >> ~/.zshrc
echo 'export JAVA_HOME="/opt/homebrew/opt/openjdk@17"' >> ~/.zshrc
source ~/.zshrc
java -version   # phải thấy 17.x
```

### 2. Flutter & Android SDK

```bash
flutter doctor
flutter doctor --android-licenses   # gõ y nếu được hỏi
```

Nếu thiếu **Android SDK Command-line Tools**: Android Studio → Settings → Android SDK → SDK Tools → tick **Command-line Tools (latest)**.

### 3. Package `build_llama` (bắt buộc)

Project dùng `llama_cpp_dart` từ thư mục local `build_llama/`:

```bash
# Nếu thư mục trống hoặc chưa có:
git clone https://github.com/netdur/llama_cpp_dart.git build_llama
cd build_llama && git checkout v0.2.0 && cd ..
```

### 4. Cài dependency

```bash
flutter pub get
```

### 5. Cấu hình Gradle (macOS / Windows)

File `android/gradle.properties` **không được** chứa path Java Linux kiểu:

```properties
org.gradle.java.home=/usr/lib/jvm/java-21-openjdk
```

Nếu có, xóa các dòng đó — Gradle sẽ dùng `JAVA_HOME` trên máy bạn.

### 6. Gemini API key

Key được truyền lúc **chạy / build**, không hardcode trong repo:

```bash
export GEMINI_API_KEY="your_key_here"
```

File cấu hình: `lib/core/config/env.dart` (`String.fromEnvironment('GEMINI_API_KEY')`).

Không có key → app vẫn chạy, nhưng đánh giá ảnh sẽ **fallback** về logic local (kém hơn).

### 7. Model AI local (tùy chọn)

Để fallback offline hoạt động tốt, đặt file model vào `assets/models/` (hỏi team nếu chưa có):

- `resnet18_places365.onnx`
- `categories_places365.txt`
- `google_gemma-3-1b-it-Q3_K_M.gguf`

---

## Chạy app — chọn một trong các cách

Mọi lệnh `flutter run` / `flutter build` dưới đây nên kèm API key:

```bash
--dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

### Cách 1 — Điện thoại Android thật (khuyên dùng)

App dùng camera và cảm biến — test trên máy thật cho kết quả tốt nhất.

1. Bật **Developer options** → **USB debugging**
2. Cắm cáp USB, mở khóa màn hình
3. Chấp nhận popup **Allow USB debugging** (tick *Always allow* nếu có)

```bash
adb devices
# Phải thấy:  <serial>    device   (KHÔNG phải unauthorized)

flutter devices
flutter run -d <device_id> --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

Ví dụ:

```bash
flutter run -d android --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

**Lỗi `unauthorized`:** Settings → Developer options → **Revoke USB debugging authorizations** → rút/cắm lại cáp → Allow lại.

**Build xong nhưng `device not found`:** Cáp bị rút hoặc màn hình khóa trong lúc Gradle build — cắm lại, `adb devices`, chạy lại hoặc cài APK có sẵn (xem Cách 3).

---

### Cách 2 — Android Emulator

```bash
# Xem emulator có sẵn
flutter emulators

# Bật emulator (tên lấy từ lệnh trên)
flutter emulators --launch Medium_Phone_API_36.1
```

Đợi màn hình Android boot xong (1–3 phút), rồi:

```bash
flutter devices
flutter run -d emulator-5554 --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

Cũng có thể bật emulator từ **Android Studio → Device Manager → ▶**.

> Emulator thường **không có camera thật** — phù hợp test UI, không lý tưởng cho luồng chụp ảnh.

---

### Cách 3 — Build APK rồi cài thủ công

Không cần giữ cáp USB sau khi build. Phù hợp gửi cho đồng đội test qua Zalo, Drive, Telegram, v.v.

**APK release (nhẹ, gần bản production):**

```bash
flutter build apk --release --target-platform android-arm64 \
  --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

File ra tại:

```text
build/app/outputs/flutter-apk/app-release.apk
```

**APK debug (build nhanh hơn):**

```bash
flutter build apk --debug --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
# → build/app/outputs/flutter-apk/app-debug.apk
```

**Cài lên điện thoại:**

| Cách | Lệnh / thao tác |
|------|-----------------|
| Gửi file | Copy APK sang máy → mở file → cài (bật *Cài app không rõ nguồn*) |
| USB + adb | `adb install -r build/app/outputs/flutter-apk/app-release.apk` |

> `--dart-define=GEMINI_API_KEY=...` được **nhúng lúc build**. APK build không có key sẽ không gọi được Gemini (chỉ fallback local).

---

### Cách 4 — iOS (iPhone / Simulator)

Cần Mac + Xcode + CocoaPods:

```bash
brew install cocoapods
cd ios && pod install && cd ..
flutter run -d ios --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
```

Cần Apple Developer account để cài lên **iPhone thật**. Simulator hạn chế camera tương tự Android emulator.

---

## Kiểm tra chất lượng (tùy chọn)

```bash
flutter analyze
flutter test
```

---

## Xử lý lỗi thường gặp

| Triệu chứng | Cách xử lý |
|-------------|------------|
| `Java home supplied is invalid` | Xóa path Java Linux trong `android/gradle.properties` |
| `autoTrimContext isn't defined` | Dùng `build_llama` @ **v0.2.0**; không set field này trong `local_ai_engine.dart` |
| `flutter pub get` lỗi `build_llama` | Clone repo + `git checkout v0.2.0` (bước 3) |
| `No supported devices connected` | Chỉ có macOS/Chrome — cần emulator hoặc điện thoại Android |
| `adb: unauthorized` | Allow USB debugging trên điện thoại |
| Chấm điểm ảnh trống / yếu | Truyền `--dart-define=GEMINI_API_KEY=...` khi run/build |

---

## Cấu trúc thư mục (tóm tắt)

```text
lib/
├── app/           # Bootstrap, shell, controller
├── core/          # Plugin contract, AI DTOs, camera abstractions
├── domain/        # Entities
├── data/          # Gallery store (JSON + files)
├── services/      # Camera processors, Gemini/local evaluators, AI engine
└── presentation/  # Camera, Photo Review, Gallery, Dashboard

build_llama/       # llama_cpp_dart (local package, v0.2.0)
assets/models/     # ML models (gitignored — lấy từ team)
docs/              # Tài liệu chi tiết tiếng Việt
```

---

## Tài liệu thêm

- Plugin contract: [docs/plugin_contract.md](docs/plugin_contract.md)
- Kiến trúc hệ thống: [docs/diagrams/system_architecture.mmd](docs/diagrams/system_architecture.mmd)
- Hướng dẫn dev đầy đủ: [docs/Readme.md](docs/Readme.md)
