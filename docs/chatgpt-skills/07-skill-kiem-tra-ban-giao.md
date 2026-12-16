# Skill 07 — Tự kiểm, commit, bàn giao

## Branch & commit
1. Tạo branch từ `v2-classic` **mới nhất**: `gpt/<mã-task>-<tên-ngắn>`, ví dụ `gpt/C8-tham-hiem`.
2. Commit nhỏ theo bước, message: `[gpt] C8: thêm catalog TAB_AdventureMission`.
3. Mở **Pull Request vào `v2-classic`**:
   - Tiêu đề: `[gpt] <mã-task> <tên task>`.
   - Không push thẳng `v2-classic`, không đụng `master`, không force-push, không xóa branch người khác.
4. Chỉ đụng file thuộc task. Thấy file khác sai thì ghi vào PR, không tự sửa.

## Checklist trước khi báo xong
- [ ] Bảng logic gốc đã được chủ dự án duyệt. Đã ghi vào `docs/BE_ORIGINAL_AUDIT.md` cùng QUY ƯỚC mới.
- [ ] Không có số liệu tự đặt mà không ghi QUY ƯỚC.
- [ ] Không xóa / đổi tên bảng / cột DB. Entity mới đã đăng ký trong `GuestCleanupService`.
- [ ] Có test tích hợp (thành công + bị từ chối + số liệu khớp bảng). **CI GitHub `mvn -B test` xanh** trên PR (đọc kết quả CI; đỏ thì sửa).
  - 2 test `OriginalHeroAssetMappingTest`, `OriginalHeroAcquisitionCatalogTest` có thể đỏ sẵn nếu A8 chưa xong — ghi rõ.
- [ ] FE: mọi tên node có trong layout JSON; import / export đủ; không còn chữ Trung; dùng `setOriginalStars` / `heroItemCell` cho sao / ô tướng.
- [ ] Đã cập nhật:
  - `docs/KE_HOACH_CHATGPT.md`: đánh `[x]` task — chỉ sau khi chủ dự án xác nhận thử OK;
  - `docs/TONG_HOP_CHUC_NANG_HVBV.md`: trạng thái;
  - `docs/AI_WORKLOG.md`: 1 mục `## <ngày> — <mã-task> ... · Agent: ChatGPT`.

## Mô tả PR (mẫu)
```
## Task
C8 — Thám Hiểm (UIRisks) thay BountyService

## Logic gốc (đã duyệt)
<bảng hoặc link mục trong BE_ORIGINAL_AUDIT.md>

## QUY ƯỚC mới
- Q12: ... (lý do)

## Thay đổi
- BE: ...
- FE: ...
- Dữ liệu: sửa art-src/tools/hvbv_original_tables.py (thêm original-risks.json)

## Chủ dự án cần làm
1. Pull branch `gpt/C8-tham-hiem`.
2. Chạy: python art-src/tools/hvbv_original_tables.py src/main/java/com/academy/arena/game/assets/src/data src/main/resources/static/classic/data → commit JSON mới vào branch.
3. (Nếu cần) xuất layout: uv run --with pillow python art-src/tools/csb_export.py ... UIRisks.csb UIRisksDispatch.csb
4. node --input-type=module --check < src/main/resources/static/classic/screens/risks.js
5. Restart server (IntelliJ), Ctrl+F5 http://localhost:8080 → Ra Trận → nút Thám Hiểm → ...
   Kỳ vọng: ...
```
