# Skill 04 — Viết BE cho chức năng gốc (catalog → state → service → controller → test)

Chỉ làm sau khi bảng logic gốc (skill 02) đã được duyệt. Đặt tên theo mẫu `Original<Module>...`.

## File mẫu để copy (đọc trước khi viết)
| Lớp | Mẫu |
|---|---|
| Catalog | `domain/catalog/OriginalPveCatalog.java` |
| Entity trạng thái | `domain/entity/OriginalPveState.java` + `repository/OriginalPveStateRepository.java` |
| Service | `service/OriginalPveService.java` (tháp, phó bản, Cung Hades) |
| Controller | `controller/OriginalPveApiController.java` |
| Trao/trừ vật phẩm | `service/OriginalRewardService.java`, `service/OriginalDropService.java` |
| Đánh quái | `service/OriginalMonsterBattleService.java` |
| Tướng / phôi / khóa | `service/OriginalHeroAwakeningService.java` |
| Dọn Guest | `service/GuestCleanupService.java` |
| Test | `src/test/java/com/academy/arena/OriginalPveApiIntegrationTest.java` |

## 1. Catalog (đọc JSON gốc)
```java
@Component
public class OriginalRisksCatalog {
    public static final String RESOURCE = "classpath:static/classic/data/original-risks.json";
    public record Mission(int id, int type, int costPoint, int minutes, int dropId) { }
    private final Map<Integer, Mission> missions = new TreeMap<>();

    public OriginalRisksCatalog(ObjectMapper mapper, ResourceLoader loader) {
        try (var in = loader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            for (JsonNode m : root.path("missions")) { /* map đúng cột đã xuất ở skill 03 */ }
        } catch (IOException e) { throw new IllegalStateException("Thiếu " + RESOURCE, e); }
    }
    public Mission mission(int id) { ... }
}
```
- Javadoc ghi rõ bảng gốc nào, cột nào.
- Không chứa số tự đặt. Hằng số QUY ƯỚC để ở service với comment `// QUY ƯỚC Qn`.

## 2. Entity trạng thái theo người chơi
- Bảng **mới** `original_<module>_states`: `@Version Long version`, `player_id` unique.
- Cột mới có `columnDefinition` mặc định (`"integer default 0"`) để `ddl-auto=update` không vỡ dữ liệu cũ.
- Dữ liệu lồng nhau → cột `@Lob String` chứa JSON (xem `instances` trong `OriginalPveState`).
- Ngày reset → cột `LocalDate resetDate`, so với `GameTime.today()`.
- Repository: `findByPlayerId(Long)`, `deleteByPlayerId(Long)`.
- **Đăng ký xóa Guest:** thêm setter `@Autowired(required = false)` trong `GuestCleanupService`, gọi `deleteByPlayerId` ở nơi xóa các repo gốc khác (tìm `originalPveStateRepo`).

## 3. Service — khung chuẩn
```java
@Transactional
public ResultDto start(int missionId) {
    PlayerProfile p = playerRepo.findByIdForUpdate(bootstrap.getOrCreateDefaultPlayer().getId())
            .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    OriginalRisksState st = stateOf(p.getId());           // tạo mới + reset theo GameTime.today()
    // 1) Kiểm tra y như client gốc (cấp, vật phẩm, lượt, khóa) — câu lỗi theo TAB_Describe
    if (p.getPlayerLevel() < OPEN_LV) throw new IllegalStateException("...");
    // 2) Trừ chi phí
    rewards.addStack(p.getId(), 8003, -cost);              // hoặc p.setGems(...) với 8002
    // 3) Xử lý + lưu trạng thái
    // 4) Thưởng: rewards.grant(p, drops.roll(dropId, new Random(seed))).items()
    playerRepo.save(p);
    stateRepo.save(st);
    return new ResultDto(...);
}
```
- **Luôn** khóa người chơi bằng `findByIdForUpdate` trong method ghi.
- Lỗi nghiệp vụ: `IllegalStateException` (trạng thái) / `IllegalArgumentException` (tham số sai). `ApiExceptionHandler` đã map.
- **Có chiến đấu PvE:** gọi `OriginalMonsterBattleService.fight(...)` như `OriginalPveService.towerChallenge()`. Trả `BattleReportDto` trong DTO để FE phát lại bằng `playBattle`.
- **Có nhiệm vụ liên quan:** ghi tiến độ qua `OriginalMissionService` (xem task B3).
- DTO là `record` lồng trong service (như `OriginalPveService.TowerDto`).

## 4. Controller
```java
@RestController
@RequestMapping("/api/original/risks")
public class OriginalRisksApiController {
    private final OriginalRisksService service;
    ...
    @GetMapping public OverviewDto overview() { return service.overview(); }
    @PostMapping("/{id}/start") public ResultDto start(@PathVariable int id) { return service.start(id); }
}
```
- Javadoc mỗi endpoint ghi message gốc tương ứng (`/** MSG_ADVENTURE_START_REQ */`).

## 5. Test tích hợp (bắt buộc)
Theo mẫu `OriginalPveApiIntegrationTest` (MockMvc + `MockHttpSession` + `csrf()`):
1. **Catalog khớp bảng gốc:** assert 2–5 con số chép thẳng từ `TAB_*`.
2. **Luồng thành công:** gọi API, kiểm tra trạng thái và vật phẩm thay đổi đúng số trong bảng.
3. **Luồng bị từ chối:** thiếu cấp / vật phẩm / lượt → HTTP 4xx (409 hoặc 400).
4. **Reset ngày** (nếu có).

Bạn không chạy được test: viết cẩn thận, CI GitHub sẽ chạy `mvn -B test` khi mở PR. Đọc kết quả CI và sửa.

## 6. Ghi tài liệu
- `docs/BE_ORIGINAL_AUDIT.md`: bảng logic (đã duyệt), QUY ƯỚC mới, đổi trạng thái module trong bảng "Bảng đối chiếu 90 module".
- `docs/TONG_HOP_CHUC_NANG_HVBV.md`: đổi ký hiệu trạng thái của chức năng.
