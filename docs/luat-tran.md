# Luật trận

Server tính trọn trận 5 đấu 5 trong một lần và trả về biên bản, client chỉ diễn lại. File này là nguồn luật duy nhất: muốn đổi luật thì sửa ở đây trước, sửa code sau, rồi tăng `Rules.VERSION`.

## Luật trận

Trận chạy tự động, tối đa 12 hiệp. Bên tấn công phải hạ hết địch mới thắng; mọi trường hợp khác bên phòng thủ thắng, kể cả khi hai bên cùng gục.

### Đội hình

Mỗi đội 5 tướng, đặt vào 5 ô bất kỳ trên lưới 3×3: 3 hàng (trước, giữa, sau) và 3 làn. Không có trận hình định sẵn. Đòn đơn mặc định nhắm người đứng gần nhất cùng làn, hết làn đó thì sang làn gần nhất. Tướng gục thì ô trống lại.

### Một hiệp

1. **Đầu hiệp:** từ hiệp 2, hồi chiêu giảm 1. Sau đó chạy nội tại đầu hiệp.
2. **Xếp lượt:** Tốc Độ cao đánh trước. Bằng nhau thì bên tấn công trước, rồi đến ô nhỏ hơn. Tốc Độ đổi giữa hiệp chỉ có tác dụng từ hiệp sau.
3. **Từng tướng ra đòn:**
   1. Bị choáng hoặc đóng băng thì mất lượt.
   2. Chọn chiêu.
   3. Chọn mục tiêu, tính sát thương, tính combo.
   4. Chạy phản ứng: phản kích, truy kích, đánh thêm lượt.
4. **Cuối hiệp:** xem "Thứ tự xử lý chính xác" bên dưới.

### Thứ tự xử lý chính xác

Code chạy đúng thứ tự này. Đổi thứ tự là đổi luật.

**Một lần tung chiêu:** nổ combo phần trước đòn → sát thương → combo phần sau đòn → các hiệu ứng khác → dời chỗ → gắn dấu hệ. Sau đó tới nội tại: `ON_CAST` (chỉ C1, C2) → `ON_HIT` → `ON_COMBO` → `ON_HURT` của từng người trúng → `ON_KILL` → `ON_DEATH`, `ON_ALLY_DOWN`, `HP_BELOW`.

**Cuối hiệp:**

1. Nội tại `ROUND_END`.
2. Từng tướng mất máu do debuff, rồi do ô đang đứng.
3. Hồi máu dần.
4. Trừ thời hạn buff, debuff, khiên, dấu hệ. `TIME_BOMB` nổ lúc hết hạn.
5. Trừ thời hạn hiệu ứng trên ô.
6. Xử lý người gục và nội tại đi kèm.
7. Đưa tướng hết hạn dời chỗ về ô gốc.

Một bên bị hạ hết giữa hiệp thì trận dừng ngay, không chạy phần cuối hiệp.

**Thời hạn tính cả hiệp đang đánh.** Buff 1 hiệp mất ngay cuối hiệp này; muốn còn tác dụng ở hiệp sau thì cần 2 hiệp.

### Chọn chiêu

Mỗi tướng có đánh thường, 2 chiêu chủ động (C1, C2) và 1 nội tại. Mỗi chiêu chủ động có **lượt khởi động** (lượt đầu tiên được dùng) và **chu kỳ** (số lượt giữa hai lần dùng).

Đến lượt, tướng dùng chiêu đang sẵn sàng; không có chiêu nào thì đánh thường. Cả hai cùng sẵn sàng thì C1 dùng trước, C2 chờ lượt sau. Vì C1 được ưu tiên, chu kỳ của C1 tối thiểu là 2 để C2 luôn có chỗ thi triển.

Khi bị khống chế:

- Chu kỳ hồi chiêu vẫn chạy tiếp.
- **Choáng, đóng băng** đúng lượt thi triển thì mất lượt, chiêu định dùng bị bỏ và hồi lại từ đầu chu kỳ. Nếu cả hai chiêu cùng sẵn sàng thì chỉ C1 bị bỏ, C2 vẫn sẵn sàng.
- **Câm lặng, khiêu khích** thì chỉ đánh thường, chiêu vẫn giữ trạng thái sẵn sàng.

Ví dụ C1 khởi động lượt 1, chu kỳ 3; C2 khởi động lượt 2, chu kỳ 4:

| Lượt | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bình thường | C1 | C2 | Thường | C1 | Thường | C2 | C1 | Thường | Thường | C1 | C2 | Thường |
| Choáng ở lượt 4 | C1 | C2 | Thường | Mất lượt | Thường | C2 | C1 | Thường | Thường | C1 | C2 | Thường |

Lượt 10 cả hai cùng sẵn sàng nên C1 dùng trước, C2 lùi sang lượt 11 và chu kỳ của C2 tính lại từ đó. Ở hàng thứ hai, C1 của lượt 4 mất hẳn và phải chờ đủ chu kỳ đến lượt 7.

### Vùng tác dụng

Mỗi chiêu khai báo hình vùng và cách chọn tâm. Phần vùng nằm ngoài lưới thì bỏ qua.

```
Một ô    Hàng     Làn      Chữ thập  Khối 2×2
. . .    . . .    . X .    . X .     X X .
. X .    X X X    . X .    X X X     X X .
. . .    . . .    . X .    . X .     . . .
```

- **Hình vùng:** một ô, hàng, làn, chữ thập, khối 2×2, toàn bộ.
- **Cách chọn tâm:** gần nhất, ít máu nhất, Công cao nhất, trúng nhiều người nhất, ngẫu nhiên, ô cố định.
- **Phe:** chiêu tấn công chọn trên lưới địch, chiêu hỗ trợ chọn trên lưới mình.

### Xáo trộn vị trí

Chiêu có thể dời tướng sang ô khác trong một số hiệp do chiêu quy định, thường là 2, tính cả hiệp đang đánh. Hết hạn thì tướng tự về ô gốc ở cuối hiệp.

- Chiêu tính vùng theo vị trí hiện tại, không theo đội hình lúc vào trận.
- Trong một chiêu, trừ máu trước rồi mới dời chỗ.
- Mỗi tướng bị dời tối đa 1 lần mỗi hiệp. Bị dời tiếp khi chưa hết hạn thì lấy thời hạn dài hơn.
- Hết hạn mà ô gốc đang có đồng đội đứng thì hai người đổi chỗ cho nhau; thời hạn của người kia giữ nguyên, trừ khi họ cũng vừa về đúng ô gốc thì hết bị dời. Việc về ô gốc không bị khống chế hay Đóng cọc chặn, và không tính vào giới hạn dời mỗi hiệp. Nhiều người cùng hết hạn thì xét từ ô gốc nhỏ nhất.
- Cuối hiệp, hiệu ứng trên ô tính theo vị trí đang đứng, xong mới về ô gốc.
- Tướng hồi sinh đứng ở ô gốc; nếu ô đó đang có người thì đứng ở ô trống gần nhất và về ô gốc ở cuối hiệp.
- Nếu có ngẫu nhiên thì lấy từ seed của trận.

### Chống kéo dài và lặp vô hạn

- Từ hiệp 8, mỗi hiệp cả hai bên gây thêm 15% sát thương, cộng dồn.
- Phản kích không kích hoạt phản kích khác.
- Mỗi tướng truy kích tối đa 1 lần mỗi lượt và có tối đa 1 lượt thêm mỗi hiệp.
- Mỗi tướng hồi sinh tối đa 1 lần mỗi trận.

## Chỉ số và sát thương

Mỗi tướng chỉ có 8 chỉ số. Mọi nguồn sức mạnh như cấp, sao, trang bị đều cộng vào đây, không tạo thêm loại mới.

| Chỉ số | Mã | Giới hạn |
| --- | --- | --- |
| Máu | `hp` |  |
| Công | `atk` |  |
| Thủ | `def` |  |
| Tốc Độ | `spd` |  |
| Tỷ lệ chí mạng | `crit` | Tối đa 75% |
| Sát thương chí mạng | `critDmg` | Gốc 150% |
| Chính xác hiệu ứng | `effHit` |  |
| Kháng hiệu ứng | `effRes` |  |

### Công thức

```
sát thương = atk × hệ số chiêu
           × K / (K + def mục tiêu)
           × khắc hệ × chí mạng × combo
           × (1 + tăng sát thương) × (1 − giảm sát thương)
           × ngẫu nhiên từ 0,95 đến 1,05

K = 300 + 20 × cấp người đánh
```

K tăng theo cấp để Thủ không quá mạnh hay vô dụng ở cuối game. Sát thương tối thiểu là 1; tổng giảm sát thương tối đa 70%. Khiên bị trừ trước, sau đó mới đến máu.

**Ví dụ:** tướng cấp 10, Công 120, chiêu 180%, đánh địch Thủ 60 và khắc hệ. K = 500, nên sát thương = 120 × 1,8 × 500/560 × 1,2 ≈ 231 trước khi nhân ngẫu nhiên.

### Tỷ lệ dính hiệu ứng

```
tỷ lệ thật = tỷ lệ của chiêu × (1 + effHit − effRes), trong khoảng 0% đến 100%
```

Tướng đã mất lượt vì choáng hoặc đóng băng thì sau khi hết được miễn khống chế cứng trong 1 hiệp, để không bị khóa cả trận. Choáng trượt, tức mục tiêu đã đánh trước đó, thì không cho miễn.

## Hệ và combo

Khắc hệ cho thêm 20% sát thương. Combo mới là thứ quyết định cách ghép đội.

- **Vòng khắc:** Lửa khắc Cây, Cây khắc Nước, Nước khắc Lửa.
- **Khắc chéo:** Ánh Sáng và Bóng Tối khắc nhau.

### Dấu hệ

C1 và C2 để lại dấu của hệ mình trên mục tiêu trong 2 hiệp. Đánh thường không để lại dấu. Mỗi mục tiêu chỉ mang một dấu, dấu mới thay dấu cũ.

| Hệ | Dấu |
| --- | --- |
| Lửa | Nung |
| Nước | Ướt |
| Cây | Rễ |
| Ánh Sáng | Lóa |
| Bóng Tối | Ám |

### Bảng combo

Chiêu trúng mục tiêu đang mang dấu phù hợp thì nổ combo và xóa dấu đó.

| Dấu có sẵn | Đánh bằng | Combo | Tác dụng |
| --- | --- | --- | --- |
| Ướt | Ánh Sáng | Dẫn điện | Lan 40% sát thương sang tối đa 2 địch đứng cạnh |
| Rễ | Lửa | Cháy lan | Thiêu đốt mục tiêu và địch đứng cạnh trong 2 hiệp |
| Nung | Nước | Sốc nhiệt | Đòn này gây thêm 50% sát thương |
| Ướt | Cây | Trói rễ | Giảm 30% Tốc Độ trong 2 hiệp |
| Ám | Ánh Sáng | Thanh tẩy | Phá khiên và xóa 1 hiệu ứng có lợi |
| Lóa | Bóng Tối | Nuốt sáng | Hồi máu cho người đánh bằng 30% sát thương |

### Giới hạn

- Mỗi lần tung chiêu nổ tối đa 1 combo trên mỗi mục tiêu, kể cả chiêu đánh nhiều lần.
- Sát thương lan từ combo không để lại dấu và không nổ combo khác.
- Đòn vừa nổ combo không để lại dấu mới trên mục tiêu đó.
- Đứng cạnh nghĩa là liền ô theo hàng hoặc theo làn, không tính đường chéo.

## Cơ chế và chiêu

Buff, debuff, hệ, combo và tướng đều là dữ liệu. Code không chứa tên tướng hay tên buff nào. Bản đầy đủ nằm trong `statuses.json` và `elements.json` của `battle-core`.

| Nhóm | Có sẵn |
| --- | --- |
| Buff chỉ số (14) | `ATK_UP`, `DEF_UP`, `SPD_UP`, `CRIT_UP`, `CRIT_DMG_UP`, `HIT_UP`, `RES_UP`, `MIGHT`, `GUARD`, `MEND_UP`, `DRAIN`, `THORNS`, `MOMENTUM`, `KINSHIP` |
| Buff đặc biệt (5) | `REGEN`, `BRACE`, `IMMUNITY`, `STEALTH`, `UNDYING` |
| Debuff chỉ số (10) | `ATK_DOWN`, `DEF_DOWN`, `SPD_DOWN`, `CRIT_DOWN`, `HIT_DOWN`, `RES_DOWN`, `WEAKEN`, `VULNERABLE`, `HEAL_BLOCK`, `ISOLATED` |
| Mất máu (4) | `BURN`, `POISON`, `BLEED`, `TIME_BOMB` |
| Khống chế (6) | `STUN`, `FREEZE`, `SILENCE`, `TAUNT`, `SEAL`, `DOOM` |
| Loại hiệu ứng của chiêu (15) | `DAMAGE`, `STATUS`, `HEAL`, `SHIELD`, `BREAK_SHIELD`, `CLEANSE`, `DISPEL`, `STEAL_BUFF`, `REVIVE`, `EXTRA_TURN`, `COOLDOWN`, `GROUND`, `MOVE`, `SHARE_DAMAGE`, `SHARE_HEAL` |
| Kiểu dời chỗ (6) | `PUSH`, `PULL`, `SWAP`, `GATHER`, `FLIP_ROWS`, `SHUFFLE` |

Phản kích và truy kích là nội tại `ON_HURT` hoặc `ON_HIT` có gây sát thương, giới hạn theo lượt, hiệp hoặc trận.

Nhóm vị trí hoạt động như sau:

- **`PUSH`, `PULL`:** đẩy mục tiêu lùi hoặc kéo lên một hàng. Ô đích có người hoặc hết lưới thì không di chuyển, thay vào đó nhận thêm 20% sát thương.
- **`SWAP`:** đổi chỗ hai tướng cùng phe.
- **`GATHER`:** kéo các tướng trong vùng về những ô trống gần tâm nhất.
- **`FLIP_ROWS`:** hàng trước và hàng sau đổi cho nhau.
- **`SHUFFLE`:** xáo ngẫu nhiên vị trí cả đội. Dùng hạn chế, vì người chơi không đoán trước được.
- **`BRACE`:** không bị dời chỗ và được tăng Thủ.
- **`GROUND`:** phủ hiệu ứng lên ô, như ô cháy hay ô độc. Ai đứng trên ô đó cuối hiệp thì chịu tác dụng.
- `KINSHIP`: được cộng thêm theo số đồng đội đứng liền ô.
- **`ISOLATED`:** nhận thêm sát thương khi không có đồng đội đứng liền ô.

* Thời điểm kích hoạt nội tại: `BATTLE_START`, `ROUND_START`, `ROUND_END`, `ON_CAST`, `ON_HIT`, `ON_HURT`, `ON_KILL`, `ON_COMBO`, `ON_DEATH`, `ON_ALLY_DOWN`, `HP_BELOW`.
* **Hình vùng:** `CELL`, `ROW`, `LANE`, `CROSS`, `BLOCK_2X2`, `ALL`.
* **Tâm vùng:** `NEAREST`, `LOWEST_HP`, `HIGHEST_ATK`, `MOST_TARGETS`, `RANDOM`, `FIXED`, `SELF`.
* Cộng dồn: hiệu ứng cùng loại lấy trị số cao hơn và làm mới thời hạn. Riêng `BURN`, `POISON`, `BLEED`, `MOMENTUM` cộng dồn tối đa 5 tầng.

### Ví dụ một tướng

```json
{
  "id": "rengo",
  "name": "Rengo",
  "element": "FIRE",
  "role": "DAMAGE",
  "base": { "hp": 880, "atk": 126, "def": 68, "spd": 108, "crit": 0.15 },
  "basic": {
    "area": { "side": "ENEMY", "shape": "CELL", "anchor": "NEAREST" },
    "effects": [{ "type": "DAMAGE", "ratio": 1.0 }]
  },
  "skill1": {
    "id": "fire_combo", "startTurn": 1, "cycle": 3,
    "area": { "side": "ENEMY", "shape": "CELL", "anchor": "NEAREST" },
    "effects": [
      { "type": "DAMAGE", "ratio": 0.5, "hits": 3 },
      { "type": "STATUS", "status": "BURN", "ratio": 0.2, "rounds": 2 },
      { "type": "STATUS", "status": "CRIT_UP", "value": 0.2, "rounds": 2, "to": "SELF" }
    ]
  },
  "skill2": {
    "id": "quake_punch", "startTurn": 3, "cycle": 4,
    "area": { "side": "ENEMY", "shape": "ROW", "anchor": "NEAREST" },
    "effects": [
      { "type": "DAMAGE", "ratio": 1.25 },
      { "type": "STATUS", "status": "VULNERABLE", "value": 0.15, "rounds": 2 },
      { "type": "MOVE", "mode": "PUSH", "rounds": 2 }
    ]
  },
  "passive": {
    "id": "warming_up", "trigger": "ON_CAST",
    "area": { "side": "ALLY", "shape": "CELL", "anchor": "SELF" },
    "effects": [{ "type": "STATUS", "status": "MOMENTUM", "value": 0.08, "rounds": 4 }]
  }
}
```

Tướng này càng tung chiêu càng mạnh, và đẩy cả hàng trước của địch lùi lại. Bản mẫu có 10 tướng, mỗi hệ hai người, gộp lại dùng đủ mọi buff, debuff và kiểu dời chỗ.

## Biên bản và các khối

Biên bản là ranh giới duy nhất giữa server và client. Nó chỉ ghi chuyện gì đã xảy ra, không ghi màu sắc, thời gian hay cách diễn.

### Năm khối

1. Tính trận (Java): nhận hai đội và seed, trả về biên bản có ghi phiên bản luật. Không đụng database, không đọc đồng hồ hệ thống.
2. **Biên bản (JSON):** trạng thái ban đầu và danh sách sự kiện theo thứ tự.
3. **Chuẩn bị (client):** đọc biên bản, nạp đúng ảnh và âm thanh cần dùng, giải nén, đưa lên GPU trong màn chờ.
4. **Đạo diễn (client):** đổi sự kiện thành lịch diễn theo một đồng hồ chung. Tốc độ x2, tạm dừng và bỏ qua chỉ đổi đồng hồ này.
5. **Vẽ (PixiJS):** đặt tướng và hiệu ứng đúng chỗ ở mỗi khung hình. Không nạp ảnh, không tính luật.

### Hàm chính ở server

```java
BattleReport simulate(List<BattleSlot> attackers, List<BattleSlot> defenders, long seed);
```

### Sự kiện

| Loại | Khi nào |
| --- | --- |
| `ROUND` | Bắt đầu hiệp |
| `CAST` | Tướng tung chiêu, đánh thường hoặc kích nội tại; ghi các ô trúng |
| `HIT` | Một lần trúng đòn hoặc bị phản thương |
| `MARK` | Thêm dấu hệ; 0 hiệp là gỡ dấu |
| `COMBO` | Combo hệ nổ |
| `MOVE` | Tướng sang ô khác, ghi ô cũ, ô mới và số hiệp |
| `MOVE_RESET` | Cuối hiệp, tướng hết hạn dời chỗ về ô gốc |
| `HEAL`, `SHIELD` | Hồi máu, đổi khiên |
| `STATUS_ADD`, `STATUS_REMOVE` | Thêm hoặc hết buff, debuff |
| `RESIST` | Bị chặn vì đang miễn nhiễm hoặc miễn khống chế. Trượt do tỷ lệ thì không có sự kiện |
| `GROUND` | Phủ hiệu ứng lên ô |
| `COOLDOWN` | Tăng hoặc giảm hồi chiêu |
| `DOT` | Mất máu cuối hiệp |
| `SKIP` | Mất lượt vì khống chế, ghi chiêu bị bỏ |
| `DEATH`, `REVIVE` | Gục, hồi sinh |
| `END` | Kết thúc trận |

### Biên bản mẫu

```json
{
  "reportVersion": 2,
  "rulesVersion": 2,
  "seed": 48213,
  "winner": "DEFENDER",
  "units": [
    { "uid": "A1", "heroId": "vex", "level": 1, "cell": 1, "maxHp": 860, "hp": 860 },
    { "uid": "D1", "heroId": "bram", "level": 1, "cell": 1, "maxHp": 1240, "hp": 1240 }
  ],
  "events": [
    { "t": "ROUND", "round": 1 },
    { "t": "CAST", "actor": "A1", "skill": "blood_cross", "side": "DEFENDER", "cells": [0, 1, 3], "targets": ["D1"] },
    { "t": "HIT", "actor": "A1", "target": "D1", "kind": "HIT", "damage": 64, "crit": false, "hp": 1176, "shield": 0 },
    { "t": "STATUS_ADD", "target": "D1", "status": "BLEED", "rounds": 2, "stacks": 1, "source": "A1" },
    { "t": "MARK", "target": "D1", "element": "DARK", "rounds": 2 }
  ]
}
```

Mỗi sự kiện làm đổi máu đều kèm `hp` và `shield` sau khi đổi, nên client không tự cộng trừ và bỏ qua trận không bao giờ lệch kết quả.

## Kiểm thử

Core coi là xong khi đạt đủ các điều sau.

- [ ] Cùng hai đội, seed và phiên bản luật luôn cho cùng một biên bản.
- [ ] Mỗi buff, debuff, combo và thời điểm nội tại có ít nhất một test riêng.
- [ ] Mỗi combo có test nổ đúng và test không nổ lặp.
- [ ] 10.000 trận ngẫu nhiên chạy xong, không lỗi, không lặp vô hạn.
- [ ] Phát lại biên bản cho ra đúng máu cuối trận của mọi tướng.
- [ ] Thêm một tướng mới chỉ cần thêm file cấu hình.

## Đã chốt

Các số trong tài liệu là giá trị khởi điểm để chạy mô phỏng. Các quyết định dưới đây thì giữ nguyên, trừ khi mô phỏng cho thấy có vấn đề.

| Điểm | Quyết định |
| --- | --- |
| Số hiệp tối đa | 12 |
| Đánh thường để lại dấu hệ | Không |
| C1 và C2 cùng sẵn sàng | C1 dùng trước |
| Choáng đúng lượt thi triển | Mất chiêu, hồi lại từ đầu chu kỳ |
| Vị trí bị xáo trộn | Giữ số hiệp do chiêu quy định rồi về ô gốc |

## Chi tiết bổ sung khi viết code

Những chỗ luật chưa nói rõ, code đang làm như sau. Muốn đổi thì sửa ở đây.

- **Khống chế tính theo hiệp, nên cần Tốc Độ:** choáng 1 hiệp lên người đã đánh xong thì hết tác dụng ở cuối hiệp, hiệp sau họ vẫn đánh bình thường. Muốn chặn lượt thì phải ra tay trước mục tiêu, hoặc dùng choáng 2 hiệp. Câm lặng, đóng băng và khiêu khích cũng vậy.
- **Đóng băng** tan ngay khi trúng đòn của hệ Lửa.
- **Nội tại** không kích hoạt khi tướng đang bị choáng hoặc đóng băng.
- **Phản ứng** như phản kích, truy kích, nội tại không để lại dấu hệ và không nổ combo.
- **`SWAP`** đổi chỗ mục tiêu với đồng đội đứng ở hàng sau nhất của nó.
- **Mất máu dần và ô cháy** bỏ qua Thủ, nhưng bị khiên đỡ.
- **Mỗi cấp** tăng 8% Máu, Công, Thủ so với chỉ số gốc; Tốc Độ không tăng.
- **Seed** được trộn trước khi dùng, vì seed liên tiếp cho kết quả đầu trận gần giống nhau.
- **Sự kiện thêm trong biên bản:** `GROUND` khi có ô mang hiệu ứng. `CAST` của nội tại có `passive: true`.
- **Khiên** không cộng dồn: giữ khiên dày hơn.
- **15% sát thương mỗi hiệp từ hiệp 8** chỉ áp cho đòn đánh, không áp cho mất máu dần.
- **Gỡ, xóa, cướp buff** lấy cái gắn trước nhất. Loại có cờ `PERMANENT` (`UNDYING`, `DOOM`) thì không gỡ được, nhưng vẫn hết hạn.
- **Lùi hồi chiêu** (`COOLDOWN` dương) tính từ hiệp hiện tại nếu chiêu đang sẵn sàng; giảm hồi chiêu thì sớm nhất là hiệp sau.
- **Nội tại không khai báo vùng** tác dụng lên người gây ra sự kiện: `ON_HURT` là kẻ đánh, `ON_HIT` là mục tiêu trúng đầu tiên, `ON_KILL` là người vừa bị hạ, `ON_ALLY_DOWN` là đồng đội vừa gục, còn lại là chính mình.
- **Giới hạn số lần của nội tại** do từng tướng khai báo (`perTurn`, `perRound`, `perBattle`). Truy kích phải tự đặt `perTurn: 1`; code không ép.
- **Combo phần sau đòn** vẫn chạy khi mục tiêu đã gục, nên sát thương vẫn lan.
