# Đối chiếu buff và debuff của 64 tướng 5 sao

> Lập 2026-12-24, đã sửa hết các dòng sai (v278); bảng dưới là trạng thái sau khi sửa. Kế hoạch chung: `docs/KE_HOACH_RA_TUONG_5_SAO.md`.

**Cách làm:** lấy mọi buffer có `IsShow = 1` mà chiêu, nội tại, dạng biến hình và Vũ Khí Độc Quyền của tướng gọi tới (`TAB_Skill` → `TAB_Trigger` → `TAB_Buffer` → `TAB_Effect`), rồi so với trạng thái BE gắn trong 480 trận thử mỗi tướng và với `STATUS_META` của `battle.js`. Số trong bảng lấy ở Lv.3. Saber và Iori không có buff nào hiện trên người.

**Phạm vi:** đối chiếu có gắn hay không, thời hạn, số tầng, gỡ được hay không, icon, hiệu ứng và vị trí. Trị số của chiêu chủ động đọc thẳng từ bảng gốc lúc chạy; trị số của nội tại lấy từ mô tả bằng code viết tay, danh sách này chưa đo lại. Buffer ẩn (`IsShow = 0`) không nằm trong danh sách. Giảm trị liệu đầu trận của Tanjiro và phòng ST khác thường của Asuka để 4 lượt theo mô tả (bảng ghi 2 và 20).

**Ký hiệu:** ✅ khớp · ❌ sai tác dụng · 🔸 đúng tác dụng, sai hoặc thiếu hiển thị · 🔍 trận thử chưa kiểm được · ▫️ khớp, có ghi chú

| ✅ | ❌ | 🔸 | 🔍 | ▫️ | Tổng |
|---|---|---|---|---|---|
| 231 | 0 | 0 | 4 | 4 | 239 |

**Lời nguyền:** cột "Gỡ được" ghi theo bảng gốc (`Flag = 2`). Trong game, chủ dự án chốt ngày 2026-12-26 là không giải được bằng bất cứ hình thức nào (Q85, `BE_ORIGINAL_AUDIT.md` mục 3da).

## Còn lại

| Tướng | Buff / debuff | Từ | Vấn đề |
|---|---|---|---|
| Rimuru | Tăng tấn công | Raphael | 🔍 Chỉ chạy từ ô Viện Quân, trận thử không có |
| Rimuru | Tăng Thủ | Raphael | 🔍 Chỉ chạy từ ô Viện Quân, trận thử không có |
| Inoue Orihime | ST ma pháp tăng | Sức Mạnh Từ Chối | 🔍 Có code, trận thử không kích hoạt vì chỉ số Trị Liệu = 0 |
| Inoue Orihime | ST vật lý tăng | VK bậc 4 | 🔍 Có code, trận thử không kích hoạt vì chỉ số Trị Liệu = 0 |

## Đã sửa ở v278

| Tướng | Trước | Nay |
|---|---|---|
| Mikoto | {Phong Ấn} không bao giờ được gắn | sau Railgun phong ấn chắc chắn 3 địch ngẫu nhiên (Lv.1–2: 2 địch) theo script `$17` / `$16`; `report_1133`: cả 3 lần đều đủ mọi địch còn sống. Mô tả "50% tỉ lệ" có thể tính theo đội 6 người |
| Yhwach | {Thánh Biệt} cộng tới 99 tầng; hiện thừa icon tăng công | tối đa 4 tầng; ẩn icon như bảng |
| Hades, Beerus, Kirito, Tohka | Vũ Khí Độc Quyền Bậc 3 thiếu "thủ tăng 5%" | có; Kirito và Tohka không hiện icon (`IsShow = 0`) |
| DIO | địch hiện {Giảm Công} | địch hiện {Trộm Tấn Công} (`report_62504`: icon nằm trên địch) |
| Songoku, Asta, Orochi | không có icon buff của dạng biến hình / cộng dồn bạo kích | đủ icon theo bảng |
| Gojo | Vũ Khí Độc Quyền Bậc 2 không có icon | {Hấp thu khống chế}, {Hấp thu được trị liệu} trên tướng bị hấp thu |
| Levi, Beerus | hạ gục và cấm hồi sinh mà không báo | hiện chữ {Cấm Hồi Sinh}; icon vẫn không thấy vì mục tiêu đã gục, thanh HP ẩn |
| Beerus | hiện thừa icon tăng công của Sức mạnh phá hủy | chỉ còn hình `sbuff_31` như bảng |
| Homura, Levi, Bayonetta, Menethil, Asuka, Jotaro, Thor, Kaguya | sai icon, tên hoặc hiệu ứng | đúng bảng (`SKILL_BUFF_LOOK` trong `battle.js`) |

## Cỡ và chỗ đặt hình buff (v279)

Bản gốc vẽ hình buff cùng cỡ với tướng (0,30), đúng điểm đầu / thân / chân, không dịch thêm. Web trước đây tự thu nhỏ 11 trạng thái; đã bỏ hết phần tự chỉnh.

| Trạng thái | Hình | Cỡ trước | Cỡ nay |
|---|---|---|---|
| Khiên | `sbuff_9` | 0,21 | 0,30 |
| Khiêu Khích, Bị khiêu khích | `sbuff_8` | 0,18 | 0,30 |
| Choáng | `sbuff_3` | 0,26 | 0,30 |
| Trầm Mặc | `sbuff_2` | 0,24 | 0,30 |
| Thiêu Đốt | `sbuff_6` | 0,22 | 0,30 |
| Mất HP, Nội Thương Mất HP | `sbuff_4` | 0,22 | 0,30 |
| Trúng Độc | `sbuff_20` | 0,18 | 0,30 |
| Lời Nguyền | `sbuff_21` | 0,238 | 0,30 |
| Cấm Trị Liệu | `sbuff_26` | 0,17 | 0,30 |
| Hào quang Hình thái Ác Ma (Asta) | `sbuff_50` | 0,276 | 0,30 |

## Tên hiện trên web khác tên gốc

Tác dụng giống nhau, chỉ khác chữ.

| Tên gốc | Tên trên web | Số chỗ |
|---|---|---|
| Mệnh Lệnh Chiến Thuật-ATK | Mệnh Lệnh Chiến Thuật | 1 |
| Giáng Trị | Giảm được trị liệu | 1 |
| Tăng miễn vật lý | Tăng miễn S.Thương | 1 |
| Miễn pha pháp tăng | Tăng miễn S.Thương | 1 |

## Hỗn Loạn

### Yhwach

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Ấn Ký Reishi | Thánh Xướng-Thánh Vực Lễ Tán | 30% | 2 lượt |  | không gỡ được | `REISHI_MARK` | `buff_122`, `sbuff_44` | ✅ |
| Tăng miễn S.Thương | Chữ Thánh-A-Toàn Trí Toàn Năng | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Cấm hồi sinh | Heilig Pfeil Lớn | 100% | 1 lượt |  | debuff, thanh tẩy được | `REVIVE_BAN` | `buff_52`, `sbuff_26` | ✅ |
| Khắc Ấn Chữ Thánh | Khắc Ấn Chữ Thánh-Thánh Biệt | 100% | cả trận |  | không gỡ được | `HOLY_SEAL` | `buff_124` | ✅ |
| Thu hồi linh hồn | Khắc Ấn Chữ Thánh-Thánh Biệt | 100% | cả trận |  | không gỡ được | `SOUL_TAKEN` | `buff_125` | ✅ |
| Thánh Biệt | Khắc Ấn Chữ Thánh-Thánh Biệt | 100% | cả trận | tối đa 4 | không gỡ được | `HOLY_SLAY` | `buff_126`, `sbuff_43` | ✅ |

### DIO

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Khiêu khích | Phi Đao Dừng Thời Gian | 30% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `PROVOKED` | `buff_39`, `sbuff_8` | ✅ |
| Dừng thời gian | Xe Lu Dừng Thời Gian | 35% (tính kháng khống) | 1 lượt |  | không gỡ được | `TIME_STOP` | `buff_6250431`, `sbuff_49` | ✅ |
| Nội thương mất HP | Tắt thở | 70% (tính kháng khống) | 1 lượt | tối đa 1 | không gỡ được | `INNER_BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Trộm Tấn Công | Tắt thở | 70% (tính kháng khống) | 1 lượt | tối đa 1 | không gỡ được | `ATK_STOLEN` | `buff_31` | ✅ |
| DIO ban ơn | Tắt thở | 100% | cả trận |  | không gỡ được | `LIFE_STEAL_UP` | `buff_6250440` | ✅ |
| HIGH | Tắt thở | 100% | cả trận | tối đa 10 | không gỡ được | `HIGH` | `buff_6250441` | ✅ |
| Tăng miễn S.Thương | VK bậc 2 | 100% | 2 lượt |  | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Rimuru

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Choáng | Tơ Nhện Quấn Quanh | 30% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Giảm Bạo Kích | Thần nổi giận | 50% | 2 lượt |  | debuff, thanh tẩy được | `CRIT_DOWN` | `buff_41` | ✅ |
| Tăng miễn S.Thương | Raphael | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Tăng tấn công | Raphael | 100% | 2 lượt |  | buff, xóa được | — | — | 🔍 Chỉ chạy từ ô Viện Quân, trận thử không có |
| Tăng Thủ | Raphael | 100% | 2 lượt |  | buff, xóa được | — | — | 🔍 Chỉ chạy từ ô Viện Quân, trận thử không có |

### Kaguya

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Gudoudama | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Kháng | Gudoudama | 100% | 1 lượt |  | không gỡ được | `NULLIFY` | `buff_32` | ✅ |
| Tăng Bạo Kích | Gudoudama | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Tử Vong Duyên Trì | Thập Vĩ-Cây Thần | 100% | 1 lượt |  | không gỡ được | `DEATH_DELAY` | `buff_114` | ✅ |
| Tăng Bạo Kích | VK bậc 2 | 100% | 2 lượt | tối đa 99 | không gỡ được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng miễn S.Thương | VK bậc 2 | 100% | 2 lượt | tối đa 99 | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Tăng tấn công | VK bậc 4 | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |


## Ma Ám

### Songoku

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Lời nguyền | Kamehameha | 40% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Tăng tấn công | Super Saiyan | 100% | 4 lượt |  | không gỡ được | `ATK_UP` | `buff_31` | ✅ |
| Tăng miễn S.Thương | Super Saiyan | 100% | 4 lượt |  | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Super Armor | Super Saiyan | 100% | 4 lượt |  | không gỡ được | `SUPER_ARMOR` | `buff_75` | ✅ |
| Tăng S.Thương | Super Saiyan | 100% | 4 lượt |  | không gỡ được | `DMG_UP` | `buff_31` | ✅ |
| Lời nguyền | Chủng Tộc Hiếu Chiến | 70% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | Kaioken Kamehameha | 50% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |

### Hades

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Thiêu đốt | Trảm Hades | 100% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |
| Choáng | Không Gian Tử Vong | 50% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Tăng Thủ | VK bậc 3 | 100% | cả trận |  | không gỡ được | `DEF_UP` | `buff_49` | ✅ |

### Beerus

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Choáng | Tử Quang Cầu | 40% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Cấm hồi sinh | Đạn Thiêu Đốt | 100% | cả trận |  | debuff, thanh tẩy được | `REVIVE_BAN` | `buff_52`, `sbuff_26` | ✅ |
| Tăng Thủ | VK bậc 3 | 100% | cả trận |  | không gỡ được | `DEF_UP` | `buff_49` | ✅ |

### Sesshomaru

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Ấn Ký Yêu Lực | Phá Minh Đạo Tàn Nguyệt | 100% | 2 lượt |  | debuff, thanh tẩy được | `YOKAI_MARK` | `buff_65`, `sbuff_24` | ✅ |
| Ấn Ký Yêu Lực | Mitama 100% | 60% | 2 lượt |  | debuff, thanh tẩy được | `YOKAI_MARK` | `buff_65`, `sbuff_24` | ✅ |

### Diablo

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Trầm mặc | Mọi Thứ | 30% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `SILENCE` | `buff_33`, `sbuff_2` | ✅ |

### Asta

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Thiêu đốt | Lốc Đen | 70% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |
| Thiêu đốt | Trảm Ma-Trảm Vô Hạn | 70% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |
| Tăng tấn công | Phản Ma Pháp | 100% | 4 lượt | tối đa 4 | không gỡ được | `ATK_UP` | `buff_31` | ✅ |
| ST vật lý tăng | Phản Ma Pháp | 100% | 4 lượt | tối đa 3 | không gỡ được | `PHYS_DMG_UP` | `buff_31` | ✅ |
| Thiêu đốt | Sao Băng Đen | 80% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |
| Thiêu đốt | Trảm Ma Vô Hạn-Bỉ Ngạn | 100% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |

### Meliodas

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng ST ma pháp | Thần Thiên Trảm | 55% | 2 lượt |  | debuff, thanh tẩy được | `MAGIC_GUARD_DOWN` | `buff_27` | ✅ |
| Lời nguyền | Thần Thiên Trảm | 25% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Choáng | Enchantment-Hellblaze | 20% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Lời nguyền | Đao Bạo Nộ | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | VK bậc 2 | 25% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |

### Kuroki Gai

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Thiêu đốt | Dạ Xoa Xoay Vòng | 72% | 2 lượt |  | debuff, thanh tẩy được | `BURN` | `buff_21`, `sbuff_6` | ✅ |
| Choáng | Tật Phong Ma Lang Kiếm | 35% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### Ainz

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Lời nguyền | Kiểm Soát Trái Tim | 70% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | Bầu Trời Rơi Xuống | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Giảm tấn công | VK bậc 2 | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |
| Giảm miễn S.Thương | VK bậc 2 | 100% | 2 lượt |  | không gỡ được | `GUARD_DOWN` | `buff_27` | ✅ |

### Orochi

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Lời nguyền | Trụ Linh Khí (Trước khi biến hình) | 60% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | Mặt Trời Chiếu Sáng (Trước khi biến hình) | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Trước khi biến hình | Chuyển đổi trước và sau biến hình | 100% | 1 lượt |  | không gỡ được | `FORM_BEFORE` | `buff_79` | ✅ |
| Sau khi biến hình | Chuyển đổi trước và sau biến hình | 100% | 1 lượt |  | không gỡ được | `FORM_AFTER` | `buff_80` | ✅ |
| Mê hoặc | Thần Chỉ Kính (Sau khi biến hình) | 40% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `CHARM` | `buff_64`, `sbuff_15` | ✅ |
| Lời nguyền | Thần Chỉ Kính (Sau khi biến hình) | 60% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | Thiên Chi Tài Quyết (Sau khi biến hình) | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | VK bậc 2 | 50% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |

### Gojo Satoru

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng miễn S.Thương | Lục Nhãn | 100% | 4 lượt | tối đa 5 | không gỡ được | `DAMAGE_REDUCTION` | `buff_49`, `sbuff_42` | ✅ |
| Tăng tấn công | Lục Nhãn | 100% | cả trận | tối đa 3 | không gỡ được | `ATK_UP` | `buff_31` | ✅ |
| Khoảng Trống Vô Tận | Triển khai {Khoảng Trống Vô Tận} | 100% | cả trận |  | không gỡ được | — | — | ▫️ Khớp; bảng không có icon (0) |
| Hấp thu khống chế | VK bậc 2 | 100% | 1 lượt |  | không gỡ được | `CTRL_ABSORB` | `buff_120` | ✅ |
| Hấp thu được trị liệu | VK bậc 2 | 100% | 1 lượt |  | không gỡ được | `HEAL_ABSORB` | `buff_121` | ✅ |

### Menethil

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Lời nguyền | Frostmourne Thèm Khát | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Tăng miễn S.Thương | Frostmourne Thèm Khát | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_40` | ✅ |
| Lời nguyền | Tách Lấy Linh Hồn | 58% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Choáng | Tách Lấy Linh Hồn | 30% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Lời nguyền | Phù Văn Lời nguyền | 80% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Phá giáp | VK bậc 2 | 100% | 2 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |

### Sasuke

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Trầm mặc | Sasuke·Amaterasu | 55% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `SILENCE` | `buff_33`, `sbuff_2` | ✅ |
| Lời nguyền | Sasuke·Amaterasu | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Lời nguyền | Viêm Độn-Sasuke | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Giáp Uy Trang | Uy Trang-Sasuke | 100% | 1 lượt |  | không gỡ được | `GUARD_ARMOR` | `buff_86`, `sbuff_39` | ✅ |
| Tăng miễn vật lý | VK bậc 2 | 100% | 2 lượt | tối đa 99 | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Miễn pha pháp tăng | VK bậc 2 | 100% | 2 lượt | tối đa 99 | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Homura

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Khiên | Lông Vũ Phản Bội | 100% | 2 lượt |  | không gỡ được | `SHIELD` | `buff_49`, `sbuff_9` | ✅ |
| Cấm Trị Liệu | Ngọc Linh Hồn | 100% | 2 lượt |  | debuff, thanh tẩy được | `HEAL_REDUCE` | `buff_55`, `sbuff_26` | ✅ |
| Giảm chính xác | Ngọc Linh Hồn | 100% | 2 lượt |  | debuff, thanh tẩy được | `ACC_DOWN` | `buff_58` | ✅ |
| Giảm tấn công | Ngọc Linh Hồn | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |
| Trúng độc | Ngọc Linh Hồn | 100% | 2 lượt |  | debuff, thanh tẩy được | `POISON` | `buff_46`, `sbuff_20` | ✅ |
| Tăng tấn công | Ngọc Linh Hồn | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Giảm tấn công | Homura | 100% | 2 lượt |  | không gỡ được | `ATK_DOWN` | `buff_30` | ✅ |
| Giảm tấn công | VK bậc 4 | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |

### Inori Yuzuriha

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Ca Sĩ Cầu Nguyện | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng Bạo Kích | Ca Sĩ Cầu Nguyện | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng Thủ | Virus Apocalypse | 100% | 2 lượt |  | buff, xóa được | `DEF_UP` | `buff_34` | ✅ |
| Khiên | Thủ Hộ Cuối Cùng | 100% | 2 lượt |  | không gỡ được | `SHIELD` | `buff_49`, `sbuff_9` | ✅ |
| Lời nguyền | Tinh Hóa Dịch Chuyển | 100% | 2 lượt |  | debuff, thanh tẩy được | `CURSE` | `buff_48`, `sbuff_21` | ✅ |
| Tăng Chính Xác | VK bậc 2 | 100% | 2 lượt |  | buff, xóa được | `ACC_UP` | `buff_40` | ✅ |
| Tăng miễn S.Thương | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Bayonetta

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Phá giáp | Wicked Weave | 70% | 3 lượt |  | không gỡ được | `DEF_DOWN` | `buff_27` | ✅ |
| Witch Blessings | Fortissimo | 100% | 2 lượt |  | không gỡ được | `WITCH_BLESS` | `buff_130`, `sbuff_45` | ✅ |
| Trúng độc | Fortissimo | 100% | 3 lượt |  | debuff, thanh tẩy được | `POISON` | `buff_46`, `sbuff_20` | ✅ |
| Giảm được trị liệu | Witch Time | 100% | 1 lượt |  | debuff, thanh tẩy được | `HEAL_REDUCE` | `buff_55` | ✅ |
| Tăng né | Witch Time | 100% | cả trận |  | không gỡ được | `DODGE_UP` | `buff_72` | ✅ |
| Tăng tốc | Witch Time | 100% | 1 lượt |  | không gỡ được | `SPD_UP` | `buff_72` | ✅ |
| Giảm tấn công | VK bậc 2 | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |
| Tăng tấn công | VK bậc 4 | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |


## Thần Minh

### Gioanna

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Thần Minh Phán Quyết | 30% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Choáng | Thánh nữ Hồng Liên | 100% (tính kháng khống) | 2 lượt |  | không gỡ được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### Ishtar

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Chịu S.Thương Vật Lý tăng | Mũi Tên Sao Rơi | 50% | 4 lượt |  | debuff, thanh tẩy được | `PHYS_GUARD_DOWN` | `buff_27` | ✅ |
| Hấp Thụ Kháng Bạo | An Gal Ta Kigal She | 50% | cả trận |  | không gỡ được | `CRIT_RES_DRAIN` | `buff_41` | ✅ |
| Vương Miện Lấp Lánh | Vương Miện Lấp Lánh | 100% | cả trận |  | không gỡ được | `CROWN` | `buff_83` | ✅ |
| Tăng tấn công | Vương Miện Lấp Lánh | 100% | 1 lượt | tối đa 5 | không gỡ được | `ATK_UP` | `buff_31` | ✅ |

### Yatogami Tohka

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Chúc Phúc Ngai Vàng | Sandalphon | 100% | 2 lượt |  | không gỡ được | `THRONE_BLESS` | dấu chấm, `sbuff_36` | ▫️ Khớp; icon `buff_82` không có trong APK, web hiện dấu chấm |
| Giải phóng Thần Lực | Kabala-Malkuth | 100% | cả trận | tối đa 1 | không gỡ được | `DIVINE_RELEASE` | `buff_83`, `sbuff_37` | ✅ |

### Luffy

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Đồng Hóa Cao Su | Tia Chớp Cao Su | 60% | 2 lượt |  | debuff, thanh tẩy được | `RUBBER` | `buff_415181` | ✅ |
| Haki vũ trang | Quả Cao Su | 100% | cả trận |  | không gỡ được | `HAKI` | `buff_4151842` | ✅ |
| Vua Hải Tặc | Hình thái Quả thức tỉnh Nika | 100% | cả trận |  | buff, xóa được | `PIRATE_KING` | `buff_4151841` | ✅ |

### Gilgamesh

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Dáng Dấp Vương Giả | Gate of Babylon | 100% | 2 lượt |  | buff, xóa được | `KING_GUARD` | `buff_45`, `sbuff_34` | ✅ |
| Tăng ST ma pháp | Gate of Babylon | 100% | 2 lượt |  | debuff, thanh tẩy được | `MAGIC_GUARD_DOWN` | `buff_27` | ✅ |
| Mù | Enuma Elish | 30% | 2 lượt |  | debuff, thanh tẩy được | `BLIND` | `buff_63` | ✅ |
| Tăng tấn công | Gilgamesh | 100% | 1 lượt |  | không gỡ được | `ATK_UP` | `buff_31` | ✅ |
| Tăng bạo thương | Gilgamesh | 100% | 1 lượt |  | không gỡ được | `CRIT_DMG_UP` | `buff_28` | ✅ |
| Trầm mặc | VK bậc 2 | 10% | 2 lượt |  | debuff, thanh tẩy được | `SILENCE` | `buff_33`, `sbuff_2` | ✅ |

### Kurumi

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Giảm tấn công | Zayin | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |

### Mikoto

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Cảm Điện | Sấm Sét | 50% | 3 lượt |  | debuff, thanh tẩy được | `SHOCK` | `buff_116`, `sbuff_16` | ✅ |
| Choáng | Railgun | 45% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Phong ấn | Nhiễu Điện Từ | 100% | 2 lượt |  | debuff, thanh tẩy được | `SEAL` | `buff_70`, `sbuff_19` | ✅ |

### Lelouch

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Geass | Geass | 100% | 2 lượt |  | debuff, thanh tẩy được | `GEASS` | `buff_119`, `sbuff_40` | ✅ |
| Mệnh Lệnh Chiến Thuật-ATK | Pháo Kích Cường Lạp Tử | 100% | 2 lượt |  | không gỡ được | `TACTIC_ORDER` | `buff_118`, `sbuff_41` | ✅ |
| Khiêu khích | VK bậc 2 | 25% | 1 lượt |  | debuff, thanh tẩy được | `PROVOKED` | `buff_39`, `sbuff_8` | ✅ |

### Valkyrie

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Khiêu khích | Thẩm Phán Thương Thánh | 20% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `PROVOKED` | `buff_39`, `sbuff_8` | ✅ |
| Tăng miễn S.Thương | Thẩm Phán Thương Thánh | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Khiên | Thủ Hộ Anh Linh | 100% | 2 lượt |  | không gỡ được | `SHIELD` | `buff_49`, `sbuff_9` | ✅ |

### Thần Sấm Thor

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Phá giáp | Búa Sấm Thức Tỉnh | 70% | 2 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |
| Giảm tấn công | Búa Sấm Thức Tỉnh | 100% | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |
| Chịu sát thương | Búa Sấm Thức Tỉnh | 100% | 3 lượt |  | debuff, thanh tẩy được | `DMG_TAKEN_UP` | `buff_27` | ✅ |
| Phục hồi chậm | Búa Sấm Trỗi Dậy | 100% | 2 lượt |  | không gỡ được | `SLOW_HEAL` | dấu chấm | ▫️ Khớp; icon `buff_84` không có trong APK, web hiện dấu chấm |
| Bảo vệ tuyệt đối | Tia chớp hiệp trợ | 100% | 1 lượt |  | không gỡ được | `DAMAGE_GUARD` | `buff_49`, `sbuff_32` | ▫️ Khớp; icon `buff_85` không có trong APK, web dùng `buff_49` |
| Tăng miễn S.Thương | Tia chớp hiệp trợ | 100% | 2 lượt | tối đa 1 | không gỡ được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Asuka Langley

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Bảo vệ | Vách Tim | 100% | 2 lượt | tối đa 1 | không gỡ được | `DAMAGE_GUARD` | `buff_109` | ✅ |
| Khiên | Vách Tim | 100% | 2 lượt |  | không gỡ được | `SHIELD` | `buff_49`, `sbuff_46` | ✅ |
| Phòng ST khác thường tăng | Sứ Đồ Hóa | 100% | cả trận |  | không gỡ được | `ABN_GUARD_UP` | `buff_135` | ✅ |
| Ấn Ký Sứ Đồ | Sứ Đồ Hóa | 60% | cả trận | tối đa 10 | không gỡ được | `APOSTLE_MARK` | `buff_132`, `sbuff_47` | ✅ |
| Tăng Bạo Kích | VK bậc 2 | 100% | 3 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng miễn S.Thương | VK bậc 2 | 100% | 3 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Belldandy

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Sức Mạnh Hiện Tại | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng Bạo Kích | Sức Mạnh Hiện Tại | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Kết Giới Linh Hồn | Ánh Sáng Thiên Giới | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_SHARE` | `buff_76`, `sbuff_17` | ✅ |
| Tăng Bạo Kích | VK bậc 2 | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng miễn vật lý | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `PHYS_GUARD_UP` | `buff_49` | ✅ |

### Athena

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Phá giáp | Ánh Sáng Trừng Phạt | 76% | 2 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |
| Tăng tấn công | Quà Tặng Oliu | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Phá giáp | Nữ Thần Chiến Tranh | 60% | 3 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |
| Giáng Trị | VK bậc 2 | 100% | 2 lượt |  | debuff, thanh tẩy được | `HEAL_REDUCE` | `buff_55` | ✅ |
| Tăng miễn S.Thương | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Madoka

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Ấn Ký Linh Hồn | Mưa Cứu Tế | 100% | 2 lượt |  | buff, xóa được | `SOUL_MARK` | `buff_76` | ✅ |
| Tăng tấn công | VK bậc 2 | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng miễn S.Thương | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Inoue Orihime

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng Bạo Kích | Shiten Koshun | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Chịu sát thương | Shiten Koshun | 100% | 2 lượt |  | debuff, thanh tẩy được | `DMG_TAKEN_UP` | `buff_27` | ✅ |
| ST ma pháp tăng | Sức Mạnh Từ Chối | 100% | 1 lượt |  | không gỡ được | — | — | 🔍 Có code, trận thử không kích hoạt vì chỉ số Trị Liệu = 0 |
| ST vật lý tăng | VK bậc 4 | 100% | 1 lượt |  | không gỡ được | — | — | 🔍 Có code, trận thử không kích hoạt vì chỉ số Trị Liệu = 0 |


## Khoa Học

### Mikasa

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Bình tĩnh | Bình Tĩnh Chống Địch | 100% | 2 lượt |  | không gỡ được | `CALM` | `buff_40`, `sbuff_35` | ✅ |
| Ấn Ký Mikasa | Huyết Thống Mikasa | 100% | cả trận | tối đa 10 | không gỡ được | `MIKASA_MARK` | `buff_59` | ✅ |
| Ấn Ký Mikasa | VK bậc 2 | 100% | cả trận | tối đa 10 | không gỡ được | `MIKASA_MARK` | `buff_59` | ✅ |

### Levi

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Giảm được trị liệu | Đôi Cánh Tự Do | 100% | 2 lượt |  | debuff, thanh tẩy được | `HEAL_REDUCE` | `buff_55` | ✅ |
| Cấm hồi sinh | Tay Trái Cầm Đao | 80% | cả trận |  | không gỡ được | `REVIVE_BAN` | `buff_52`, `sbuff_26` | ✅ |

### Saitama

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Trầm mặc | Đấm Thường Liên Hoàn | 59% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `SILENCE` | `buff_33`, `sbuff_2` | ✅ |
| Choáng | VK bậc 4 | 30% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### Angemon

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Cấm Trị Liệu | Cú Đấm Thiên Đường | 100% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `HEAL_BLOCK` | `buff_55`, `sbuff_26` | ✅ |
| Phá giáp | Thiên Sứ Phán Quyết | 60% | 2 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |

### Angewomon

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Choáng | Tử Quang Thiên Đường | 25% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### Maple

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Khiêu khích | Độc Long | 70% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `PROVOKED` | `buff_39`, `sbuff_8` | ✅ |
| Tăng miễn S.Thương | Khiên Tấn Công | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Miku

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | livestart | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng Chính Xác | VK bậc 2 | 100% | 2 lượt |  | buff, xóa được | `ACC_UP` | `buff_40` | ✅ |
| Tăng miễn S.Thương | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |

### Ayanami Rei

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tốc | Giáo Vận Mệnh Sửa Đổi | 100% | 2 lượt |  | buff, xóa được | `SPD_UP` | `buff_72` | ✅ |
| Tăng tấn công | Giáo Vận Mệnh Sửa Đổi | 100% | 1 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng tấn công | Giáo Vận Mệnh Chúc Phúc | 100% | 1 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng tốc | Giáo Vận Mệnh Chúc Phúc | 100% | 1 lượt |  | buff, xóa được | `SPD_UP` | `buff_72` | ✅ |
| Ấn Ký Diệt Thần | Giáo Diệt Thần | 100% | cả trận | tối đa 10 | debuff, thanh tẩy được | `GOD_SLAYER_MARK` | `buff_74` | ✅ |


## Ma Pháp

### Ichigo

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Thiên Vũ Liên Tấn | 100% | 3 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng bạo thương | Thiên Vũ Liên Tấn | 100% | 3 lượt |  | buff, xóa được | `CRIT_DMG_UP` | `buff_28` | ✅ |
| Giảm Bạo Kích | Nguyệt Nha Thiên Xung | 70% | 2 lượt |  | debuff, thanh tẩy được | `CRIT_DOWN` | `buff_41` | ✅ |
| Tăng tấn công | Phản Ứng Hư Thực | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng Bạo Kích | VK bậc 2 | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |

### Tanjiro

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Cấm hồi sinh | Thức thứ hai: Thủy Xa | 65% | 3 lượt |  | debuff, thanh tẩy được | `REVIVE_BAN` | `buff_52`, `sbuff_26` | ✅ |
| Giảm trị liệu | Thức thứ hai: Thủy Xa | 100% | 3 lượt |  | debuff, thanh tẩy được | `HEAL_OUT_DOWN` | `buff_54` | ✅ |
| Giam cầm | Làn sóng lưu chuyển phức tạp | 37% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `FREEZE` | `buff_56`, `sbuff_14` | ✅ |
| Giảm trị liệu | Điệu múa Kagura | 100% | 2 lượt |  | debuff, thanh tẩy được | `HEAL_REDUCE` | `buff_54` | ✅ |

### Kirisame Marisa

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Giảm tốc | 【BlazingStar】 | 50% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `SPD_DOWN` | `buff_24` | ✅ |
| Giam cầm | 【StarDustReverie】 | 30% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `FREEZE` | `buff_56`, `sbuff_14` | ✅ |

### Shana

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Giảm Bạo Kích | Shinku-Thẩm phán luận tội | 50% | 2 lượt |  | debuff, thanh tẩy được | `CRIT_DOWN` | `buff_41` | ✅ |
| Giam cầm | Shinku-Phi diệm | 55% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `FREEZE` | `buff_56`, `sbuff_14` | ✅ |
| Khiên | Shinku-Phi diệm | 100% | 2 lượt |  | không gỡ được | `SHIELD` | `buff_49`, `sbuff_9` | ✅ |
| Tăng Bạo Kích | Trời Đất Tan Vỡ | 100% | 1 lượt |  | không gỡ được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng tấn công | Trời Đất Tan Vỡ | 100% | 1 lượt |  | không gỡ được | `ATK_UP` | `buff_31` | ✅ |

### Esdese

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Giảm tốc | Bạch Băng Toái Si | 60% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `SPD_DOWN` | `buff_24` | ✅ |
| Giảm tấn công | Bạch Băng Toái Si | 60% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `ATK_DOWN` | `buff_30` | ✅ |
| Giam cầm | Đóng băng | 40% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `FREEZE` | `buff_56`, `sbuff_14` | ✅ |
| Kết Giới Hàn Băng | Nữ Hoàng Băng Giá | 100% | 2 lượt |  | không gỡ được | `ICE_FIELD` | `buff_1024` | ✅ |
| Giảm miễn S.Thương | VK bậc 2 | 60% | 2 lượt |  | không gỡ được | `GUARD_DOWN` | `buff_27` | ✅ |

### Titania

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Khiêu khích | Kiếm Liêu Loạn | 60% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `PROVOKED` | `buff_39`, `sbuff_8` | ✅ |
| Tăng miễn S.Thương | Song Kiếm Kim Cương | 100% | 3 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Tăng kháng khống chế | Song Kiếm Kim Cương | 100% | 3 lượt |  | buff, xóa được | `CTRL_RES_UP` | `buff_34` | ✅ |

### Kujo Jotaro

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Choáng | Oraora | 100% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |
| Bảo vệ | Thủ Hộ Bạch Kim | 100% | 2 lượt | tối đa 1 | không gỡ được | `DAMAGE_GUARD` | `buff_109` | ✅ |
| Tăng miễn S.Thương | Thủ Hộ Bạch Kim | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Chịu S.Thương Vật Lý tăng | VK bậc 2 | 100% | 2 lượt |  | debuff, thanh tẩy được | `PHYS_GUARD_DOWN` | `buff_27` | ✅ |

### Illya

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Trị Liệu Ma Thuật | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |

### Rem

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Tăng tấn công | Chúc Phúc Ma Lực | 100% | 2 lượt |  | buff, xóa được | `ATK_UP` | `buff_31` | ✅ |
| Tăng Bạo Kích | Kiểm soát lửa | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |
| Tăng miễn S.Thương | VK bậc 4 | 100% | 2 lượt | tối đa 1 | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |


## Chiến Đấu

### Akame

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Trộm Tấn Công | Độc Chú | 100% | 2 lượt |  | không gỡ được | `ATK_UP` | `buff_31` | ✅ |
| Giảm tấn công | Độc Chú | 100% | 2 lượt |  | không gỡ được | `ATK_DOWN` | `buff_30` | ✅ |
| Mất HP | Chôn vùi | 90% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Mê hoặc | Chôn vùi | 25% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `CHARM` | `buff_64`, `sbuff_15` | ✅ |
| Trầm mặc | Hiện Hóa Sát Ý | 50% (tính kháng khống) | 2 lượt |  | debuff, thanh tẩy được | `SILENCE` | `buff_33`, `sbuff_2` | ✅ |

### Kenshiro

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Choáng | Bắc Đẩu Tàn Hối Quyền | 40% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### BLACK

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Phá giáp | Đại Bác Nham Thạch | 50% | 2 lượt |  | debuff, thanh tẩy được | `DEF_DOWN` | `buff_27` | ✅ |
| Choáng | Súng máy bắn phá | 100% (tính kháng khống) | 2 lượt |  | không gỡ được | `STUN` | `buff_63`, `sbuff_3` | ✅ |

### Krato

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Linh Hồn Sparta | 100% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Tăng né | Thần Chiến Tranh nỗi giận | 100% | 2 lượt |  | buff, xóa được | `DODGE_UP` | `buff_72` | ✅ |

### Asuna

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Horizontal Square | 90% | 3 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Nội thương mất HP | VK bậc 3 | 100% | 1 lượt |  | debuff, thanh tẩy được | `INNER_BLEED` | `buff_23`, `sbuff_4` | ✅ |

### Kirito

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Xuất huyết nhiều | Trảm Kép Hình Quạt | 80% | 2 lượt |  | không gỡ được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Mất HP | Star Burst Stream | 100% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |

### Kakashi

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Shuriken | 60% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |

### Hiei

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Kiếm Tà Vương Viêm Sát | 72% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Mù | Viêm Sát Hắc Long Ba | 60% (tính kháng khống) | 1 lượt |  | debuff, thanh tẩy được | `BLIND` | `buff_63` | ✅ |

### Akuma

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Mất HP | Raging Demon | 90% | 2 lượt |  | debuff, thanh tẩy được | `BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Tăng miễn S.Thương | Thần-Akuma | 100% | 2 lượt |  | buff, xóa được | `DAMAGE_REDUCTION` | `buff_49` | ✅ |
| Nội thương mất HP | Dao Động Sát Ý | 100% | 1 lượt |  | debuff, thanh tẩy được | `INNER_BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Nội thương mất HP | VK bậc 2 | 80% | 1 lượt |  | debuff, thanh tẩy được | `INNER_BLEED` | `buff_23`, `sbuff_4` | ✅ |
| Nội thương mất HP | VK bậc 3 | 100% | 1 lượt |  | debuff, thanh tẩy được | `INNER_BLEED` | `buff_23`, `sbuff_4` | ✅ |

### Tsunade

| Buff / debuff gốc | Từ | Tỉ lệ | Thời hạn | Tầng | Gỡ được | BE | FE: icon, hiệu ứng | Kết luận |
|---|---|---|---|---|---|---|---|---|
| Chịu sát thương | Sức Mạnh Động Đất | 80% | 3 lượt |  | debuff, thanh tẩy được | `DMG_TAKEN_UP` | `buff_27` | ✅ |
| Khiên Lửa | Khiên Xích Dương | 100% | 3 lượt |  | buff, xóa được | `FLAME_SHIELD` | `buff_45`, `sbuff_10` | ✅ |
| Tăng Bạo Kích | VK bậc 4 | 100% | 2 lượt |  | buff, xóa được | `CRIT_UP` | `buff_28` | ✅ |

