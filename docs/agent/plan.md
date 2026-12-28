# Plan: kiểm tra thiên phú Dị Phòng

NHÁNH GỐC: `v2-classic`. Hai task:
- `dpbe` → nhánh `task/dpbe`, worktree `../academy-arena-task-dpbe` (backend + test + tài liệu)
- `dpfe` → nhánh `task/dpfe`, worktree `../academy-arena-task-dpfe` (hiển thị FE)

Khảo sát của Gemini nằm ở `docs/agent/research.md`. Claude đã tự kiểm lại các điểm chính trên code và bảng gốc.

## Dữ liệu gốc (Claude đã tra trong APK, dùng làm chuẩn)
- `TAB_Item[1000949]` "Chip Dị Phòng", SkillID 10949, phân giải `{8028,1800}`.
- `TAB_Skill[6109491..6109494]`: bị động, script `"null"`, thuộc tính `{{127,200}}` / `400` / `600` / `800`. Bản gốc ghi nhầm tên cấp IV thành "Dị Phòng III"; dự án hiện tên IV là đúng ý, giữ nguyên.
- `TAB_Attribute[127]` "Phòng ST khác thường". Công thức giảm theo Q82: `1500 / (1500 + tổng điểm 127)`.
- Bổ Hoàn Thiên Sứ Sa Ngã `14181` / `14182`: `attributes [[12,500],[127,200]]` / `[[12,700],[127,280]]`.
- Tư Thế Vạn Giải `TAB_Skill[30111/30121/30211...]`: `{{127,100}}` (18★), `TAB_Skill[30112/30122/30212...]`: `{{127,200}}` (23★).

## Kết luận khảo sát
**Bản thân Dị Phòng chạy đúng.** Cấp I..IV cộng 200..800 điểm 127, chỉ tính một lần (`CombatUnit.getAbnormalGuard` qua `talentPrimary(ODD_GUARD)`). Lấy được cả từ Chip lẫn Ấn Ký; có cả hai thì lấy cấp cao nhất. Đội thủ, Viện Quân, quái và đội Toàn Dân đều có. Đòn giảm đủ cả Thiêu Đốt, Trúng Độc, Chảy Máu, Nội Thương, Lời Nguyền bộc phát và kích nổ. ST thường, ST thực và phản thương không bị giảm nhầm.

**Các lỗi Claude đã kiểm và xác nhận** đều nằm ở những nguồn điểm 127 khác, cộng chung với Dị Phòng:
1. **Thiên Sứ Sa Ngã (Bổ Hoàn 1418) bị cộng hai lần.** `OriginalHeroExpansionService.java:~531` đã cộng `skill.attributes()` (có 127) vào `expMap`. Từ đó `CombatTeamBuilderService.java:766` cộng vào `extra.abnormalGuard`, rồi vào `aura(ABN_GUARD)` qua `innate`. Sau đó `CombatUnit.java:1315-1319` lại cộng cứng 200/280 theo `aidLevel(1418)`. Kết quả: trong trận được 400/560 điểm, màn thuộc tính chỉ hiện 200/280.
2. **Tư Thế Vạn Giải mất phần 127.** `OriginalHeroStatCalculatorService.java:520` chỉ dùng `shape.abnormalDef()` để tính lực chiến, không cộng vào `bonusAttr`. Mà `bonusAttr` chính là phần đổ vào `extra` ở dòng ~586. Vì vậy 100/200 điểm không có trong trận lẫn trên màn hình.
3. **FE:** `battle.js:1767` mô tả `ABN_GUARD_UP` vẫn là câu tự viết theo kiểu trừ phẳng cũ. Đồ Giám Thiên Phú (`original-hero-popups.js:1091`) truyền tên "Dị Phòng IV", rồi `:104` nối thêm "Lv.4", nên tiêu đề lặp cấp. Lỗi này xảy ra với mọi thiên phú.

**Đồng ý với Gemini:** lỗi 1, lỗi 2, hai lỗi FE, và danh sách test còn thiếu.

**Không đồng ý hoặc để ngoài phạm vi:**
- Không tự sửa tay `describe` có chữ `nAnh` trong `original-items.json`. Lỗi này nằm ở 42 dòng của nhiều vật phẩm, do bộ xuất (`hvbv_original_tables.py`) đọc sai `\n`. Đây là việc riêng, cần chạy lại bộ xuất. Claude sẽ báo chủ dự án, không gộp vào task này.
- Lỗi cộng thừa `INNER_BLEED` legacy (`CombatUnit.java:~1875`) không liên quan Dị Phòng, chỉ ghi lại làm rủi ro.
- Không thêm `.withExtra` cho quái (`OriginalMonsterBattleService`): hiện chưa quái nào mang 127, nên đây là phòng xa, chưa cần.

---

## Task `dpbe`: sửa nguồn điểm 127 và thêm test luồng thật
**File được sửa:**
- `src/main/java/com/academy/arena/service/CombatUnit.java`: `getAbnormalGuard()` bỏ phần `aid` cộng cứng, chỉ còn `talentPrimary(TalentCode.ODD_GUARD) + aura(Stat.ABN_GUARD)`. Sửa javadoc cho khớp.
- `src/main/java/com/academy/arena/service/OriginalHeroStatCalculatorService.java` (~dòng 520): nếu `shape.abnormalDef() > 0` thì `bonusAttr.merge(127, (double) shape.abnormalDef(), Double::sum)`. Giữ nguyên phần lực chiến.
- `src/test/java/com/academy/arena/OriginalCurseMechanicTest.java:~193`: bỏ assert `aid(1418,2) → 280` trên `CombatUnit` trần. Thay bằng assert rằng `CombatUnit` có `aid(1418,2)` nhưng `extra.abnormalGuard = 0` thì `getAbnormalGuard() == 0`, để chốt điểm 127 chỉ đến từ thuộc tính.
- Test mới `src/test/java/com/academy/arena/service/OddGuardTalentOriginalTest.java` (`@SpringBootTest @Transactional`, H2). Đi đúng đường `OriginalHeroInstance → CombatTeamBuilderService → CombatUnit` như `OriginalHeroCombatTeamBuilderTest`, kiểm:
  a. Chip Dị Phòng IV → `getAbnormalGuard() == 800`, `getAbnormalTakenMultiplier() == 1500/2300`.
  b. Ấn Ký mang Dị Phòng II → 400. Chip I + Ấn Ký III → 600 (lấy cấp cao nhất, không cộng 800).
  c. Bản đội thủ `asEnemyCopy` giữ nguyên 800.
  d. Tướng Hỗn Loạn có Thiên Sứ Sa Ngã cấp 2 và không có Chip → đúng 280 (trước khi sửa là 560).
  e. Dùng chung một `CombatUnit` có Dị Phòng IV: tick `POISON`, `BLEED`, `INNER_BLEED` và `burstCurses(..., detonated=true)` đều giảm đúng tỉ lệ so với đơn vị không có Dị Phòng (cùng seed). Một đòn `computeDamage` thường không bị đổi.
  f. `TalentCode.ofMonsterSkill(6109491..6109494)` → `ODD_GUARD` cấp 1..4.
  g. Tư Thế Vạn Giải: một shape 18★ cộng 100 vào `extra.abnormalGuard`, shape 23★ cộng 200 (gọi thẳng `OriginalHeroStatCalculatorService` nếu dựng tướng 18★ quá phức tạp).
  Nếu không dựng được bằng API sẵn có thì được dùng helper trong các test hiện có, nhưng không sửa code chính chỉ để test cho dễ.
- `docs/BE_ORIGINAL_AUDIT.md`: thêm mục `3dd. Kiểm tra thiên phú Dị Phòng (2026-12-28)` ghi nguồn gốc, kết quả, hai lỗi đã sửa và tên test. Không cần quy ước mới.
- `PROJECT.md`: thêm 1 dòng vào mục "Đã code", sửa ngày cập nhật thành 2026-12-28.

**Tiêu chí xong:**
- Thiên Sứ Sa Ngã trong trận đúng 200/280. Vạn Giải cộng 100/200 vào 127, cả trên màn hình và trong trận.
- Test mới qua hết. `OriginalCurseMechanicTest`, `Talent48CombatTriggerTest`, `TalentDebuffAndDotRegressionTest`, `DisplayedGuardStatsTest`, `OriginalHeroCombatTeamBuilderTest` vẫn qua.
- `mvn -B test`: 0 Failures, 0 Errors.

**Lệnh kiểm tra** (Claude chạy, Java 21):
```
mvn -B test -Dtest='OddGuardTalentOriginalTest,OriginalCurseMechanicTest,Talent48CombatTriggerTest,TalentDebuffAndDotRegressionTest,DisplayedGuardStatsTest,OriginalHeroCombatTeamBuilderTest'
mvn -B test
```

---

## Task `dpfe`: sửa hiển thị
**File được sửa:**
- `src/main/resources/static/classic/screens/battle.js:~1767`: sửa `desc` của `ABN_GUARD_UP`. Ưu tiên câu gốc: tra `TAB_Buffer` / `TAB_Describe` có liên quan tới effect 146 / `buff_135` (bản sao ở `src/main/java/com/academy/arena/game/src/data/`). Nếu không có câu gốc thì dùng "Giảm theo tỉ lệ sát thương khác thường phải chịu." và ghi chú lại trong báo cáo.
- `src/main/resources/static/classic/screens/original-hero-popups.js:~1091`: Đồ Giám Thiên Phú truyền `name` không kèm số La Mã, vì `openNativeSkillTips` đã thêm "Lv.N". Không sửa dòng `:104`, để các màn khác giữ nguyên.
- `src/main/resources/templates/index.html`: tăng `v<N>` cache-bust.

**Tiêu chí xong:** tiêu đề popup trong Đồ Giám là "Dị Phòng Lv.4", không lặp cấp. Tooltip buff không còn ý "trừ phẳng". Không có chữ Hán hay `#C(`.

**Lệnh kiểm tra:**
```
node --input-type=module --check < src/main/resources/static/classic/screens/battle.js
node --input-type=module --check < src/main/resources/static/classic/screens/original-hero-popups.js
```
Sau đó Claude chạy server ở worktree để mở Đồ Giám Thiên Phú và xem ảnh chụp: 0 lỗi Console, 0 HTTP ≥ 400.

## Rủi ro
- Sửa lỗi 1 làm tướng Hỗn Loạn có Thiên Sứ Sa Ngã yếu đi một chút trước ST khác thường (đúng bản gốc). Sửa lỗi 2 làm tướng 18★/23★ mạnh lên một chút. Cả hai đổi cân bằng PvP.
- `describe` lỗi `nAnh` và `INNER_BLEED` legacy vẫn còn, ngoài phạm vi.
