# Tài Liệu Hướng Dẫn Thư Mục Docs (Docs.md)

Thư mục `docs/` chứa toàn bộ tài liệu kỹ thuật và hướng dẫn phát triển cho ứng dụng di động **X-Aesthetic**. Bộ tài liệu này được xây dựng để giúp các lập trình viên mới hoặc các thành viên trong dự án dễ dàng tiếp cận, hiểu cấu trúc hệ thống, và tiếp tục phát triển ứng dụng một cách nhất quán.

Dưới đây là sơ đồ liên kết và mục đích của các file tài liệu trong thư mục này:

---

## 1. Bản Đồ Tài Liệu

| Tên File | Mục Đích Chính | Nhóm Độc Giả |
| :--- | :--- | :--- |
| **[Docs.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Docs.md)** | File hiện tại. Giải thích cấu trúc, vị trí và mục đích của các tài liệu trong thư mục. | Tất cả thành viên dự án |
| **[Readme.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Readme.md)** | Tổng quan về dự án, hướng dẫn cài đặt môi trường, biên dịch, kiểm thử và chạy ứng dụng. | Developer mới setup dự án |
| **[Architecture.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Architecture.md)** | Đặc tả kiến trúc hệ thống (Clean Architecture & Plugin Architecture), luồng chạy chính, và phân tầng phụ thuộc. | Lập trình viên hệ thống, QA/QC |
| **[Feature.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Feature.md)** | Chi tiết các chức năng hiện tại của app (Giao diện camera, bộ xử lý ảnh, đánh giá ảnh qua Gemini/Local AI, thư viện và tiến độ) kèm mô tả cơ chế hiện thực. | Lập trình viên tính năng, Product Owner |
| **[Codebase.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Codebase.md)** | Cấu trúc chi tiết thư mục mã nguồn, các lớp (classes) quan trọng, cách thức cấu hình và bộ kiểm thử (test suite). | Lập trình viên trực tiếp viết code |
| **[plugin_contract.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/plugin_contract.md)** | Hợp đồng Plugin (Plugin Contract) phục vụ việc mở rộng các quy tắc nhiếp ảnh mới. | Developer phát triển luật hướng dẫn chụp |

---

## 2. Cấu Trúc Thư Mục Tài Liệu

Thư mục tài liệu bao gồm các cấu trúc thư mục con sau:

```text
docs/
├── Docs.md                # File hướng dẫn này (định vị bản đồ tài liệu)
├── Readme.md              # Tổng quan dự án & Hướng dẫn bắt đầu nhanh
├── Architecture.md        # Kiến trúc hệ thống & Luồng dữ liệu chính
├── Feature.md             # Đặc tả chức năng & Cơ chế hiện thực các tính năng
├── Codebase.md            # Sơ đồ codebase, các class quan trọng & Test suite
├── plugin_contract.md     # Đặc tả hợp đồng plugin mở rộng
├── diagrams/              # Chứa các file thiết kế sơ đồ (như file .mmd)
└── ui_mockups/            # Chứa các hình ảnh thiết kế giao diện (UI)
```

---

## 3. Khuyến Nghị Đọc Tài Liệu

Khi bắt đầu tiếp cận dự án, lập trình viên nên đọc tài liệu theo lộ trình sau:

1. **Bước 1**: Đọc **[Readme.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Readme.md)** để nắm tổng quan mục tiêu dự án và hoàn tất cài đặt môi trường chạy thử.
2. **Bước 2**: Đọc **[Architecture.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Architecture.md)** để hiểu tư duy phân lớp ứng dụng (Clean Architecture) và cách các thành phần giao tiếp với nhau.
3. **Bước 3**: Đọc **[Feature.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Feature.md)** để biết ứng dụng đang có những chức năng gì và logic nghiệp vụ được xử lý ở đâu.
4. **Bước 4**: Xem **[Codebase.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/Codebase.md)** để đối chiếu cấu trúc thư mục mã nguồn vật lý và tìm hiểu cách viết mã nguồn chuẩn hóa.
5. **Bước 5**: Tham khảo **[plugin_contract.md](file:///home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Doan/merged/docs/plugin_contract.md)** nếu có nhu cầu phát triển hoặc mở rộng thêm các tính năng hướng dẫn chụp ảnh (như quy tắc đối xuyên mới, các bối cảnh đặc thù...).
