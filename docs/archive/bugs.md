# Bugs & Technical Debt — v1.0

> Audit baseline: branch `v1.0`, commit `a4c8dd8fba7fdc152195a9fb3976ac8ead973a1c` (`update v1.0`).
>
> Scope: source-level review of the v1.0 branch. Items below are findings to verify/fix; no production runtime or browser E2E execution was performed during this audit. Severity is an engineering priority, not a confirmed user-impact incident.

## Summary

| ID | Priority | Area | Finding | Status |
|---|---|---|---|---|
| BUG-01 | P1 | Guest lifecycle / cleanup | Guest may be purged based on AFK claim timestamp rather than actual activity | Fixed (`lastActiveAt` tracking) |
| BUG-02 | P1 | Guest lifecycle / data integrity | Guest purge does not clean all player-owned data repositories | Fixed (added Sigil, Relic, DuelDisk, DuelMonster cleanup) |
| BUG-03 | P1 | Registration / concurrency | Registration and Guest cleanup can race | Fixed (`PESSIMISTIC_WRITE` row lock serialization) |
| BUG-04 | P1 | Economy / configuration | Starter test economy is enabled in the default application configuration | Fixed (`ACADEMY_STARTER_TEST_MODE:false` default; `true` only in test resources) |
| BUG-05 | P2 | Formation | Duplicate slot assignments are not rejected explicitly | Fixed (`seenSlots` duplicate rejection -> 400) |
| BUG-06 | P2 | Summon / product rules | Duplicate-hero behavior differs from the backlog description | Fixed (aligned `BACKLOG.md` & `README.md` to real-copy summon + manual split rule) |
| BUG-07 | P3 | Catalog / documentation / tests | Hero count is inconsistent across catalog, backlog, README and a test method name | Fixed (aligned all to 17 heroes) |

---

## P1 — High priority

### BUG-01 — Guest cleanup can classify an active player as stale

**Area:** Guest lifecycle  
**Relevant files:**
- `src/main/java/com/academy/arena/service/GuestCleanupService.java`
- `src/main/java/com/academy/arena/repository/PlayerProfileRepository.java`
- `src/main/java/com/academy/arena/service/AfkService.java`

**Finding**

The stale-Guest lookup uses `lastAfkClaimAt` as its activity signal. That timestamp represents AFK reward collection, not general player activity. A Guest can continue playing while not claiming AFK rewards and still be selected by cleanup after the configured inactivity window.

**Impact**

Potential deletion of a Guest profile and its progress while the player is still using the game.

**Recommended fix**
- Track a dedicated `lastActiveAt` timestamp and update it on meaningful authenticated Guest activity, or use another reliable session/activity signal.
- Base stale cleanup on that signal, not AFK reward collection.
- Add tests for an active Guest who has not claimed AFK rewards during the cleanup window.

### BUG-02 — Guest purge does not cover all player-owned records

**Area:** Guest lifecycle / referential integrity  
**Relevant files:**
- `src/main/java/com/academy/arena/service/GuestCleanupService.java`
- `src/main/java/com/academy/arena/repository/SigilRepository.java`
- `src/main/java/com/academy/arena/repository/RelicRepository.java`
- `src/main/java/com/academy/arena/repository/DuelDiskProfileRepository.java`
- `src/main/java/com/academy/arena/repository/DuelMonsterRepository.java`

**Finding**

The cleanup flow does not explicitly purge all player-owned records. The audit identified at least the Sigil, Relic, Duel Disk profile and Duel Monster repositories as missing from the cleanup sequence.

**Impact**

Orphaned records may remain after the owning Guest profile is removed. Equipment references may also point to deleted hero instances, depending on entity constraints and deletion behavior.

**Recommended fix**
- Enumerate every entity/table keyed by `playerId` and every dependent relation.
- Delete in foreign-key-safe order inside one transaction, or implement and verify appropriate cascading constraints.
- Add an integration test that seeds all player-owned record types, purges the Guest, and verifies that no orphan remains.

### BUG-03 — Guest registration can race with scheduled cleanup

**Area:** Registration / concurrency  
**Relevant files:**
- `src/main/java/com/academy/arena/service/PlayerBootstrapService.java`
- `src/main/java/com/academy/arena/service/GuestCleanupService.java`
- `src/main/java/com/academy/arena/domain/entity/UserAccount.java`

**Finding**

Registration and cleanup perform eligibility checks and mutations through separate flows. The bootstrap flow's session-level lock is not shared by the cleanup flow. The audit also found `UserAccount.playerId` represented as a scalar rather than an entity relationship that itself guarantees the referenced profile exists.

**Impact**

If registration and cleanup overlap, cleanup may remove a profile after registration has checked it but before the account is safely established, potentially leaving an account referencing a missing profile.

**Recommended fix**
- Serialize registration and cleanup for the same player/profile using a shared locking strategy, or use database-level locking/conditional updates.
- Add a foreign key for `UserAccount.playerId` where compatible with the data model.
- Make the registration/cleanup transaction ordering explicit.
- Add a deterministic concurrency integration test. Treat this finding as a race risk until reproduced or ruled out.

### BUG-04 — Test starter economy is enabled by default

**Area:** Economy / environment configuration  
**Relevant file:** `src/main/resources/application.properties`

**Finding**

The default application configuration sets:

```properties
academy.starter.test-mode=true
```

The test-mode starter grant provides very large quantities of currencies and progression resources (including 1 billion values for several core resources).

**Impact**

A normal run using the default configuration can start new players with test resources. This invalidates economy/balance evaluation and is unsafe if the configuration is used for a shared or production-like environment.

**Recommended fix**
- Default test mode to `false` in the normal application configuration.
- Enable it explicitly in test-only configuration/profile.
- Add a configuration test asserting the normal profile does not grant test resources.

---

## P2 — Functional behavior / specification

### BUG-05 — Formation update does not explicitly reject duplicate slot indexes

**Area:** Formation  
**Relevant file:** `src/main/java/com/academy/arena/service/FormationService.java`

**Finding**

The assignment map is populated with `assignedBySlot.put(idx, heroId)` without first rejecting an already-used slot index. A later assignment can overwrite an earlier assignment. The used-hero validation may also consider assignments that are subsequently overwritten.

**Impact**

Malformed requests can produce silent slot overwrites or inconsistent validation results instead of a clear validation error.

**Recommended fix**
- Validate that each requested `slotIndex` is unique before building the final formation.
- Validate hero uniqueness against the normalized final assignment set.
- Add tests for duplicate slots, duplicate heroes, and a request where a later assignment overwrites an earlier one.

### BUG-06 — Duplicate summon behavior differs from the backlog requirement

**Area:** Gacha / summon  
**Relevant file:** `src/main/java/com/academy/arena/service/SummonService.java`

**Finding**

The backlog description says duplicate heroes are automatically converted into shards. The current service creates another `HeroInstance` for an already-owned hero and reports `shardsGained = 0`. The existing test name `summonCreatesRealCopiesAndSplitToShardsEnforcesAllFourRules` indicates the implementation may intentionally retain duplicate copies for later use.

**Impact**

The implementation, test intent and product requirement are not aligned. This is a product-rule discrepancy; do not change the implementation until the intended duplicate-hero rule is confirmed.

**Recommended resolution**
- Confirm whether duplicates should become shards immediately or remain as separate hero instances for progression/material use.
- Update the backlog and tests to the approved rule.
- If immediate conversion is required, implement it and test shard conversion, ownership count and summon result reporting.

### BUG-07 — Hero count is inconsistent across source and documentation

**Area:** Catalog / documentation / tests  
**Relevant files:**
- `src/main/java/com/academy/arena/domain/catalog/GameCatalog.java`
- `BACKLOG.md`
- `README.md`
- `src/test/java/com/academy/arena/GameApiIntegrationTest.java`

**Finding**

The audit found 17 hero registrations in `GameCatalog`, while the backlog states 16 and README states 15. A Codex test assertion checks 17, but its method name still refers to 16 heroes.

**Impact**

Confusing acceptance criteria, misleading project documentation and brittle future tests.

**Recommended fix**
- Treat the catalog as the source of truth only after confirming the intended release roster.
- Align README, backlog, API expectations and test method names with the approved count.
- Prefer assertions derived from an explicit expected roster or catalog contract.

---

## Verification gaps (not confirmed bugs)

These items should be tracked separately from the source findings above:

1. **Automated test execution:** this audit inspected test source but did not execute the test suite against commit `a4c8dd8`. A green test result has not been established here.
2. **Branch CI coverage:** the inspected workflow trigger targets `master`/`main`; `v1.0` is not included in that push trigger. Confirm whether another workflow or manual run covers this release branch.
3. **Browser/gameplay E2E:** no real-browser run was performed for Canvas rendering, responsive layouts, UI interactions or animation playback.
4. **Animation consistency:** dedicated action-sheet/smooth-action handling is present for Tohka and Gilgamesh, while other heroes use the general sprite animation path. This is a visual consistency review item, not a confirmed gameplay blocker.

## Backlog items not classified as bugs

Epic 10 still has backlog items marked incomplete (`BL-46`, `BL-47`, `BL-49`). Track these in the backlog rather than treating unfinished scope as a defect in this file.

---

## Suggested fix order

1. BUG-01 — correct Guest activity/staleness detection.
2. BUG-02 — make Guest cleanup complete and referentially safe.
3. BUG-03 — close the registration/cleanup concurrency window and add a race test.
4. BUG-04 — isolate test economy configuration.
5. BUG-05 — validate formation assignments before persistence.
6. BUG-06 — confirm the product rule, then align implementation/backlog/tests.
7. BUG-07 — reconcile hero roster count and documentation.
8. Close the verification gaps with CI and browser E2E evidence.


### BUG-08 — Guest cleanup leaves bidirectional friendship rows behind

**Area:** Guest lifecycle / social data integrity  
**Relevant files:**
- `src/main/java/com/academy/arena/service/GuestCleanupService.java`
- `src/main/java/com/academy/arena/repository/FriendshipRepository.java`

**Finding**

The Guest purge deletes player-owned progression and guild records but does not delete `Friendship` rows where the Guest is either `playerId` or `friendId`. A surviving player can retain an outgoing/incoming relation to a deleted profile; an unclaimed gift row can also remain queryable by its recipient until another cleanup path happens to remove it.

**Impact**

Stale friend entries, orphaned social rows and potentially claimable friendship gifts from a deleted Guest.

**Fix**

Added `deleteByPlayerIdOrFriendId(playerId, playerId)` to the Guest purge sequence and an integration assertion covering both directions while preserving the other player's profile.

**Status:** Fixed. CI PASS tại `b0463e4` (run #251, toàn bộ test suite).


### BUG-09 — Race condition ở quà bạn bè và các luồng kinh tế

**Area:** Social / Summon / Treasure Hunt / Shop  
**Severity:** High (có thể gây nhận trùng phần thưởng, tiêu thiếu tài nguyên hoặc vượt giới hạn khi request đồng thời)

**Finding**

Các thao tác thay đổi số dư và trạng thái quà đọc hồ sơ người chơi bằng truy vấn thông thường rồi mới cập nhật. Hai request đồng thời có thể cùng đọc trạng thái cũ. Các điểm bị ảnh hưởng gồm nhận quà tình bạn, gửi/nhận lời mời và giới hạn bạn bè, triệu hồi, đổi điểm triệu hồi, Tầm Bảo, nhận mốc may mắn, mua hàng và làm mới Shop.

**Fix**

Dùng `PlayerProfileRepository.findByIdForUpdate()` để khóa hồ sơ người chơi trong transaction trước khi đọc/kiểm tra/cập nhật. Các thao tác kết bạn khóa hai hồ sơ theo thứ tự ID tăng dần để giảm deadlock; claim quà khóa hồ sơ người nhận để tuần tự hóa số lượt nhận và điểm tình bạn.

**Status:** Đã áp dụng trong `SocialService`, `SummonService`, `TreasureHuntService`, `ShopService`. CI PASS tại `b0463e4` (run #251).

**Remaining:** Cần bổ sung test tải đồng thời để xác minh hành vi dưới nhiều request thực tế; khóa hồ sơ chưa thay thế ràng buộc unique/index ở mọi bảng chi tiết.



### BUG-10 — Player progression, equipment and inventory mutations bypass player-level serialization

**Area:** Hero progression / Formation / Equipment / Relic / Sigil / Talent / Inventory / Skin  
**Severity:** High (có thể ghi đè số dư cũ, tiêu thụ trùng vật phẩm/phôi hoặc vượt giới hạn khi request đồng thời)

**Finding**

Nhiều mutation service vẫn tải `PlayerProfile` bằng truy vấn thông thường rồi mới kiểm tra tài nguyên và thay đổi dữ liệu. Vì vậy, thao tác nâng cấp tướng, thức tỉnh, phân rã, ghép Thiên Phú/Ấn Ký, nâng cấp Bảo Khí/Trang Bị, mở rương, ghép mảnh, mua skin hoặc cập nhật đội hình có thể chạy song song với các mutation khác trên cùng người chơi mà không dùng chung khóa.

**Fix**

Đã thêm `findByIdForUpdate()` ngay sau khi lấy hồ sơ người chơi trong các mutation thuộc:
- `HeroService` — nâng cấp, đột phá, tái sinh, tăng sao, thức tỉnh, tách mảnh, phân rã, trả hàng loạt và mua mảnh.
- `FormationService` — cập nhật đội hình.
- `EquipmentService`, `RelicService`, `SigilService`, `TalentService` — trang bị/tháo, nâng cấp, ghép, chế tạo, phân rã và tiêu hao tài nguyên.
- `InventoryService` — mở vật phẩm, ghép mảnh; `addItem` cũng khóa profile trước khi cập nhật stack.
- `SkinService` — mua và mặc skin.

**Mở rộng Fix:** Đã khóa thêm các đường thưởng/tiến trình có thể cấp tài nguyên hoặc thay đổi trạng thái theo playerId: `CampaignService`, `FactionSummonService`, `QuestService`, `BattlePassService`, `PlayerExtrasService` (online reward, main quest, mailbox), `GuildService`, `AfkService`, `ArenaService`, `ArtifactService`, `BountyService`, `DuelDiskService`, `PveModeService`, `WelfareService` và `CodexService`. Các luồng nhận thưởng, nhận thư, giftcode, điểm danh, PvE, đấu trường, bang hội, nhiệm vụ, Chiến Lệnh và Đồ Giám nay khóa cùng `PlayerProfile` trước khi kiểm tra/cập nhật.

**Kiểm tra tính toàn vẹn dữ liệu:** `InventoryItem` đã có unique `(player_id, item_code)` và `@Version`; `HeroShardStash` có unique `(player_id, template_code)`; `GuildMember`, `QuestProgress`, `ArenaProfile`, `PveProgress`, `WelfareState` có unique theo player và `@Version`. `HeroShardStash`/`DuelDiskProfile` chưa có `@Version`, nên các mutation hiện dựa vào khóa hồ sơ người chơi.

**Status:** Đã cập nhật code trên branch `v1.0`. CI tại HEAD `7c21ee02` PASS (job `test`).

**Remaining:** Chưa chạy concurrency load test hoặc browser E2E. Cần bổ sung test đồng thời cho double-claim, double-consume, daily limits và giới hạn kho; tiếp tục rà các đường mutation trực tiếp ngoài service.


### BUG-11 — Shared hero grant helper could bypass the 500-slot limit

**Area:** Hero inventory / Summon / Faction Summon  
**Severity:** High (có thể cấp vượt giới hạn kho nếu một caller mới gọi helper trực tiếp mà quên pre-check)

**Finding**

SummonService.grantHero() là entry point cấp bản thể tướng dùng chung, nhưng trước đây không tự khóa hồ sơ hoặc kiểm tra sức chứa. Các caller hiện tại có pre-check, nhưng helper public có thể được gọi từ luồng mới trong tương lai và bỏ qua giới hạn 500.

**Fix**
- Helper tự lấy PlayerProfile bằng findByIdForUpdate() và gọi ensureHeroSlots(..., 1) trước khi tạo tướng.
- Giữ pre-check theo batch ở Summon/Faction Summon để từ chối sớm trước khi trừ tài nguyên; helper check lại mỗi lần cấp để bảo vệ mọi caller.
- Thêm @Version cho HeroInstance, HeroShardStash, DuelDiskProfile để phát hiện ghi đè khi có đường cập nhật không dùng cùng player lock.
- Thêm test bug11SharedHeroGrantEntryPointCannotBypassFiveHundredSlotLimit: tạo 500 tướng, gọi trực tiếp helper và xác nhận bị từ chối, số lượng vẫn là 500.

**Status:** Code và test đã cập nhật trên v1.0. Lần CI trước bắt lỗi thiếu import trong test, đã bổ sung ở commit 9e0ec06f. CI PASS tại `b0463e4` (run #251).

**Remaining:** Chưa chạy concurrent load test; cần tiếp tục kiểm tra mọi luồng tạo tướng và xác nhận việc migrate cột version trên môi trường triển khai.


### BUG-12 — Player starter backfill was only process-local serialized

**Area:** Player bootstrap / Starter data migration  
**Severity:** Medium (nguy cơ tạo trùng trang bị, vật phẩm, thiên phú, ấn ký hoặc bảo khí khi nhiều application instance cùng xử lý một player)

**Finding**

`getOrCreateDefaultPlayer()` previously used session-striped Java synchronization for Guest requests, but account-profile backfill and cross-instance Guest requests were not serialized at the database row. `ensureEpic6Backfill()` uses count-then-create checks, so two instances could both observe an empty collection and insert duplicate starter rows.

**Fix**
- Lock account profile with `findByIdForUpdate()` before backfill.
- Lock existing session Guest row before checking account ownership and running backfill.
- Lock the selected default Guest row before backfill.
- Change `InventoryService.getInventory()` from read-only transaction to regular transaction because bootstrap may update last-active/backfill data and now requires a write-capable row lock.
- Add `bug12RepeatedBootstrapDoesNotDuplicateStarterBackfill` to verify repeated `/api/state` requests for the same Guest do not increase starter equipment/artifact/inventory/talent/sigil/relic rows.

**Status:** Implemented. CI PASS at commit `1de954a2` (run `49481420922`): 88 tests, 0 failures, 0 errors.

**Remaining:** Test is sequential idempotency coverage, not a multi-instance concurrency/load test. Production database multi-node verification remains outstanding.

### BUG-13 — Guild aggregate mutations could collide across different players

**Area:** Guild membership / Guild Boss / Guild progression  
**Severity:** Medium (concurrent requests from different members could cause optimistic-lock failures and rejected actions)

**Finding**

Player row locks serialize requests from one player, but they do not serialize updates to a shared Guild row. Multiple members could concurrently attack the Guild Boss, donate/check in, or join/leave the same guild. `@Version` prevented silent lost updates, but one request could still fail at commit.

**Fix**
- Add `GuildRepository.findByIdForUpdate()` using `PESSIMISTIC_WRITE`.
- Lock the Guild row for join/leave membership count changes and for check-in, donation, and Guild Boss battle mutations.
- Keep `@Version` on Guild as a secondary optimistic consistency guard.
- Maintain lock order: player row first, then guild row, to keep mutation paths consistent.

**Status:** Implemented. Included in CI PASS at commit `1de954a2` (run `49481420922`).

**Remaining:** No concurrent multi-player Guild Boss/join load test yet; expected serialization is enforced by DB row locks.


### BUG-14 — Sending and claiming friendship gifts could overwrite the same relation row

**Area:** Social / Friendship gifts  
**Severity:** Medium (có thể mất quà mới gửi hoặc xảy ra ghi đè trạng thái khi người gửi và người nhận thao tác đồng thời)

**Finding**

`sendGift()` locked the sender's PlayerProfile, while `claimGifts()` locked the recipient's PlayerProfile. Those are different rows, but both mutate the same outgoing `Friendship` row (`giftSentDate`, `giftUnclaimed`). `Friendship` previously had neither a version column nor a pessimistic lock on these paths.

**Fix**
- Add `FriendshipRepository.findByPlayerIdForUpdate()` and use it in `sendGift()`.
- Add `findByFriendIdAndGiftUnclaimedTrueForUpdate()` and use it in `claimGifts()`.
- Add `@Version` with default `0` to Friendship as a secondary stale-write guard.

**Status:** Implemented on `v1.0`; CI PASS at code commit `6051bdf5` (run `49481885332`), including the existing social send/claim integration flow.

**Remaining:** No concurrent sender/recipient stress test yet. Existing social integration test covers the send/claim functional flow.

---

## Follow-up audit and fixes — 2026-12-15

### BUG-18 — Chat anti-spam cooldown was process-local

**Area:** World/Guild chat  
**Finding:** Cooldown and duplicate-content checks relied on an in-memory map. This allowed bypass across application instances and retained one map entry per sender for the lifetime of each process.

**Fix:** Removed the process-local map. `ChatService.send()` now locks the sender's `PlayerProfile` row and reads the latest persisted chat message for cooldown and duplicate-content checks. Added an index on `(sender_id, id)` for this lookup.

**Status:** Fixed in commits `9e755afa`, `0bf327c9`, and `a83196a4`. CI PASS tại `b0463e4` (run #251).

### BUG-19 — Chat retention depended on message volume

**Area:** Chat data lifecycle  
**Finding:** Old messages were deleted only after every 200 sends. A low-traffic deployment could retain expired messages indefinitely.

**Fix:** Added scheduled cleanup using configurable `academy.chat.cleanup-interval-ms` and `academy.chat.cleanup-initial-delay-ms`. The delete operation is idempotent and safe to run on more than one instance.

**Status:** Fixed in commit `9e755afa`. CI PASS tại `b0463e4` (run #251).

### BUG-20 — Chat polling skipped messages when backlog exceeded 50

**Area:** Chat polling / client feed  
**Finding:** Incremental queries selected the newest 50 rows in descending order, then reversed them. When more than 50 messages arrived between polls, the cursor advanced past older unseen rows.

**Fix:** Incremental repository queries now select the oldest 50 IDs greater than the cursor in ascending order. The service preserves that order, allowing the next poll to drain the next page. Added an integration test that inserts 55 messages and verifies the 50 + 5 paging sequence.

**Status:** Fixed in commits `0bf327c9`, `cef54e89`, and `bc31b682`. CI PASS tại `b0463e4` (run #251).

### BUG-24 — WelfareState writes were not serialized for every entry point

**Area:** Welfare / VIP EXP  
**Finding:** `getVipPerks()` and `addVipExp()` called `getOrCreateState()` without first locking the player's profile. Concurrent calls could race while creating the unique per-player row or overwrite VIP EXP updates. The previous catch-and-requery after a unique violation was also unsafe on databases that mark the current transaction rollback-only after the failed INSERT.

**Fix:** `getOrCreateState()` now acquires `PlayerProfileRepository.findByIdForUpdate()` before reading or creating WelfareState. All public callers are transactional, so creation and VIP EXP mutations are serialized across application instances. Removed the exception-recovery INSERT path.

**Status:** Fixed in commit `8a963fcb`. CI PASS tại `b0463e4` (run #251).

### BUG-01 follow-up — stale candidates are revalidated after locking

**Finding:** The scheduler originally selected stale Guests before locking each row. A Guest could become active after candidate selection but before deletion.

**Fix:** The scheduled purge now rechecks the locked profile's latest activity timestamp against the same cutoff before deleting. Session-destroy cleanup retains its immediate-purge behavior.

**Status:** Fixed in commit `1f9d4b8b`. CI PASS.

### BUG-16 — Guest cleanup updated shared Guild memberCount without a row lock

**Area:** Guest cleanup / Guild aggregate

**Finding:** Cleanup locked the Guest profile but loaded the shared Guild row with an ordinary read before decrementing `memberCount`. Concurrent cleanups for different Guests in the same Guild could race; `@Version` would detect a conflict but could fail one entire cleanup transaction.

**Fix:** Cleanup now uses `GuildRepository.findByIdForUpdate()` before changing or deleting the Guild. The lock order remains PlayerProfile then Guild, matching `GuildService` mutation paths. The scheduled Guest purge also rechecks activity after acquiring the profile lock (BUG-01 follow-up).

**Status:** Fixed in commit `1f9d4b8b`. CI PASS.

### Verification update

- Welfare serialization (BUG-24): CI PASS at commit `8a963fcb`.
- Chat cooldown, retention and chronological incremental paging (BUG-18/19/20): CI PASS at commit `aa510d34` (89 tests, 0 failures, 0 errors).
- Guest cleanup activity recheck and Guild row locking (BUG-01/16): CI PASS (BUG-01 follow-up / BUG-16 ở trên).

### BUG-25 — QuestProgress event updates did not enforce the player lock internally

**Area:** Daily/weekly quests and achievements

**Finding:** Quest event methods are called from several other services. Although current mutation callers generally already lock the player, `getOrResetProgress()` itself did not enforce that invariant. A future or overlooked caller could race on the unique per-player row or encounter optimistic-lock failures while incrementing progress.

**Fix:** `getOrResetProgress()` now locks the owning PlayerProfile before loading, creating or resetting QuestProgress. Existing callers that already hold the same lock reuse it in the current transaction.

**Status:** Fixed in commit `98ef4d59`. CI PASS.

**Verification update:** BUG-01 follow-up and BUG-16 Guild locking passed CI at commit `1f9d4b8b`. Chat paging/cooldown/retention passed at `aa510d34`.

### BUG-15 — NPC Guild initialization raced across different players

**Area:** Guild bootstrap

**Finding:** `seedNpcGuildsIfEmpty()` used `guildRepo.count()` followed by inserts. The unique Guild name constraint prevented duplicate NPC rows, but concurrent first requests from different players could still make one transaction fail on the duplicate insert.

**Fix:** Added `PlayerProfileRepository.findLowestIdForUpdate()` and use the lowest-ID profile row as a database-backed mutex before checking/seeding the NPC directory. All GuildService entry points already hold the caller's player lock, so the additional lock serializes initialization across application instances.

**Status:** Fixed in commits `dad366b5` and `39efd9f0`. CI PASS at `eec0753d`.

**Verification update:** BUG-24 welfare serialization, BUG-01 stale-Guest recheck, BUG-16 Guild cleanup lock, BUG-18/19/20 chat fixes and BUG-25 QuestProgress serialization have all passed CI on their respective code commits.

### BUG-17 — Daily reset dates depended on the JVM default timezone

**Area:** Daily/weekly resets, check-ins, quests, shops, arena, summon, battle pass and AFK.

**Finding:** The game used `LocalDate.now()` and `LocalDateTime.now()` directly in 14 services. The JDBC `serverTimezone=Asia/Ho_Chi_Minh` setting controls the database connection, not the JVM default timezone. A deployment running with UTC could therefore reset daily content at a different calendar boundary from Vietnam time.

**Fix:** Added `GameTime` as the shared calendar source. All 14 affected services now use `GameTime.today()` / `GameTime.nowDateTime()`. The timezone defaults to `Asia/Ho_Chi_Minh` and can be overridden with `ACADEMY_GAME_TIME_ZONE`. Added a deterministic UTC-boundary unit test.

**Status:** Code and regression test committed in `ab390e1c` and `4b565890`. CI PASS at `5cd3e95f` and later `93ba323b` (GameStateService timezone follow-up).


### BUG-26 — One failed Guest purge could roll back the entire scheduled cleanup batch

**Area:** Guest lifecycle / scheduled cleanup

**Finding:** `purgeStaleOrphanGuests()` was `@Transactional` and called a private purge helper in the same bean. All stale Guests therefore shared one transaction. A single optimistic-lock, constraint or delete failure could roll back every earlier deletion and prevent later candidates from being processed on that run.

**Fix:** Removed the batch-wide transaction. Each candidate is now processed in its own `PROPAGATION_REQUIRES_NEW` transaction. Failures are logged per Guest and the scheduler continues with the remaining candidates; the failed Guest can be retried on the next run.

**Status:** Fixed in commits `76e2c4af` and `be512c9e`. CI PASS at `be512c9e`.


### BUG-27 — Duel Disk first-time initialization depended on caller-held lock

**Area:** Duel Disk / player state initialization

**Finding:** `DuelDiskService.ensureInitialized(playerId)` is a public transactional method that creates the per-player DuelDiskProfile and one DuelMonsterInstance per monster code. Its callers normally held the PlayerProfile lock, but the initializer itself did not enforce that invariant. A direct/new caller could race on the unique per-player rows and fail with duplicate-key or optimistic-lock errors.

**Fix:** The initializer now acquires `PlayerProfileRepository.findByIdForUpdate()` before reading or creating either set of rows. Added a two-thread integration test that invokes initialization concurrently and verifies exactly one row per monster and one DuelDiskProfile.

**Status:** Fixed in commits `87cb0d78`, `453f432f`, and `160823e1`. CI PASS at `160823e1` (91 tests, 0 failures, 0 errors).

### BUG-28 — Guild Boss battles advanced quests but did not award Battle Pass battle XP

**Area:** Guild Boss / Battle Pass

**Finding:** `GuildService.battleGuildBoss()` records a Guild Boss fight through `QuestService.recordGuildAction(playerId, true)`. That method incremented daily battles, weekly battles and weekly boss battles, but unlike `recordBattle()` it did not call `BattlePassService.addBattleXp()`. Guild Boss therefore counted as a battle for quests but not for the Battle Pass daily battle XP/cap.

**Fix:** `recordGuildAction()` now grants Battle Pass battle XP only when `isBossBattle` is true; check-in and donation actions do not grant it. Added an integration test asserting Guild Boss event recording adds the expected Battle Pass XP.

**Status:** Fixed in commits `c231e048` and `16959e3c`. CI PASS at `16959e3c` (92 tests, 0 failures, 0 errors).


### BUG-29 — BCrypt registration accepted passwords longer than its UTF-8 byte limit

**Area:** Authentication / Registration  
**Severity:** Medium (passwords containing multibyte characters could be silently truncated by BCrypt at its 72-byte input boundary, so distinct long passwords could authenticate as the same byte prefix).

**Finding:** Registration validated Java character count (6–72) but did not validate UTF-8 byte length. A password with 25 Vietnamese characters such as `ấ` is only 25 Java characters but occupies 75 UTF-8 bytes, exceeding BCrypt's 72-byte input limit.

**Fix:** Registration now checks the UTF-8 byte length and rejects values over 72 bytes before creating/claiming a player profile. Added a regression test for the 25-character / 75-byte case. Login behavior for existing hashes is unchanged.

**Status:** Implemented on `v1.0`; CI PASS tại `b0463e4` (run #251).


### BUG-30 — Dữ liệu Khách bị xóa mỗi lần khởi động lại server (và sau 30 phút không thao tác)

**Area:** Guest lifecycle / session  
**Severity:** P1 (mất toàn bộ tiến trình của người chơi Khách)

**Finding**

Khách được nhận diện bằng `HttpSession` (thuộc tính `GUEST_PLAYER_ID_ATTR`), và `GuestSessionCleanupListener.sessionDestroyed` xóa sạch hồ sơ Khách khi phiên kết thúc. Với cấu hình mặc định (`server.servlet.session.persistent=false`), khi tắt server Tomcat gọi `session.expire()` có thông báo cho mọi phiên → listener chạy `purgeOrphanGuest` → toàn bộ dữ liệu Khách trong MySQL bị xóa. Phiên mặc định cũng hết hạn sau 30 phút không thao tác và cookie `JSESSIONID` mất khi đóng trình duyệt, nên Khách mất dữ liệu cả trong các trường hợp đó. Người chơi có tài khoản không mất dữ liệu nhưng bị đăng xuất sau mỗi lần khởi động lại.

**Fix**

- `server.servlet.session.persistent=true`: Tomcat ghi phiên ra đĩa khi tắt (`expire(false)` — không gọi listener) và nạp lại khi bật → Khách và tài khoản giữ nguyên phiên qua các lần khởi động lại.
- `server.servlet.session.timeout=30d`, `server.servlet.session.cookie.max-age=30d`: phiên chỉ hết hạn sau 30 ngày không vào; cookie còn sau khi đóng trình duyệt.
- `academy.guest.stale-after=30d` (mới, `GuestCleanupService`, mặc định trong code vẫn 24h cho test): lịch dọn Khách không xóa hồ sơ còn phiên hợp lệ.

**Remaining:** Phiên lưu ở thư mục tạm của hệ điều hành; nếu thư mục tạm bị dọn hoặc server bị kill cứng (không qua shutdown hook) thì Khách vẫn mất phiên. Khuyến nghị người chơi đăng ký tài khoản để giữ dữ liệu lâu dài. Chưa có test tự động cho vòng tắt/bật server thật.

**Status:** Fixed (cấu hình + `GuestCleanupService`). Chưa chạy CI cho thay đổi này.

