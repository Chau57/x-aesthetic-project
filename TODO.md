# X-Aesthetic — TODO (draft)

> Placeholder — team sẽ bổ sung phase và task chi tiết sau.

## Phase 1 — MVP & camera flow
- [x] App shell, navigation (Camera / Gallery / Dashboard)
- [x] Camera preview, capture, HDR, aspect crop
- [x] Photo review, gallery lưu local (`AppGalleryStore`)
- [x] Dashboard tiến độ cơ bản
- [~] Đánh giá ảnh sau chụp (rule-based + local AI — chưa ổn định)

## Phase 2 — AI & plugins
- [ ] PluginManager wired vào camera loop
- [ ] Plugin production (rule of thirds, horizon, …)
- [ ] TFLite / context detection
- [ ] Model bundle đầy đủ trong `assets/models/`

## Phase 3 — Persistence & release
- [ ] Hive (thay JSON gallery)
- [ ] Repository layer
- [ ] CI, signing, store release
