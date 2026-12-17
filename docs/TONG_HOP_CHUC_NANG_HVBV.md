# Tổng hợp chức năng Học Viện Bá Vương (gốc) ↔ Academy Arena (`v2-classic`)

> Rà ngày 2026-12-17 (Claude).
>
> **Nguồn bản gốc:**
> - `TAB_OpenShow` (30 lối vào ở Thành Chính / thanh chức năng).
> - `TAB_Adventure` (9 chế độ trong Mạo Hiểm).
> - `TAB_ActivityDescribe` (606 dòng sự kiện).
> - Toàn bộ ~900 màn `UI*.lua` trong `src/app/*`.
>
> **Nguồn bản mình:** `static/classic/main.js` + `screens/*.js` + các controller `/api/**`.
>
> **Ký hiệu trạng thái:**
> - ✅ có, theo gốc
> - 🟡 có nhưng còn logic/số liệu prototype hoặc thiếu phần
> - 🔵 có BE gốc, thiếu FE
> - ⬜ chưa có
> - ➖ không làm cho bản offline (nạp tiền, liên server, SDK)
>
> Cột "Task" trỏ tới `docs/KE_HOACH_CHATGPT.md`.

## 1. Thanh chức năng chính (`UIMainHome`, `TAB_OpenShow` Type 3)

| Chức năng | Màn gốc | Trạng thái | Ghi chú | Task |
|---|---|---|---|---|
| Thành Chính | `UICity` | ✅ | Kéo ngang, nút công trình theo `TAB_OpenShow`; đã ẩn chữ DOM trùng texture, bổ sung hiệu ứng nút Ra Trận (kiểm thử live PASS) | A5 (UI-6 ✅) |
| Anh Hùng | `UIMyHeroBag` / `UIMyHero` | 🟡 | Xem mục 4 | A7, A11–A13, C10, E1, E7 |
| Túi | `UIBag` | 🟡 | Túi gốc có (dùng/bán/ghép); còn lẫn đồ prototype | B4 |
| Ra Trận | `UIHook` | 🟡 | Ải / treo máy / Tốc chiến / bản đồ / rương chương theo gốc; còn mục 6 | A1–A4 |
| Mạo Hiểm | `UIAdventure` | 🟡 | Chỉ có Phó bản ngày (+ tab Boss prototype). Xem mục 3 | A1, C2, G1 |
| Guild | `UIGuildHall` | 🟡 | CSB gốc, BE prototype. Xem mục 5 | C9 |
| Thần Khí | `UIMagic` | 🟡 | CSB gốc, BE `ArtifactService` prototype | C6 |

## 2. Công trình Thành Chính (`TAB_OpenShow` Type 4) & icon cạnh phải (Type 1)

| Chức năng | Màn gốc | Mở ở cấp | Trạng thái | Ghi chú | Task |
|---|---|---|---|---|---|
| Cửa Hàng | `UIShopCentre` | 6 | ✅/🟡 | `TAB_Shop`/`TAB_Goods` gốc (Gemini) | A10 |
| Tiệm | `UIShop` | 2 | ✅/🟡 | như trên | A10 |
| Đấu Trường | `UIArena` / `UIArenaMain` | 8 | 🟡 | CSB gốc, BE prototype | C1 |
| Triệu Hồi | `UICall` / `UIObtain` | 1 | ✅ | `TAB_WildCatch`, pity, điểm | A11 |
| Triệu Hồi Hệ | `UIHighCall` | 18 | ✅ | `TAB_ProphetCrystal`/`Exchange` | — |
| Nghiên Cứu | `UIResearchChoice` / `UIResearch` | 6 | 🟡 | Có FE, dùng API Thức Tỉnh/Giải tán; chưa đối chiếu đủ `UIResearch.lua` | G2 |
| Võ Đạo | `UISeverFightMain` (`martial/`) | 55 | ⬜ / ➖ | Đấu liên server — cân nhắc bản đấu với bot | G3 |
| Tháp Vô Tận | `UITower` → `UITowerChoice` | 15 | 🟡 | Tháp Vô Tận gốc ✅; Cung Hades BE+FE CSB đã dựng (chờ kiểm runtime); Tháp Hệ prototype | B1, C5 |
| Đảo Di Tích | `UIIsland` (Mê cung, Duel Kingdom… `island/` 53 màn) | 80–90 | ⬜ | | G4 |
| Đúc | `UIEquip` | 1 | ✅/🟡 | Chế tạo 69 trang bị ✅; thiếu Ghép / Nung chảy (`UIEquipSynthesizes`, `UIEquipSmelReward`), Lịch sử (`UIEquipRecord`) | G12 |
| Tiếp Ứng | `UISupport` (`support/` 21 màn) | 45 | ⬜ | Hệ thống hỗ trợ / tinh linh, hảo cảm | G5 |
| Tầm Bảo | `UILucky` | 15 | 🟡 | CSB gốc, BE `TreasureHuntService` prototype | C7 |
| Cộng Hưởng | `UIResonance` | 110 | 🟡 | Có BE + FE; chưa đối chiếu đủ với `resonance/*.lua` (`TAB_ResonanceEquipopen`…) | G6 |
| Xuyên Không | `UIBackOff` | 40 | 🟡 | Có FE (`research.js` → `openBackOff`); cần kiểm BE | G2 |
| Điện Anh Linh | `UIHeroUpload` | 110 | 🟡 | Có BE + FE (Gemini); số ô đang là QUY ƯỚC VIP0 | G6 |
| Máy Dẫn Lực | `UIForceMain` (`force/` 26 màn, giao thức `orbment_pb`, `TAB_Orbment*`) | 80 | ⬜ | | E5 |
| Xếp hạng | `UIRank` | 13 | 🟡 | BE `RankService` riêng | C12 |
| Thư | `UIMail` / `UIMailReward` | 6 | ✅ | BE gốc `OriginalMailService` (`TAB_Mail` 114, `TAB_GlobleValue` 60/61, trao quà `OriginalRewardService`) + FE `UIMail`/`UIMailReward` CSB gốc (kiểm thử live PASS) | C3 ✅, A5 ✅ |
| Bạn bè | `UIFriend` | 6 | 🟡 | BE prototype | C12 |
| Video (phát lại) | `UIVideo` | 20 | ⬜ | Lưu & xem lại báo cáo trận | G7 |
| Nhiệm vụ ngày | `UIDaily` | 6 | ✅ | `OriginalMissionService` đã gắn sự kiện tiến độ (daily + lifetime) trên 14 service BE (223/223 test xanh) | B3 ✅ |

## 3. Mạo Hiểm (`TAB_Adventure`)

| Chế độ | Màn gốc | Mở ở cấp | Trạng thái | Task |
|---|---|---|---|---|
| Phó bản ngày | `UIAdventureDaily` | 15 | ✅ | BE gốc + FE CSB gốc đã sửa lỗi overlay & thanh 7 tab (kiểm thử live PASS) | A1 ✅ |
| Khiêu Chiến Giới Hạn | `UIAdventureTrial*` | 25 | ⬜ | G1 |
| Xâm Lược Xeno | `UIChampion*` | 30 | ⬜ | G1 |
| Thánh Điện Dũng Sĩ | `UITemple*` | 35 | ⬜ | G1 |
| Mê Cung Ảo Cảnh | `UIMazeLine` / `UIMaze*` | 40 | ⬜ | G1 |
| Tấn Công Thứ Nguyên | `UIReverse` | 60 | ⬜ | G1 |
| Mê Cung Bàn Cờ | `UIChess*` | 70 | ⬜ | G1 |
| Thế Giới Hỗn Loạn | `UIChaos*` | 78 | ⬜ | G1 |
| Trận Chiến Chén Thánh | `UIWar` | 110 | ⬜ | G1 |
| Tế Bảo Vật | `UITreasureFete` (nút trong Mạo Hiểm) | — | ⬜ | C7 |
| Săn Boss (đang có ở mình) | — (gốc: `boss_pb`, `TAB_BossLevel`; `mythboss/`) | — | 🟡 prototype | C2 |

## 4. Anh Hùng (`UIMyHero` và các màn con)

| Chức năng | Màn / nút gốc | Trạng thái | Task |
|---|---|---|---|
| Dưỡng: lên cấp, đột phá | Panel_culture | ✅ | — |
| Trang bị 4 ô | Panel_equip | ✅ | — |
| Ấn Ký 2 ô | Panel_equip_sp, `UIEquipRune*` | 🟡 | C10 |
| Totem (ô thẻ trên tướng) | Panel_card → `card/UICardRaise*` (`hero.totemid`), `totem_pb`, `TAB_Totem*` | ⬜ | E3 |
| Stand | Panel_stand | ⬜ | E6 |
| Máy Dẫn Lực trên tướng | Panel_force → `force/UIForce*` (dùng `orbment_pb`, `TAB_Orbment*`) | ⬜ | E5 |
| Thức Tỉnh 1★→13★ | Panel_star_up, `UIMyHeroUp`, `UIMyHeroStarUP` | ✅ (cần kiểm trên trình duyệt) | A7, A12 |
| Thiên Phú | Panel_gift | 🟡 | C10 |
| Bảo Khí | Panel_treasure, `treasure/` | 🟡 | C10 |
| Giải Phóng 13★→23★ | Button_next, `UIMyHeroNext*` | 🟡 BE khác gốc | E1 |
| Đúc Hồn (≥10★) | Button_soul, `UIEquipSoul*` | ⬜ (nút đang bị dùng làm "Giải tán") | A13, E7 |
| Bổ Hoàn | Button_aidproject, `UIAidProject*` | ⬜ | E7 |
| Tùy tùng | Button_follow, `UIMyHeroFollower*` | ⬜ | E7 |
| Vũ khí độc quyền | Panel_hero_unique, `UIHeroUnique*` | ⬜ | E7 |
| Tái sinh | Button_rebirth, `UIMyHeroRebirth` | ✅ | — |
| Skin | `UIMyHeroSkin` | ✅ | — |
| Khóa tướng | Button_lock | ✅ (mới) | A12 |
| Bình luận / Chia sẻ | Button_comment / Button_share | ➖ (cần server cộng đồng) | — |
| Đồ Giám | `UIHandbook` | 🟡 HTML tự dựng | B2 |
| Túi tướng: Thư viện / Thời trang / Đội hình | `UIMyHeroBag` (Button_library / Button_fashion / Button_form) | 🟡 | A10 |
| Thánh Đường (Thánh Vật) | `UIMyHeroBag` Panel_sacristy, `UIMyHeroSacristy*`, `hallow_pb`, `TAB_Hallows*`/`TAB_HallowStrengthen` | ⬜ | E2 |
| Hảo Cảm (tặng quà tướng) | `UIMyHeroBag` Button_favor → `bag/UIMyHeroFavor*`, `favour_pb`, `TAB_Favour*` | ⬜ | G11 |
| Hỗ trợ đổi tướng | `UIMyHeroBag` Button_help → `bag/UIMyHeroHelp*` | ⬜ | G11 |
| Điều trả / Giải tán | (gốc: xem `UIMyHeroBag`, `UIBagSellHero`) | 🟡 | A13 |

## 5. Guild (`UIGuildHall` mở ra)

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Tạo / vào / rời, danh sách | `UIGuildCreate` / `UIGuildList` / `UIGuildMain` | 🟡 | C9 |
| Xây dựng / cống hiến | `UIGuildBuild` | 🟡 | C9 |
| Kỹ năng Guild | `UIGuildSkill` | 🟡 | C9 |
| Boss Guild | `UIGuildBoss*` | 🟡 | C9 |
| Tiệm Guild | `UIShopCentre` | 🟡 | C9 |
| Phó bản Guild | `UIGuildCopies*` | ⬜ | C9 |
| Hoạt động Guild | `UIGuildActive*` | ⬜ | C9 |
| Mini game / Lì xì | `UIGuildGame*` / `UIGuildRed` | ⬜ | C9 |
| Nhật ký / Thông báo / Đổi tên / Xếp hạng | `UIGuildLog` / `UIGuildNotice` / `UIGuildRename` / `UIGuildRank` | ⬜ | C9 |
| Bang chiến / Đấu giá | `UIGuildWar*` / `UIGuildAuction*` | ➖ (liên server) | — |

## 6. Ra Trận (`UIHook`) – phần phụ

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Ải, treo máy, Tốc chiến, rương chương, bản đồ | `UIHook` / `UIHookReward` / `UIFastFighting` / `UIChapterRewardBox` / `UIMap` | ✅ | A3, A4 |
| Bày trận + trận pháp | `UILine` / `UILineArray` | ✅/🟡 (đội trống lấy tướng prototype) | A2 |
| Thám Hiểm / phái cử (= Bounty của mình) | `UIRisks` / `UIRisksDispatch` (mở từ `UIHookFunction`), `adventure_pb`, `TAB_AdventureMission`/`AdventureType`, Điểm Lịch Luyện 8003 giới hạn theo `TAB_RoleExp.RiskValueLimit` | 🟡 `BountyService` prototype | C8 |
| Quà vượt ải / quà đội hình / xếp hạng ải | `UIHookPassReward` / `UILineReward` / `UILevelRank` | 🟡 cần kiểm (quà vượt ải có trong `/api/original/chapter`) | G8 |
| Thợ Săn | `UIHookHunter*` | ⬜ | G8 |
| Ant-Man | `UIHookAntMan*` | ⬜ | G8 |
| Cấp thế giới | `UIWorldLv` | ⬜ | G8 |
| Phần thưởng offline | `UIOffLine` | ⬜ (đang gộp vào treo máy) | G8 |
| Mạnh hơn (gợi ý) | `UIStronger` | ⬜ | G8 |

## 7. Sự kiện / Phúc lợi / Nhân vật

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Phúc lợi: điểm danh, quà online, Giftcode | `UIWelfareTitle*` | 🟡 (quà online gốc ✅, quà VIP gốc ✅; điểm danh prototype) | A5 ✅, C4 ✅ |
| Quà VIP | `UIWelfareTitle` / `TAB_Vip` / `TAB_VipPrivilege` | ✅ BE gốc `OriginalVipService` (22 mốc VIP 0–21, SVIP=18) + FE tab Quà VIP (kiểm thử live PASS) | C4 ✅ |
| Quà 8 ngày / 7 ngày | `UIActivityEight` / `UISevenDays` | ⬜ | C11 |
| Sự kiện (≈600 dòng `TAB_ActivityDescribe`) | `UIActivityTitle`, `activity/` 146 màn | ⬜ | C11 |
| Mua vàng | `UIGold` | ✅ | A5 (UI-4) |
| Quà mở hệ thống mới / quà lên cấp | `UIOpenSystem` (`TAB_OpenSystem.OpenReward`) / `UILevelRewardBox` / `UIPlayerLevelUp` | ⬜ | G12 |
| Hồ sơ nhân vật: đổi tên, khung đầu, cài đặt | `UISpace*` / `UISetUp` | ⬜ | G9 |
| Chat | `UIChat` / `UIMainHomeChat` | 🟡 BE có, FE classic chưa | C12 |
| Hướng dẫn tân thủ | `guide/` | ⬜ (chỉ bước tặng tướng) | E8 |
| Nạp tiền, thẻ tháng, quà nạp đầu | `UIRecharge*` / `thefirst/` | ➖ | — |

## 8. Chế độ PvP / liên server (gốc cần server chung)

| Chức năng | Thư mục gốc | Trạng thái |
|---|---|---|
| Đấu trường cao cấp | `arena/UIArenaHigh*` | ➖ (có thể làm bản đấu bot sau C1) |
| Vua Chiến / Danh nhân / Tối cao | `kingwar/`, `supreme/`, `supremacy/`, `contest/` | ➖ |
| Đội nhóm / đua hệ | `team/` (`UIHeroRace*`) | ➖ |
| Viễn chinh | `expedition/` | ⬜ (có thể chơi đơn) — G10 |
| Toàn anh hùng | `allHero/` | ⬜ — G10 |

## 8b. Duel Disk / Thẻ Bài (hệ thống gốc)

| Chức năng | Gốc | Trạng thái | Task |
|---|---|---|---|
| Duel Disk (đĩa đấu: cấp, bậc, ô, kỹ năng trong trận) | `dueldisk_pb`, `TAB_Dueldisk{Open,Level,Grade,Hole,Story}`, `fight/Dueldisk.lua` | 🟡 Có `DuelDiskService` + VFX trận, nhưng dữ liệu là quái tự đặt (Blue-Eyes, Ra…), không theo bảng gốc | E4 |
| Thẻ Bài: giám định, khảm, tháo, lên sao, tiến hóa, phân giải, bán, khóa | `card_pb` (`CARD_IDENTIFY*`, `CARD_UP_STAR`…), `TAB_DuelCard` (145 thẻ), `TAB_DuelCardonce`, `TAB_DuelPrice`; màn `bag/UIDuelCard*`, `UIMyHeroBag` (Button_identify) | ⬜ | E4 |
| Ủy thác thẻ | `TAB_DuelcardEntrust*` | ⬜ | E4 |
| Đấu thẻ (cấp đấu) | `TAB_DuelLevel` (330), `TAB_DuelGrade`, `TAB_DuelgradeFloor`, `TAB_DuelAssistance` | ⬜ | E4 |

## 8c. Lệnh / Chiến Lệnh (= Battle Pass của mình)

| Chức năng | Gốc | Trạng thái | Task |
|---|---|---|---|
| Lệnh Thợ Săn | `activity/UIActivityLord.lua` (Activityid 1020), `UIActivityTitleSign`; nhận thưởng qua `MSG_ACTIVITY_ONREWARD` | 🟡 `BattlePassService` prototype (cấp + XP trận, thường/cao cấp) | C13 |
| Chiến Lệnh Leo Tháp / Hades / Chính tuyến | `activity/UIActivityFund.lua` (Activityid 1048, nhiều tầng) | ⬜ | C13 |
| Huy hiệu Thợ Săn (cấp danh hiệu theo nhiệm vụ chính) | `city/UIActivityHunter*`, `TAB_MainQuest` / `TAB_MainQuestAdv` (`brave_badge`) | ⬜ / 🟡 (nhiệm vụ chính đã có ở `OriginalMissionService`) | B3, C13 |

> Phần mở khóa bằng nạp tiền của Lệnh / Chiến Lệnh: ➖ — chỉ làm nhánh miễn phí, hoặc mở bằng KC (ghi QUY ƯỚC).

## 9. Hệ thống của bản mình không có trong bản gốc

Giữ lại hay bỏ là quyết định của chủ dự án.

- Codex prototype cũ.
- Tháp Hệ prototype (`/api/pve/faction-tower`).
- 19 tướng prototype (đã có kế hoạch gỡ D1–D2).

## 10. Giao thức có trong gốc nhưng client KHÔNG có giao diện → không làm

- `hearten_pb`.
- `inheritance_pb` (chỉ có `UIGuildInheritRank`).
- `exclusive_pb`: giao diện thật là `UIHeroUnique*` (Vũ khí độc quyền, E7).
- Các module liên server ở mục 8.

## 11. Phạm vi rà soát

- Đã đối chiếu đủ:
  - 30 lối vào `TAB_OpenShow`;
  - 9 chế độ `TAB_Adventure`;
  - tất cả thư mục `src/app/*`;
  - các nút của `UIMyHero`, `UIMyHeroBag`, `UIGuildHall`, `UIHookFunction`, `UICity`.
- Popup con (xác nhận, tips, chúc mừng…) không liệt kê riêng — làm kèm chức năng cha.
- 146 màn `activity/` và ~600 dòng `TAB_ActivityDescribe` gộp chung vào C11. Khi làm C11 phải lập danh sách riêng từng sự kiện.
