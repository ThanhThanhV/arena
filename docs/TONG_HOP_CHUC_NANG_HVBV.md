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
| Túi | `UIBag` | ✅ | Đã tách hoàn toàn `/api/inventory` prototype khỏi màn Túi (100% `/api/original/bag`); đủ Mở Nhanh rương 3001, Ghép Nhanh mảnh tướng `I13`, chọn số lượng `UIBagUse`, bán 1 / bán nhanh trang bị gốc (`UIBagSellEquip`), thông số trang bị & chấm đỏ `I8` | B4 ✅, F07 ✅ |
| Ra Trận | `UIHook` | ✅ | Ải / treo máy / Tốc chiến / bản đồ (marker `herohead_<Icon>`) / lực chiến quái đồng nhất / 4 màn CSB (`UIHookPassReward`, `UIChapterRewardBox`, `UILineReward`, `UILevelRank`, `UIHookDropShow`); còn phần phụ mục 6 (`F50`) | F02 ✅, F03 ✅ |
| Mạo Hiểm | `UIAdventure` | 🟡 | Chỉ có Phó bản ngày (+ tab Boss prototype). Xem mục 3 | A1, C2, G1 |
| Guild | `UIGuildHall` | ✅ | BE gốc `OriginalGuildService` (`/api/original/guild/**`) + đủ 11 CSB gốc (Xây dựng 3 bậc, Sôi nổi 50 cấp `I2`, Lì xì giới hạn `10/ngày/loại`, PB Guild 150 chương + Buff `+2%/cấp` tối đa `+20%` + Càn quét + Mua thêm lượt + Thư kích sát/xếp hạng `TAB_Mail[10,11]` `I12` + chống nhận lặp chương Luật 2 #6, Thủ Lĩnh Bahamut 50 mốc, Kỹ năng & Tiệm Bang, Nhật ký, Xếp hạng `GUILD` `I11`, chấm đỏ `.cl-guild-dot` `I8`, `UIRule` Luật 2/3/24–27/41, dọn Guest `I10`) | C9 ✅, F24 ✅ |
| Thần Khí | `UIMagic` / `UIMagicSeal` / `UIMagicWish` / `UIMagicWishFight` / `UIMagicSmelt` | ✅ | BE gốc `OriginalArtifactService` (`/api/original/artifacts/**`, 5 Thần Khí `60001..60005`, Tăng cấp 1–70, Kỹ năng 1–16, Tinh Luyện 0–210, Thần Ấn `1024`, Đúc lại hoàn 100%, Giải Phong Ấn `TAB_ArtifactReopen` 46 bậc + Chúc Phúc `TAB_ArtifactBlessing` 181 bậc cộng `I2` & nâng cấp `I3` Tinh Luyện/Chúc Phúc tướng yếu nhất/+1 mục tiêu, Luyện Hóa `TAB_ArtifactSmelt` `I1`, Ain Grande 100 tầng `TAB_AinGrandeLevel` Q25, `I4` trên `UILine`, `I5` Type 76/77, dọn Guest `I10`) + FE đủ `UIRule` Luật 6/116/117 (live PASS) | C6 ✅, F22 ✅ |

## 2. Công trình Thành Chính (`TAB_OpenShow` Type 4) & icon cạnh phải (Type 1)

| Chức năng | Màn gốc | Mở ở cấp | Trạng thái | Ghi chú | Task |
|---|---|---|---|---|---|
| Cửa Hàng | `UIShopCentre` | 6 | ✅/🟡 | `TAB_Shop`/`TAB_Goods` gốc (Gemini) | A10 |
| Tiệm | `UIShop` | 2 | ✅/🟡 | như trên | A10 |
| Đấu Trường | `UIArena` / `UIArenaMain` | 8 | ✅ | BE gốc `OriginalArenaService` (`/api/original/arena/**`, 40 DropID `TAB_QualifyingReward`/`TAB_Thumbsup`, vé `1007` 15 KC, Danh Vọng `8009` Shop #5 `I9`, đồng bộ phòng thủ riêng `RANKDEF=6` `I4`/`I13`, tổng kết ngày/mùa chưa nhận gửi Thư `TAB_Mail[19,20]` `I12` & điểm mùa mới 70% tối thiểu 1000 chuẩn Luật 17, BXH `ARENA` `I11`, replay `I14`, dọn Guest `I10`) + FE `screens/arena.js` (`UIRule` Luật 17, `openShopBuyModal` 1–99 vé, `openRewardModal`, chấm đỏ `I8` tab & Thành Chính) | C1 ✅, F15 ✅ |
| Triệu Hồi | `UICall` / `UIObtain` | 1 | ✅ | `TAB_WildCatch`, pity, điểm | A11 |
| Triệu Hồi Hệ | `UIHighCall` | 18 | ✅ | `TAB_ProphetCrystal`/`Exchange` | — |
| Nghiên Cứu | `UIResearchChoice` / `UIResearch` | 6 | ✅ | BE gốc `OriginalHeroAwakeningService` (`/api/original-hero-progression/**`, Thức Tỉnh `HERO_UP_STAR` + Giải Ước hàng loạt `<=6★`, chặn khóa/`>=7★`/`pendingProphet`, khôi phục gốc Cộng Hưởng trước khi hoàn tài nguyên, đồng bộ `8015` `I1`, gỡ sạch `I13`, đếm `TYPE_DISMANTLE_HERO=25` `I5`) + FE `screens/research.js` đủ `UIRule` Luật 22 & Luật 23 | G2 ✅, F19 ✅ |
| Võ Đạo | `UISeverFightMain` (`martial/`) | 55 | ⬜ / ➖ | Đấu liên server — cân nhắc bản đấu với bot | G3 |
| Tháp Vô Tận | `UITower` → `UITowerChoice` | 15 | ✅ | Đủ 3 hệ tháp chuẩn canonical: **Tháp Vô Tận** (`UITower`/`UITowerMessage`, Luật 1), **5 Tháp Hệ** (`UITowerRace`, `/api/original/race-towers/**`, giới hạn hệ `I4`, Q12, BXH riêng `RACE_TOWER_2..6` `I11`, Luật 101/103), **Cung Hades** (`UITowerPurgatory*` + `UITowerPurShop` Shop #21/#22 kiểm tra sao `BuyStarMin`, 3★ mới càn quét, `incompleteLayers`, BXH `PURGATORY`, replay `TOWER` `I14`, Luật 54/55/68) | B1 ✅, C5 ✅, F13 ✅ |
| Đảo Di Tích | `UIIsland` (Mê cung, Duel Kingdom… `island/` 53 màn) | 80–90 | ⬜ | | G4 |
| Đúc | `UIEquip` | 1 | ✅ | Đủ 64 công thức `TAB_EquipComp` + Ghép lẻ (`ITEM_COMPOSE_EQUIPMENT`, `I5` Type 21) + Xem trước & Ghép nhanh đa tầng (`UIEquipSynthesizes`, `ITEM_AUTO_COMPOSE(_PRE)`) + Nung chảy trao `8001`/`8021` qua `OriginalRewardService` (`UIEquipSmelReward`, `ITEM_SMELT`, `I1`) + Lịch sử bền vững 50 bản ghi (`UIEquipRecord`, `ITEM_COMPOSE_LOG`, dọn Guest `I10`) + `UIRule` Luật 75/77/79 (live PASS) | G12 ✅, F18 ✅ |
| Tiếp Ứng | `UISupport` (`support/` 21 màn) | 45 | ⬜ | Hệ thống hỗ trợ / tinh linh, hảo cảm | G5 |
| Tầm Bảo | `UILucky` | 15 | ✅ | BE gốc `OriginalLuckyService` (`/api/original/lucky/**`, `TAB_Turntable` + `TAB_Turnbox` + `TAB_Drop`, reset vòng quay 0h `I7`, dọn Guest `I10`) + FE `screens/treasure.js` nối thẳng Cửa hàng Tầm Bảo Shop #7 (`8017`, `I9`) & chấm đỏ rương mốc `I8` | C7 ✅, F11 ✅ |
| Cộng Hưởng | `UIResonance` (`UIResonanceSelectHero`, `UIResonanceUnloads`, `UIResonanceIncrease`, `UIResonanceShow`) | 110 | ✅ | Hoàn chỉnh chuẩn APK (`ResonanceService`: 6 Chủ Tháp, `35` ô Đá `1014`/`500` KC, CD `24h` + xóa CD `100` KC, Tăng Biên Độ `340→440` `TAB_ResonanceLevel`/`Star`, Kế Thừa Trang Bị 6×3 `TAB_ResonanceEquipopen` `1171` + `UIResonanceShow` + bật/tắt Luật 108, tích hợp `I2`/`I3`/`I4`/`I8`/`I10`/`I13`/`F12`, Luật 21 & 108) | G6 ✅, F20 ✅ |
| Xuyên Không | `UIBackOff` | 40 | ✅ | BE gốc `OriginalHeroBackOffService` (`/api/original/backoff/**`, đủ `102` dòng `TAB_Return_1.lua` `7★..23★` & `TAB_Exchange_1.lua` `10★..23★`, chặn hoàn ảo Cộng Hưởng & `pendingProphet`, làm sạch `ResonanceSlot`/`OriginalModeLineup`/`Expansion` `I13`, Giải Ước Cao Cấp xóa `selectedLiberationShapeId` & tự gỡ Thiên Phú ô `>=1` chuẩn Luật 31 #3) + FE `screens/research.js` đủ `UIRule` Luật 29/30/31 | G2 ✅, F19 ✅ |
| Điện Anh Linh | `UIHeroUpload` | 110 | ✅ | BE gốc `OriginalHeroUploadService` (`/api/original/hero-upload/**`, công thức ô chuẩn APK `2 + floor(max(0, Lv-110)/5) + TAB_Vip[60007]`, `5★` tư chất `>=16`, chặn Hỗn Loạn/khóa/`pendingProphet`/mọi đội hình `I13`, tách Cộng Hưởng hoàn 100% tài nguyên + Búp Bê `10021..10025` `I1`, lưu `peakScore` cho 17 mốc thành tựu, Giáng Thế hỗ trợ Búp Bê/tướng 5★ cùng phe Luật 118 #4, dọn Guest `I10`) + FE `screens/hero-upload.js` (`UIRule` Luật 118, `openRewardModal`, xác nhận tải lên & chấm đỏ `I8`) | G6 ✅, F21 ✅ |
| Máy Dẫn Lực | `UIForceMain` / `UIForceEquip` (`orbment_pb`, `TAB_Orbment*`) | 80 | ✅ | 11 Máy Dẫn Lực, 7 ô mạch, 40 Bảo Thạch, 57 mốc sao (BE+FE+test PASS) | E5 ✅ |
| Xếp hạng | `UIRank` / `UIRankShow` / `UIRankReward` | 13 | ✅ | `RankService` (5 bảng máy chủ `POWER`/`CAMPAIGN`/`TOWER`/`ARENA`/`GUILD` + `123` mốc thưởng `TAB_RankReward` `50` KC `I1`, chấm đỏ `.cl-rank-dot` `I8`) | C12 ✅, F26 ✅ |
| Thư | `UIMail` / `UIMailReward` | 6 | ✅ | BE gốc `OriginalMailService` (`TAB_Mail` 114, `TAB_GlobleValue` 60/61, trao quà `I1`, API dùng chung `sendSystemMail(playerId, mailId, items)` `I12`, dọn Guest `I10`) + FE `UIMail`/`UIMailReward` CSB gốc (đã sửa UI-3 + chấm đỏ `I8` Thành Chính) | C3 ✅, A5 ✅, F05 ✅ |
| Bạn bè | `UIFriend` / `UIFriendFind` | 6 | ✅ | `SocialService` (`100` bạn `GV[116]`, quà bạn bè `TAB_Gift` `20× 8027` + `10K` Vàng qua `OriginalRewardService` `I1`, so tài lưu Video `SPAR`, chấm đỏ `.cl-friend-dot` `I8`) | C12 ✅, F26 ✅ |
| Video (phát lại) | `UIVideo` / `UIVideoRecords` / `UIVideoCollect` / `UIVideoShareTips` | 20 | ✅ | Tự ghi hình đủ 7 chế độ (Chiến Dịch, Phó Bản Ngày `INSTANCE`, Tháp/Hades, Đấu Trường, So Tài, Săn Boss, PB Bang — `I14`), lọc `Cùng cấp ±30` (`TAB_ReVideo`), Thích `+3.000` Vàng (`3/ngày`, `I1` + `openRewardModal`), Chia sẻ Thế Giới/Bang Hội (ẩn Bang khi chưa có Bang, cooldown `10s`/`5s`), Lưu Bộ sưu tập `20/20`, chấm đỏ `.cl-video-dot` Thành Chính (`I8`), dọn Guest (`I10`) (BE+FE+live PASS) | G7 ✅, F37 ✅ |
| Nhiệm vụ ngày | `UIDaily` | 6 | ✅ | `OriginalMissionService` kiểm toán đủ 46/55 `Type` gốc (gồm Arena `19/20/29/62/65/66`, Thần Khí `76/77`, PB Vàng/EXP `82`, Chiến Lệnh `93`, Bạn bè `80`, reset 0h I7, chấm đỏ I8); 9 `Type` chế độ chưa mở ghi danh sách chờ F38–F46 | B3 ✅, F04 ✅ |

## 3. Mạo Hiểm (`TAB_Adventure`)

| Chế độ | Màn gốc | Mở ở cấp | Trạng thái | Task |
|---|---|---|---|---|
| Phó bản ngày | `UIAdventureDaily` | 15 | ✅ | BE gốc (`/api/original/instances/**`, hỗ trợ càn quét theo `difficulty` & quét nhanh `all=true`, `I5` Type 10/82, reset 0h `I7`) + FE CSB `UIAdventureDaily` đủ 6 loại × 9 độ khó, huy hiệu `Đề xuất`, xác nhận mua lượt/Quét nhanh, `UIRule` Luật 5 và chấm đỏ `I8` trên tab & nút `Mạo Hiểm` (live PASS) | A1 ✅, F14 ✅ |
| Khiêu Chiến Giới Hạn | `UIAdventureTrial*` | 25 | ⬜ | G1 |
| Xâm Lược Xeno | `UIChampion*` | 30 | ⬜ | G1 |
| Thánh Điện Dũng Sĩ | `UITemple*` | 35 | ⬜ | G1 |
| Mê Cung Ảo Cảnh | `UIMazeLine` / `UIMaze*` | 40 | ⬜ | G1 |
| Tấn Công Thứ Nguyên | `UIReverse` | 60 | ⬜ | G1 |
| Mê Cung Bàn Cờ | `UIChess*` | 70 | ⬜ | G1 |
| Thế Giới Hỗn Loạn | `UIChaos*` | 78 | ⬜ | G1 |
| Trận Chiến Chén Thánh | `UIWar` | 110 | ⬜ | G1 |
| Tế Bảo Vật | `UITreasureFete` (nút trong Mạo Hiểm) | — | ⬜ | C7 |
| Săn Boss (Tấn Công Thứ Nguyên) | `TAB_BossLevel` / `TAB_BossLevelReward` (tab Săn Boss trong `UIAdventureDaily`) | — | ✅ BE gốc `OriginalBossService` (`/api/original/boss/**`, 6 bậc Kurumi, 11 mốc ST, đội hình riêng `DIMAENSIONAL=10` `I4`, BXH `BOSS` `I11`, tổng kết hạng ngày qua Thư `TAB_Mail[26]` `I12`, replay `BOSS` `I14`, Tiệm Tấn Công Shop #23 `8037` `I9`, dọn Guest `I10`) + FE nút `BXH Boss` / `Video` / `Tiệm TC`, xác nhận mua lượt KC, `openRewardModal` & Luật 33 | C2 ✅, F17 ✅ |

## 4. Anh Hùng (`UIMyHero` và các màn con)

| Chức năng | Màn / nút gốc | Trạng thái | Task |
|---|---|---|---|
| Dưỡng: lên cấp, đột phá | Panel_culture | ✅ | — |
| Trang bị 4 ô | Panel_equip | ✅ | — |
| Ấn Ký 2 ô | Panel_equip_sp, `UIEquipRune*`, `UITipsRunes`, `UIRuneRecast` | ✅ Chuẩn `TAB_Rune*` (icon `1401102..1401106`, đồng bộ `8028`, xem chi tiết `UITipsRunes` cả Túi & Tướng gốc, Đúc Lại & Lưu tức thì, Hợp Thành 3→1, Tinh luyện +1..+3 `TAB_RuneRefine`, dọn Guest `I10` & tự gỡ `I13`) | C10 ✅, F09 ✅ |
| Totem (ô thẻ trên tướng) | Panel_card → `UICardRaise*`, `UICardSelect`, `UICardRaiseSell`, `totem_pb`, `TAB_Totem*` | ✅ 16 Thẻ Tarot / 800 cấp / 48 phẩm chất (cộng dồn `Lv.1..lv` + `Grade 1..g` chuẩn `UICardRaise:att` `I2`, tính duy nhất toàn đội Luật 86 #2 chuyển thẻ giữ nguyên Lv/Bậc, `TOTEM_RESOLVE` `/totem/reset` hoàn 100% vật liệu `1038/1039/8001` `I1`, Luật 86, `I13` & `I10` PASS) | E3 ✅, F28 ✅ |
| Stand | Panel_stand → `UIStand*`, `stand_pb`, `TAB_Stand*` | ✅ 9 Stand / 201 cấp / 45 bậc / 6 hạng lục giác (BE+FE+test PASS) | E6 ✅ |
| Máy Dẫn Lực trên tướng | Panel_force → `UIForceEquip*`, `orbment_pb`, `TAB_Orbment*` | ✅ 11 Máy / 7 lỗ mạch / 40 Bảo Thạch (BE+FE+test PASS) | E5 ✅ |
| Thức Tỉnh 1★→13★ | Panel_star_up, `UIMyHeroUp`, `UIMyHeroStarUP` | ✅ (cần kiểm trên trình duyệt) | A7, A12 |
| Thiên Phú | Panel_gift, `UIMyHeroGift`, `UIMyHeroSkillUp`, `UIMyHeroSkill` | ✅ Chuẩn `TAB_LearnSkill` (49 chip `1000901..1000949` `I1`, Lĩnh hội / Thăng cấp Lv.1→4 `10K/20K 8028` & `100` Đá `1057` / Quên kỹ năng `50` KC hoàn `8028`, Luật 40 & 45, chỉ số `I2`, hợp nhất bậc cao nhất với Ấn Ký trong `CombatUnit` `I3`, tự gỡ `I13` & dọn Guest `I10`) | C10 ✅, F10 ✅ |
| Bảo Khí | Panel_treasure, `UITipsTreasure`, `UIMyHeroTreasureList`, `UITreasureWash` | ✅ Chuẩn `TAB_Treasure*` (576 dòng / 12 bộ, icon `item_101..112xxx`, Tẩy luyện xem trước & Lưu `TREASURE_WASH`/`REPLACE`, Hợp thành 3→1 `SYNTHESIS`, Hoán đổi bộ `EXCHANGE` 100 KC, Phân giải `1059` `I1`, chỉ số + bộ `I2`, tự gỡ `I13`, dọn Guest `I10` & Luật 74) | C10 ✅, F11 ✅ |
| Giải Phóng 13★→23★ | Button_next, `UIMyHeroNextRasie`, `UIMyHeroNextUp`, `UIMyHeroNextSelect` | ✅ BE+FE chuẩn `TAB_ElevateStar` 13–23★ (4 Hồn Hỏa + đột phá 18★ Linh Nguyệt MaxLv 360 & 23★ Thánh Nhật MaxLv 390, 18 Tư Thế `HERO_STAR_SHAPE` `I2`, phôi/Búp Bê `1023`/khóa/tự gỡ `I13`, mốc Cộng Hưởng tham chiếu `360/390` loại `ResonanceSlot`, Luật 105) | E1 ✅, F12 ✅ |
| Đúc Hồn (≥10★) | Button_soul, `UIEquipSoul*` | ✅ BE+FE chuẩn `TAB_Forge*` (A13) | A13 ✅, E7 ✅ |
| Bổ Hoàn | Button_aidproject, `UIAidProject*` | ✅ 97 tướng / 168 nút `TAB_AidProject` (BE+FE+test PASS) | E7 ✅ |
| Tùy tùng | Button_follow, `UIMyHeroFollower*` | ✅ 7 bậc / 29 dòng ngẫu nhiên `TAB_Follower*` (BE+FE+test PASS) | E7 ✅ |
| Vũ khí độc quyền | Panel_hero_unique, `UIHeroUniqueRaise` | ✅ 47 vũ khí / 450 cấp / 282 bậc `TAB_Exclusive*` (BE+FE+test PASS) | E7 ✅ |
| Tái sinh | Button_rebirth, `UIMyHeroRebirth` | ✅ | — |
| Skin | `UIMyHeroSkin` | ✅ | — |
| Khóa tướng | Button_lock | ✅ (mới) | A12 |
| Bình luận / Chia sẻ | Button_comment / Button_share | ➖ (cần server cộng đồng) | — |
| Đồ Giám | `UIHandbook` / `TAB_Biography` | ✅ CSB `UIHandbook` gốc + 95 tiểu sử & thưởng `TAB_Biography` (`I1`, chấm đỏ `I8` tab Thư Viện & Tiểu sử) | B2 ✅, F08 ✅ |
| Túi tướng: Thư viện / Thời trang / Đội hình | `UIMyHeroBag` (Button_library / Button_fashion / Button_form) | 🟡 | A10 |
| Thánh Đường (Thánh Vật) | `UIMyHeroBag` Panel_sacristy, `UIMyHeroSacristy*`, `hallow_pb`, `TAB_Hallows*`/`TAB_HallowStrengthen` | ✅ 6 Thánh Văn (Tăng cấp, Tiến bậc + Cài lại `200` KC hoàn 100% `1030/1031`, Cường hóa + Ánh Sáng Đa Sắc, 80 mốc nhiệm vụ `I1`, Hỗn Loạn `race=7` tự bình quân 5 hệ & không buff lặp toàn đội Luật 102 #5, truyền đủ 9 thuộc tính APK vào `I2` & dọn Guest `I10` PASS) | E2 ✅, F29 ✅ |
| Hảo Cảm (tặng quà tướng) | `UIMyHeroBag` nút `♥ Hảo Cảm` → `UIMyHeroFavor*`, `favour_pb`, `TAB_HeroFavor*`, `TAB_PlayerFavorLv` | ✅ 11 cấp / 15 quà / 85 thoại / 100 cấp Mị Lực (đủ `extraAttributes` mỗi 10 cấp Luật 96 #2 vào `I2`, `openRewardModal` `I1`, Luật 96 & dọn Guest `I10` PASS) | G11 ✅, F30 ✅ |
| Hỗ trợ đổi tướng (Chiến Xa) | `UIMyHeroBag` nút Chiến Xa → `bag/UIMyHeroHelp*`, `SUPPORTVEHICLE_*`, `TAB_SupportUpgrade` (111 cấp) + `TAB_SupportReform` (11 bậc) | ✅ Cường hóa Lv.0..110 (`1148/8001`), Cải tạo 10 giai đoạn Thần Giáp Cơ (`1149/1148`) với xác suất + tích lũy may mắn Luật 100 #4, cộng thẳng `I2` toàn đội, Luật 100 & dọn Guest `I10` PASS | G11 ✅, F30 ✅ |
| Điều trả / Giải tán | (gốc: xem `UIMyHeroBag`, `UIBagSellHero`) | 🟡 | A13 |

## 5. Guild (`UIGuildHall` mở ra)

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Tạo / vào / rời, danh sách | `UIGuildCreate` / `UIGuildList` / `UIGuildMain` | ✅ | Đầy đủ tạo/vào/rời, danh sách, thông báo, đổi tên | C9 ✅ |
| Xây dựng / cống hiến | `UIGuildBuild` | ✅ | 3 bậc `TAB_GuildBuild` (`20K Vàng` / `100 KC` / `300 KC`) + đồng bộ `8007` | C9 ✅ |
| Kỹ năng Guild | `UIGuildSkill` | ✅ | Nâng/đặt lại kỹ năng, ghi tiến độ Sôi nổi #2 | C9 ✅ |
| Boss Guild (Thủ Lĩnh Guild) | `UIGuildBoss*` | ✅ | 10 bậc `TAB_GuildBossLevel` (Spine Bahamut) + 50 mốc `TAB_GuildBossReward` | C9 ✅ |
| Tiệm Guild | `UIShopCentre` | ✅ | Ghi tiến độ Sôi nổi #4 | C9 ✅ |
| Phó bản Guild | `UIGuildCopies*` | ✅ | 150 chương `TAB_GuildLevel` + Buff PB Guild (`20` KC, `+2%/cấp`, tối đa `+20%`) + Càn quét (`Button_raiding`) + Mua thêm lượt (`Panel_buy`, tối đa 2/ngày) + Thư `TAB_Mail[10,11]` `I12` + Luật 2 | C9 ✅, F24 ✅ |
| Hoạt động Guild (Sôi nổi) | `UIGuildActive*` | ✅ | 8 nhiệm vụ `TAB_GuildActive` + 50 cấp `TAB_GuildMembersLv` (+Công/+HP toàn đội `I2`) | C9 ✅, F24 ✅ |
| Lì xì Guild | `UIGuildRed` | ✅ | 3 loại `TAB_GuildRedEnvelope` (`32/33/34`) Phát & Mở Lì xì + giới hạn `10 lần/loại/ngày` (Luật 41 #6) | C9 ✅, F24 ✅ |
| Nhật ký / Thông báo / Đổi tên / Xếp hạng | `UIGuildLog` / `UIGuildNotice` / `UIGuildRename` / `UIGuildRank` | ✅ | Đã nối nút `Nhật ký` (`UIGuildLog`) trên `UIGuildHall` | C9 ✅ |
| Bang chiến / Đấu giá | `UIGuildWar*` / `UIGuildAuction*` | ➖ (liên server) | — |

## 6. Ra Trận (`UIHook`) – phần phụ

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Ải, treo máy, Tốc chiến, rương chương, bản đồ | `UIHook` / `UIHookReward` / `UIFastFighting` / `UIChapterRewardBox` / `UIMap` | ✅ | A3, A4 |
| Bày trận + trận pháp | `UILine` / `UILineArray` | ✅/🟡 (đội trống lấy tướng prototype) | A2 |
| Thám Hiểm / phái cử (= Bounty của mình) | `UIRisks` / `UIRisksDispatch` (mở từ Thành Chính & Mạo Hiểm), `adventure_pb`, `TAB_AdventureMission`/`AdventureType`, Điểm Lịch Luyện 8003 giới hạn theo `TAB_RoleExp.RiskValueLimit` | ✅ BE gốc `OriginalRisksService` (`/api/original/risks/**`, Q16, `I1`/`I5`/`I7`/`I10`/`I13`, trần `RiskValueLimit` treo máy Luật 14 #6) + FE CSB `UIRisks`/`UIRisksDispatch` (Luật 14, `UISureAgain`, chấm đỏ `I8` live PASS) | C8 ✅, F16 ✅ |
| Quà vượt ải / quà đội hình / xếp hạng ải | `UIHookPassReward` / `UILineReward` / `UILevelRank` | 🟡 cần kiểm (quà vượt ải có trong `/api/original/chapter`) | G8 |
| Thợ Săn | `UIHookHunter*` | ⬜ | G8 |
| Ant-Man | `UIHookAntMan*` | ⬜ | G8 |
| Cấp thế giới | `UIWorldLv` (`TAB_RoleWorldLv`) | ✅ (BE `/api/original/world-level` + FE trên `UIHook`, live PASS) | G8 🟡 |
| Phần thưởng offline | `UIOffLine` | ⬜ (đang gộp vào treo máy) | G8 |
| Mạnh hơn (gợi ý & Đội hình đề xuất) | `UIStronger` (4 tab) / `UIStrongerRefer` (`TAB_Stronger*`, `TAB_RecommendLineup`) | ✅ (BE `/api/original/stronger` + FE trên `UIHook` & `UIMyHeroBag`, live PASS) | G8 🟡 |

## 7. Sự kiện / Phúc lợi / Nhân vật

| Chức năng | Màn gốc | Trạng thái | Task |
|---|---|---|---|
| Phúc lợi: điểm danh, quà online, Giftcode | `UIWelfareTitle*` / `UIWelfareTitleSign` | ✅ Điểm danh 30 ngày + 7 rương tích lũy `TAB_SigninReward` (`/api/original/signin`, I1/I5/I7), Quà Online `TAB_HangupTime`, Quà VIP 0..21 (Q9/Q10, UI-1/UI-5 đã sửa), Giftcode, chấm đỏ `I8` | A5 ✅, C4 ✅, F06 ✅ |
| Quà VIP | `UIWelfareTitle` / `TAB_Vip` / `TAB_VipPrivilege` | ✅ BE gốc `OriginalVipService` (22 mốc VIP 0–21, SVIP=18) + FE tab Quà VIP (kiểm thử live PASS) | C4 ✅ |
| Quà 8 ngày / 7 ngày | `UIActivityEight` / `UISevenDays` | ✅ | BE gốc `/api/original/activity/eight-days/**` + FE `UIActivityEight` gắn thanh `UICityActivity` (tặng Asuna 5★ Ngày 2 & Rem 5★ Ngày 8) | C11 ✅ |
| Huy hiệu Thợ Săn + Chiến Lệnh gốc | `UIActivityHunter` / `UIActivityFund` | ✅ | BE gốc `/api/original/activity/**` (`TAB_MainQuest` 32 bậc + `TAB_MainQuestAdv` 125 nhiệm vụ + Chiến Lệnh 30 bậc Thường/Cao Cấp) + FE `screens/activity.js` | C13 ✅ |
| Mua vàng | `UIGold` | ✅ | A5 (UI-4) |
| Quà mở hệ thống mới / quà lên cấp | `UIOpenSystem` (`TAB_OpenSystem.OpenReward`) / `UILevelRewardBox` / `UIPlayerLevelUp` | ⬜ | G12 |
| Hồ sơ nhân vật: đổi tên, khung đầu, cài đặt | `UISpace` / `UISpaceFigure` / `UISpaceSetUp` / `UILogin` | ✅ | Đổi tên, chọn AVA / `54` Khung AVA `TAB_RoleHeadFrame` (Q28) / Hình tượng `TAB_RoleModel` / Tôn hiệu chuẩn CSB `UISpaceFigure`, Cài đặt âm thanh/hướng dẫn/tài khoản | G9 ✅, F26 ✅ |
| Chat | `UIChat` | ✅ | Kênh Thế giới / Bang hội / Hệ thống, avatar thật `senderAvatar`, câu chào nhanh `Button_look`, thẻ chia sẻ `[REPLAY:<id>]`, hook nhiệm vụ `TYPE_WORLD_CHAT=104` (`I5`) | C12 ✅, F26 ✅ |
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
| Duel Disk (đĩa đấu: cấp, bậc, ô, kỹ năng trong trận) | `dueldisk_pb`, `TAB_Dueldisk{Open,Level,Grade,Hole,Story}`, `fight/Dueldisk.lua` | ✅ Hoàn chỉnh chuẩn APK (`OriginalDuelDiskService`: 8 bậc, 240 cấp, 4 ô, `computeTeamAura` `I2`, kỹ năng thẻ trận đấu `I3`, chấm đỏ `I8`, Luật 88/89) | E4 ✅, F23 ✅ |
| Thẻ Bài: giám định, khảm, tháo, lên sao, tiến hóa, phân giải, bán, khóa | `card_pb` (`CARD_IDENTIFY*`, `CARD_UP_STAR`, `CARD_LOCK`…), `TAB_DuelCard` (145 thẻ / 19 họ), `TAB_DuelCardonce`, `TAB_SimpleShop[3501]`; màn `bag/UIDuelCard*`, `UIMyHeroBag` (`Button_identify`) | ✅ Hoàn chỉnh (`CARD_LOCK` bảo vệ phân tách đơn/hàng loạt & chuyển khóa khi lên sao, mua Thẻ Di Tích `3501` `1.8M` Vàng × `12/ngày` reset 0h `I7`, hoàn `1144` khi phân tách Kính Toái) | E4 ✅, F23 ✅ |
| Ủy thác thẻ | `TAB_DuelcardEntrust*` | ✅ Đã tích hợp 3 gói giám định `3501..3503` kèm bảo hiểm Atem `FloorNum=10` trên `UIDuelCardIdentify` | E4 ✅, F23 ✅ |
| Đấu thẻ (cấp đấu) | `TAB_DuelLevel` (330), `TAB_DuelGrade`, `TAB_DuelgradeFloor`, `TAB_DuelAssistance` | ⬜ | E4 |

## 8c. Lệnh / Chiến Lệnh (= Battle Pass của mình)

| Chức năng | Gốc | Trạng thái | Task |
|---|---|---|---|
| Lệnh Thợ Săn / Chiến Lệnh Anh Linh | `activity/UIActivityFund.lua` (`MSG_ACTIVITY_ONREWARD`, Luật 59) | ✅ Hoàn chỉnh chuẩn APK (`OriginalActivityService`: 30 bậc Thường + Cao Cấp mở bằng `1.280` KC, `openRewardModal`, `UIRule` Luật 59, chấm đỏ Thành Chính `I8`) | C13 ✅, F25 ✅ |
| Chiến Lệnh Leo Tháp / Hades / Chính tuyến | `activity/UIActivityFund.lua` (Activityid 1048, nhiều tầng, Luật 55) | ✅ Hoàn chỉnh 3 tuyến mốc tiến độ thật (`CAMPAIGN` Chính Tuyến / `TOWER` Leo Tháp / `HADES` Lệnh Bài Hades — 10 mốc Thường + Cao Cấp `980` KC Q26, `I1`/`I5`/`I8`/`I10`) | C13 ✅, F25 ✅ |
| Huy hiệu Thợ Săn (cấp danh hiệu theo nhiệm vụ chính) | `city/UIActivityHunter*`, `TAB_MainQuest` (32 bậc) / `TAB_MainQuestAdv` (125 nhiệm vụ) / `TAB_RoleHead[104..106]` | ✅ Hoàn chỉnh (`OriginalActivityService` nối đủ hook `I5`: `57/80/104/106/114/115`, mở Avatar Gon/Kurapika/Hisoka, nút Đi ngay `jumpId`, chấm đỏ `I8`) | B3 ✅, C13 ✅, F25 ✅ |

> Phần mở khóa bằng nạp tiền của Lệnh / Chiến Lệnh: ➖ — chỉ làm nhánh miễn phí, hoặc mở bằng KC (ghi QUY ƯỚC).

## 9. Hệ thống của bản mình không có trong bản gốc

Giữ lại hay bỏ là quyết định của chủ dự án.

- Codex prototype cũ.
- Tháp Hệ prototype (`/api/pve/faction-tower`).
- 19 tướng prototype (đã có kế hoạch gỡ D1–D2).
- Tối ưu hiệu năng PERF-2 (không đổi chức năng): throttle backfill tài khoản 30 s, FlushMode.MANUAL khi dựng đội hình nhiều người chơi, index `player_id`, cache tĩnh trình duyệt — xem `QUY ƯỚC Q27` trong `BE_ORIGINAL_AUDIT.md`.

## 10. Giao thức có trong gốc nhưng client KHÔNG có giao diện → không làm

- ~~`hearten_pb`~~ — **đính chính 2026-12-19:** chính là Tiếp Ứng (`support/`, xem `DANH_SACH_TINH_NANG_GEMINI.md` F47).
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
