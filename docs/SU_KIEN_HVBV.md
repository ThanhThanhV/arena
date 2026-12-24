# Sự kiện của bản gốc (F53)

> Nguồn: `TAB_ActivityDescribe` (606 dòng, 208 mã), `app/activity/*.lua` (148 tệp), `res/ccs/UIActivity*.csb`. Lập ngày 2026-12-23, v268.

## Vì sao không dựng hết được từ APK

Client gốc chỉ giữ **khung** của sự kiện: màn hình, tên, biểu tượng. Mốc cần đạt, phần thưởng, giá, thời gian mở đều do server gửi trong `rule[]` (`condition`, `award`, `describe`) và không nằm trong APK. Dự án có quy tắc không tự nghĩ ra số liệu, nên chỉ những sự kiện có đủ bảng `TAB_*` mới được dựng.

Các mã 1–130 là **tên trang bìa** gom nhiều sự kiện con theo mùa (Giáng Sinh, Trung Thu…), không phải sự kiện riêng nên không liệt kê.

## Bảng theo mã sự kiện

| Mã | Ví dụ tên | Màn gốc | Số đợt | Tình trạng |
|---|---|---|---|---|
| 497 | Tôi đặt mua | `UISubscribe` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 498 | Chia sẻ có quà | `UIActivityInvitePlayer` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 499 | Quà Hạn Giờ | `UIActivityLimit` | 1 | Chưa làm: gói mua có hạn, trùng các gói ở Đặc Quyền |
| 500 | Tải Ngay Rinh Quà | `UIDownloadReward` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 501 | Đặc quyền | `UIRechargeTitle` | 1 | **Đã có** — 2 đặc quyền bán bằng Kim Cương (v268); 6 đặc quyền còn lại bán bằng tiền thật |
| 502 | Mạnh Hơn | `UIActivityGift` | 1 | **Đã có** — Mạnh Hơn (v268) |
| 1001 | Quà 8 ngày | `UIActivityEight, UIActivityNewEight` | 2 | **Đã có** — Quà 8 Ngày |
| 1002 | Mừng MCM; Mục Tiêu 7 Ngày; Hoa Thái Hội Chương | `UIActivityCaden, UIActivityNewParty, UIActivityParty` | 4 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1003 | Ký Tên | `UIWelfareTitleSign` | 1 | **Đã có** — Điểm danh |
| 1004 | Quà tăng cấp | `UIActivityTitleLv` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1005 | Tập Kết | `UIActivityTitleRally` | 2 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1006 | Tích kim | `UIActivityTitleGold` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1007 | Búa Sao Băng; Chiến Thần; Giáp Yêu Tinh | `UIActivityTitleHang` | 7 | Gộp vào Đổi Hạn Giờ (cùng kiểu gom vật phẩm rồi đổi) |
| 1009 | Thẻ Tháng Bạch Kim; Thẻ Tháng | `UIWelfareGoldCard, UIWelfareSilverCard` | 2 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1010 | Trưởng Thành; Quỹ Thức Tỉnh | `UIWelfareFund` | 5 | **Đã có** — Quỹ trưởng thành |
| 1011 | Quà Nạp Đầu; Rút 70 lần | `UIActivityFirstBig, UIActivityLottery` | 3 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1012 | Nạp liên tục; Quà Mỗi Ngày | `UIActivityFirst, UIActivityTitleCumRecharge` | 2 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1013 | Lịch Luyện | `UIActivityTitleExp` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1014 | Tác chiến nhanh | `UIActivityTitleSpeed` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1015 | Mê Cung Tàn Tích | `UIActivityTitleRisk` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1016 | Lỗ Hổng Xuyên Không | `UIActivityTitleMaze` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1017 | Online ngày vàng | `UIActivityWork` | 1 | **Đã có** — Online (Phúc Lợi) |
| 1018 | Siêu Nhân Trở Lại | `UIActivityWind` | 1 | Chưa làm: chỉ là bảng nhiệm vụ, trùng Hoạt Động |
| 1019 | Nhiệm vụ (Chưa chế tác) | `UIActivityWind` | 1 | Chưa làm: bản gốc cũng ghi chưa chế tác |
| 1020 | Đoạt Bảo; Hades Đoạt Bảo; Tiệc Bàn Tròn | `UIActivityLord` | 36 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1021 | Bí Mật Hộp Ma Thuật; Ghi Chép Thám Hiểm | `UIActivityBox, UIActivityNote` | 2 | **Đã có một phần** — Ghi Chép Thám Hiểm ở mục Hoạt Động (v271); Hộp Ma Thuật chưa làm |
| 1022 | Thẻ Tuần Ưu Đãi; Thẻ Tuần Ấn Ký; Thẻ Tuần KC | `UIActivityCardFund, UIActivityLuxury` | 10 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1023 | Đổi Nhiều Đúng Nhiều | `UIActivityWind` | 1 | Gộp vào Đổi Hạn Giờ |
| 1024 | Albedo; Kamado Nezuko; Roxy | `UIActivitySupportGo` | 9 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1025 | Phúc Lợi Tuần; Anh Hùng; Ưu đãi | `UIActivityDuelCard, UIActivityExtra, UIActivityPoten, UIActivitySupportBuy, UIActivityTitleGif, UIActivityTitlePrefer, UIActivityTitlePrivilegeCut, UIRemSkinBuy, UIRemSkinBuyMore, UIWelfareWeek` | 94 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1026 | Quà Ngày; Quà Triệu Hồi; Quà Ưu Đãi | `UIActivityExtraCall, UIActivityLimiteSpecial, UIRechargeTitle` | 4 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1027 | Tích nạp | `UIActivityTitleCumRecharge` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1028 | Ký Tên Rinh Quà; Lệnh Thợ Săn; Ký Tên Năm Hổ | `UIActivityTitleSign` | 4 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1029 | Nổi Dậy Thứ Nguyên | `UIActivityWar` | 1 | Chưa làm: bảng nhiệm vụ kiểu Chiến Lệnh, trùng Chiến Lệnh |
| 1030 | Lễ Hội Ngày Hè; Thả Hoa Đăng; Tiệm Lễ Mừng | `UIActivitySupportCard` | 9 | **Đã có** — Lật Thẻ (v271, Q75) |
| 1031 | Tích nạp ngày; Nạp liên tục | `UIActivityTitleHaoCum` | 3 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1032 | Câu hỏi điều tra/Vào nhóm có quà; SVIP; Popup Thẻ Trọn Đời | `UIActivityWindows, UIFeedback, UISvip` | 5 | Chưa làm: khảo sát, vào nhóm, SVIP: không hợp với bản này |
| 1033 | Hades Chuyển Thế; Bóng Đêm; Tử Thần Ảo Hóa | `UIActivitySkin` | 15 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1034 | Lễ Hội Hoa Đào | `UIActivitySupportFloor` | 1 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1035 | Hào Hoa; Quỹ Thẻ Tarot | `UIActivityCardFund, UIWelfareOverNew` | 3 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1036 | Thần Khí Ảo Hóa-Quyền Trượng Guild; Thần Khí Ảo Hóa-Tessaiga; Thần Khí Ảo Hóa-Kiếm Đăng Long | `UIActivityArtifactActivate` | 9 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1037 | Bảo Tàng Nữ Thần-Quyền Trượng Guild; Bảo Tàng Nữ Thần-Tessaiga; Bảo Tàng Nữ Thần-Kiếm Đăng Long | `UIActivityArtifactGift` | 9 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1038 | Khám Phá Thánh Địa | `UIActivityArtifact` | 1 | Chưa làm: bàn xúc xắc 30 ô có đánh quái (đội quái ở TAB_ActivityChess), cách chơi gần giống Mê Cung Bàn Cờ đang có; APK thiếu quà và mốc |
| 1039 | Cổng Xuyên Không | `UIActivityBackOff` | 1 | **Đã có** — Xuyên Không |
| 1040 | Orochi; Ishtar; Inori Cầu Nguyện | `UIActivityWishHero` | 14 | **Đã có** — Cầu Nguyện (v271, Q75) |
| 1041 | Orochi | `UIActivityNewHero` | 1 | Chưa làm: chỉ là ảnh quảng cáo tướng mới |
| 1042 | Popup | `UIRemSkin` | 2 | Chưa làm: chỉ là ảnh bật lên |
| 1043 | Bánh Ú Đoan Ngọ; Ma Thạch Ước Nguyện; Ngàn Hạc Giấy | `UIActivityDragonBoat, UIActivityNewWish, UIActivityWish` | 3 | Gộp vào Đơn Ước Nguyện (cùng kiểu chọn quà rồi tích đủ để nhận) |
| 1044 | Quà Anh Hùng-Orochi; Quà Anh Hùng-Ishtar; Quà Anh Hùng-Inori Yuzuriha | `UIActivityWishGift` | 7 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1045 | Thu Thập Tân Anh Hùng | `UIActivityTitleRally` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1046 | Thẻ Tuần Hào Hoa | `UIActivityWeeksCard` | 1 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1047 | Sự kiện Thu Thập; Sự kiện Thu thập (Đua Top SV Mới) | `UIActivityHeroCollect` | 3 | **Đã có** — mục Hoạt Động (v273, Q76) |
| 1048 | Chiến Lệnh Leo Tháp 1; Chiến Lệnh Leo Tháp 2; Chiến Lệnh Leo Tháp 3 | `UIActivityFund` | 57 | **Đã có** — Chiến Lệnh |
| 1049 | Chiến Lệnh Bậc | `UIActivityFund` | 1 | Trùng Chiến Lệnh đang có |
| 1050 | FB; 91game.com; Chuyển qua Sing-Malay-Thái | `UIFeedback` | 6 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 1051 | Tự chọn; Quà Hạn Giờ Thí Luyện Thợ Săn; Đặc quyền quý tộc | `UIActivityTitleGrow` | 5 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1052 | Đặc Quyền | `UIActivityLifetime` | 1 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1053 | Rương Dũng Sĩ; Rương 11-11; Rương 12-12 | `UIActivityUpGift` | 28 | Chưa làm: rương nâng cấp phải nạp tiền mới mở nửa sau |
| 1054 | Tích Nạp Đặc Quyền; Tích nạp đặc quyền trao đổi; Công Ơn Nữ Thần | `UIActivityTitlePrivilege` | 3 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1055 | Quà chọn | `UIActivityTitlePrivate` | 4 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1057 | Nạp Đơn; Đua Top Máy Chủ Mới V | `UIActivityTitleOrder` | 2 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1058 | Quà mừng | `UIActivityNewTen` | 2 | **Đã có** — Quà Mừng (v273, Q76) |
| 1060 | Chiến Lệnh Quyết Đấu | `UIActivityFund` | 1 | Trùng Chiến Lệnh đang có |
| 1061 | Bức Phá Bàn Cờ | `UIActivityTitleGold` | 1 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1062 | Game Quốc Vương | `UIActivityChessKing` | 1 | **Đã có** — Quốc Vương (v273, Q76) |
| 1063 | Đổi hạn giờ; Chúc Phúc Nữ Thần | `UIActivityExchange` | 2 | **Đã có** — mục Hoạt Động (v271, Q74) |
| 1064 | Tăng sao có quà | `UIActivityHeroStar` | 1 | **Đã có** — mục Hoạt Động (v273, Q76) |
| 1065 | CODE GEASS | `UIActivityRelation` | 1 | Chưa làm: nhận trang phục CODE GEASS, APK không ghi trang phục nào |
| 1066 | Luân hồi Thứ Nguyên | `UIActivityHeroChange` | 2 | **Đã có** — Luân Hồi (v271, Q75) |
| 1067 | Xem bói vận mệnh | `UIActivityTurntable` | 1 | **Đã có** — Xem Bói (v271, Q75) |
| 1068 | Hướng dẫn vận mệnh | `UIActivityTitleHangElse` | 1 | Gộp vào Đổi Hạn Giờ |
| 1070 | (chưa dịch) | `UIActivityTitleHangElse` | 1 | Nạp tiền thật; thiếu giá và nội dung gói |
| 1071 | Triệu hồi Anh Linh | `UIActivityWishHeroSupreme` | 1 | Gộp vào Cầu Nguyện (cùng cơ chế) |
| 1072 | Xếp hạng Thí Luyện (Đua Top SV Mới) | `UIActivityPassRank` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 1073 | Xếp hạng vô tận (Đua Top SV Mới) | `UIActivityPassRank` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 1074 | Mèo Chiêu Tài | `UILuckyCat` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 1075 | Nguồn gốc anh hùng | `UILuckyCat` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 1899 | (chưa dịch) | `UIActivityService` | 1 | Không dựng được: APK không có bố cục màn hình, hoặc là liên kết ngoài |
| 6001 | Thí Luyện | `UIActivityTitleTrial` | 1 | **Đã có** — Huấn Luyện Cực Hạn (v268) |
| 6002 | Năm Sửu Vui Vẻ; Mừng Lễ Lao Động; Quốc Khánh Vui Vẻ | `UIActivityNewYear` | 28 | **Đã có** — Ước Nguyện (v273, Q76) |
| 6003 | Xem Bói; Xem Bói Năm Hổ | `UIActivityDivine` | 2 | **Đã có** — Rút Quẻ (v273, Q76) |
| 6004 | Máy Lắc Trứng; Gilgamesh Giá Đáo; Mùa Hè Mát Mẻ | `UIActivityEgg` | 18 | **Đã có** — Lật Trứng (v271, Q75) |
| 6005 | Triệu Hồi | `UIActivityCall` | 1 | Gộp vào Cầu Nguyện (cùng cơ chế) |
| 6007 | Quỹ Ưu Đãi; Hào Hoa; Quỹ Thẻ Tarot | `UIActivityCardFund, UIWelfareOver` | 3 | Nạp tiền thật; thiếu giá và nội dung gói |
| 6008 | Rút 1000 | `UIActivityThousand` | 1 | **Đã có** — Rút 1000 (v268) |
| 6009 | Quà mừng | `UIActivityNewTen` | 1 | **Đã có** — Quà Mừng (v273, Q76) |
| 7001 | Manh Vương Tấn Công; Ainz Tấn Công; Kaguya tấn công | `UIActivityChaos` | 5 | Liên server: sắp ra mắt |
| 7002 | Thí Luyện Liên SV; Đêm Phù Thủy; Thí Luyện Dị Giới | `UIActivityTitleFight` | 6 | Liên server: sắp ra mắt |
| 7003 | Đấu Trường Toàn Dân | `UIAllHeroFight` | 1 | **Đã có** — Đấu Trường Toàn Dân (v253) |

## Sửa số liệu ở đâu

- Mốc, quà, lịch của mục Hoạt Động: `static/classic/data/event-goals.json`.
- Giá, giới hạn, quà của các màn quay thưởng: `static/classic/data/event-play.json`.
- Đặc quyền và gói quà: `static/classic/data/event-store.json`.

Gói nạp tiền thật của bản gốc đã đổi thành gói bán bằng Kim Cương ở mục Đặc Quyền (Q73), không dựng riêng từng màn. Sự kiện liên server để "Sắp ra mắt".
