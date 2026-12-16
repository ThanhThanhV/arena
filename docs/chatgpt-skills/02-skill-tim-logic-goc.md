# Skill 02 — Tìm logic gốc (bắt buộc trước khi code BE / logic game)

**Mục tiêu:** từ client + bảng + giao thức của APK, suy ra server gốc làm gì, rồi viết **bảng logic** cho chủ dự án duyệt.

Gốc: `G = src/main/java/com/academy/arena/game/assets/src` (trong repo).

## Bước 1 — Xác định màn và giao thức
1. Tra tên màn gốc trong `docs/TONG_HOP_CHUC_NANG_HVBV.md` (vd `UIRisks`, `UIArena`, `UIChampion`).
2. Mở `G/app/<thư mục>/<UIxxx>.lua` và các màn con cùng tiền tố.
3. Tìm mọi chỗ gửi lệnh:
   Tìm trong file các chỗ `sendMsg(msg_pb.MSGID_...)` → danh sách REQ. Ngay trên mỗi `sendMsg` là các dòng `reader.xxx = ...` = **tham số client gửi**.
4. Tìm chỗ xử lý phản hồi:
   Tìm `msgId == msg_pb.MSGID_..._RESP` trong `onMessage` → client đọc trường nào của RESP, cập nhật gì (đó là **kết quả server trả**).
5. Mở `G/<module>_pb.lua`, tìm message REQ/RESP và struct dữ liệu (`*_FIELD.name`) → **trường cần lưu trong DB**.

## Bước 2 — Kiểm tra phía client = luật server
Trong hàm gửi REQ, client thường kiểm trước:
- **Cấp:** `g_player.lv`, `OpenLv`.
- **Vật phẩm:** `ItemCache.checkItemEnough`, `getItemCount`.
- **Lượt:** `count`, `TAB_Vip`.
- **Số lượng:** `#list < need`.
- **Khóa:** `lock == 1`.

**Server phải kiểm y hệt**, và báo lỗi bằng đúng câu gốc `g_getStrById(id)` → `TAB_Describe[id].s_Describe_cn`.

## Bước 3 — Số liệu
- Mọi `g_tab("TAB_X", id, "Cột")` / `g_tabSrc("TAB_X")` trong màn → bảng cần xuất (skill 03).
- **Hằng số:** `TAB_GlobleValue[id].Value` (cột `s_Describe` có chú thích tiếng Trung giải thích ý nghĩa).
- **Giới hạn lượt theo VIP0:** `TAB_Vip` (cột VIPType). **Giá mua lượt:** `TAB_PurchaseTimes`. **Cấp mở:** `TAB_OpenShow`, `TAB_Adventure`, `TAB_Source`.
- **Rơi đồ:** `TAB_Drop`.
  - DropType 2: mỗi dòng độc lập, xác suất Weight/10000.
  - DropType 1: chọn 1 dòng theo trọng số trong nhóm.
  - Đã có `OriginalDropService`.
- **Quái:** `TAB_Monster` (chỉ số 2 HP, 3 ATK, 4 DEF, 5 SPD); vị trí 1..9; model `sanim_<RoleShapesID>`.

## Bước 4 — Luật bằng lời (`TAB_Rule`)
- Màn gốc gọi `g_openDlgWithName("UIRule", nil, {id})` → `TAB_Rule[id].u_describeid = {{tiêu đề, nội dung}}` → tra `TAB_Describe`.
- Nội dung mô tả: giờ reset, số lượt, cách cộng điểm, chu kỳ thưởng.
- 118 luật, vd: 1 Tháp Vô Tận, 5 Phó bản ngày, 9 Tầm Bảo, 14 Lịch Luyện, 17 Đấu trường, 19 Xâm Lược Xeno, 20 Mê Cung, 21 Cộng Hưởng, 54 Cung Hades…

Đọc trực tiếp file `G/data/TAB_Rule_1.lua` (dòng `TAB_Rule[id] = {...}`) và `G/data/TAB_Describe_*.lua` (tìm `TAB_Describe[<id>] =`).
Bảng có nhiều file `_1`, `_2`…: dòng `[-1]` là tên cột.

## Bước 5 — Chiến đấu
- Báo cáo trận thật `G/report_*` (bảng Lua) cho thấy server gốc trả gì trong trận (đội, chỉ số, buff, kỹ năng). Dùng để đối chiếu.
- PvE dùng `OriginalMonsterBattleService.fight(...)`. Đội người chơi lấy từ đội hình tướng gốc.

## Bước 6 — Viết bảng logic (gửi duyệt TRƯỚC khi code)
Ghi vào `docs/BE_ORIGINAL_AUDIT.md` mục mới `## <Module> — logic gốc`:

| Message gốc (tham số) | Endpoint mới | Kiểm tra | Xử lý / kết quả | Nguồn |
|---|---|---|---|---|
| `MSG_X_REQ` (id) | `POST /api/original/x/{id}` | cấp ≥ GlobleValue 10142; đủ 8003 | trừ…, lưu…, trả… | `risks/UIRisks.lua:109`, `TAB_AdventureMission`, luật 14 |

Kèm danh sách **QUY ƯỚC** (phần không có nguồn). Mỗi dòng ghi: nội dung, lý do, cách đơn giản nhất khớp mô tả.

## Không được
- Lấy số từ trí nhớ / game khác / "hợp lý".
- Bỏ qua kiểm tra mà client có.
- Tự đặt tên chức năng khác bản gốc. Dùng tên trong `TAB_*` / `TAB_Describe` (đã là tiếng Việt).
