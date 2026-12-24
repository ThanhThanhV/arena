# battle-core: cấu trúc và cách mở rộng

Cửa vào duy nhất là `BattleSimulator.simulate(attackers, defenders, seed)`, trả về `BattleReport`.

## Cấu trúc
| Package | Trách nhiệm |
|---|---|
| `battle` | API công khai và `Rules` (mọi con số chung) |
| `battle.model` | Khai báo bất biến đọc từ JSON, kiểm tra lỗi lúc nạp |
| `battle.effect` | Mỗi loại hiệu ứng là một class, nối với cấu hình ở `EffectRegistry` |
| `battle.engine` | Trạng thái và vòng đời một trận |
| `battle.support` | Đọc, ghi JSON |

Trong `engine`, mỗi class một việc: `BattleEngine` (hiệp và lượt), `Caster` (tung chiêu, combo, nội tại), `Combat` (máu, khiên, gục), `Statuses` (buff, debuff), `Movement` (dời chỗ), `Targeting` (chọn tâm vùng).

## Dữ liệu
| File trong `resources/battle` | Nội dung |
|---|---|
| `statuses.json` | 19 buff, 20 debuff |
| `elements.json` | Hệ, khắc hệ, combo |
| `heroes/*.json` | 10 tướng mẫu; `index.json` là danh sách, nạp qua `HeroRoster` |

## Muốn thêm thì làm gì
| Thêm | Sửa ở đâu |
|---|---|
| Tướng | Một file trong `heroes/`, id trong `index.json`, và hình ở `client/src/data/heroes.ts` |
| Buff, debuff đổi chỉ số, mất máu, hồi máu, hoặc ghép các cờ có sẵn | Một mục trong `statuses.json` và một test cùng tên |
| Hệ hoặc combo | `elements.json` và một test cùng tên |
| Loại hiệu ứng mới | Một class trong `effect/` và một dòng ở `EffectRegistry.standard()` |
| Chỉ số mới | `Stat`, rồi dùng nó ở nơi cần |
| Hành vi buff hoàn toàn mới | Một cờ trong `StatusDef.Flag`, rồi kiểm tra cờ ở nơi cần |
| Kiểu dời chỗ | `MoveEffect.Mode` và `Movement` |
| Thời điểm nội tại | `PassiveDef.Trigger` và gọi `Caster.fire` |

Ví dụ thêm debuff "Rỉ sét", giảm Thủ và một nửa mức đó cho Tốc Độ, cộng dồn 3 tầng:
```json
{ "id": "RUST", "name": "Rỉ sét", "kind": "DEBUFF", "stacking": "STACK", "maxStacks": 3,
  "modifiers": [{ "stat": "DEF", "factor": -1 }, { "stat": "SPD", "factor": -0.5 }] }
```
Dùng trong chiêu: `{ "type": "STATUS", "status": "RUST", "value": 0.1, "rounds": 2 }`.

## Khai báo buff, debuff
| Trường | Ý nghĩa |
|---|---|
| `kind` | `BUFF` hoặc `DEBUFF`; quyết định bị kháng, thanh tẩy hay xóa |
| `stacking`, `maxStacks` | `REFRESH` (mặc định) hoặc `STACK` |
| `modifiers` | Chỉ số thay đổi = `value` × `factor` × số tầng. `when`: `ALWAYS`, `PER_ADJACENT_ALLY`, `WHEN_ALONE` |
| `tick` | `DAMAGE_EACH_ROUND`, `HEAL_EACH_ROUND`, `DAMAGE_ON_EXPIRE`; chiêu dùng `ratio` thay cho `value` |
| `flags` | `SKIP_TURN`, `BASIC_ONLY`, `FORCED_TARGET`, `BLOCK_PASSIVE`, `BLOCK_MOVE`, `BLOCK_DEBUFF`, `BLOCK_REVIVE`, `UNDYING`, `HIDDEN`, `PERMANENT` |
| `breakOnElement` | Trúng đòn của hệ này thì tan |

## Loại hiệu ứng của chiêu
Trong một chiêu: nhóm sát thương chạy trước, rồi các hiệu ứng khác, dời chỗ cuối cùng. Trường `to` nhận `TARGETS` (mặc định), `SELF`, `AROUND`.

| `type` | Trường |
|---|---|
| `DAMAGE` | `ratio`, `hits`, `pierce`, `execute {below, bonus}`, `lifesteal`, `splash` |
| `STATUS` | `status`, `value` hoặc `ratio`, `rounds`, `chance`, `to` |
| `HEAL`, `SHIELD` | `ratio`, `to`; khiên có thêm `rounds` |
| `BREAK_SHIELD` | `to` |
| `CLEANSE`, `DISPEL`, `STEAL_BUFF` | `count`, `chance` |
| `REVIVE` | `hp` |
| `EXTRA_TURN` | `chance` |
| `COOLDOWN` | `turns` (dương là lùi), `chance`, `to` |
| `GROUND` | `status`, `ratio`, `rounds` |
| `MOVE` | `mode`, `rounds`, `chance` |
| `SHARE_DAMAGE`, `SHARE_HEAL` | `share`, `to`; dùng trong combo |

Phản kích và truy kích không phải loại riêng: chúng là nội tại `ON_HURT` hoặc `ON_HIT` chứa `DAMAGE`, giới hạn bằng `perTurn`, `perRound`, `perBattle`.
