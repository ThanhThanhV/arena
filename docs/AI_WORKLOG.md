// Classic — ánh xạ tướng của backend → mẫu Spine tướng gốc (res/sanim/sanim_<heroId*10+1>).
// TẠM THỜI cho giai đoạn tái hiện: khi thay toàn bộ tướng, chỉ cần sửa bảng này (hoặc trỏ tới Spine riêng).

const BY_TEMPLATE = {
    SCI_KAEL: 42510,       // Mikoto — pháo điện từ
    SCI_AEGIS: 43517,      // Asuka Langley — tank khiên (Iron Tager gốc quá to so với ô đứng)
    SCI_NOVA: 14511,       // Ayanami Rei — hỗ trợ
    MAG_LYRA: 22515,       // Shana — pháp sư lửa
    MAG_ORION: 42509,      // Kurumi — thao túng thời gian
    MAG_SYLVIE: 44506,     // Belldandy — hồi máu
    CMB_RENGO: 31511,      // Kenshiro — quyền
    CMB_BRAM: 13303,       // Kuma — tank
    CMB_KIRA: 31517,       // Kirito — kiếm sĩ
    DEM_VEX: 51512,        // Diablo — huyết kiếm ma
    DEM_MORVUS: 52511,     // Ainz — hắc ám
    DEM_NYX: 31510,        // Akame — sát thủ
    DIV_SERAPHINA: 44507,  // Athena — thánh nữ hồi máu
    DIV_SOLARION: 43501,   // Valkyrie — tank thánh
    DIV_AURORA: 12516,     // Angewomon — thiên sứ
    DIV_TOHKA: 41514,      // Yatogami Tohka
    DIV_GILGAMESH: 42502,  // Gilgamesh
    DIV_THOR: 43513,       // Thần Sấm Thor
    CHA_KAOS: 61503,       // Yhwach
};

const BY_ROLE = { TANK: 13101, DPS: 11202, CONTROL: 22101, SUPPORT: 14404 };

/** Mã mẫu Spine (không đuôi .json) cho một tướng của backend. */
export function modelFor(templateCode, role) {
    const id = BY_TEMPLATE[templateCode] || BY_ROLE[role] || 11202;
    return `sanim_${id * 10 + 1}`;
}


// Chỉ ánh xạ tài nguyên hiển thị. Tên, ID, chỉ số và kỹ năng luôn lấy từ backend template.

## 2026-12-16 — GPT — chuẩn hóa mapping hiển thị BE ↔ model APK
- Đối chiếu `GameCatalog` và `hero-catalog.json` trên `v2-classic`: hiện có 19 template BE và cả 19 đều có mapping tài nguyên ở `hero-map.js`.
- Xác nhận đây chỉ là mapping hình/Spine phía frontend. `HeroTemplate` chưa có `originalHeroId` / `originalModelId`; BE không có mapping định danh nghiệp vụ sang 97 nhân vật APK.
- Chuẩn hóa mapping theo model ID chính xác lấy từ catalog APK, lưu kèm original hero ID và tên nguồn; sửa các chú thích cũ sai tên. Không thay đổi code nghiệp vụ, ID, chỉ số hoặc kỹ năng chiến đấu BE.
- Các cặp BE ↔ nhân vật APK hiện vẫn là liên kết hiển thị tạm thời, không khẳng định hai nhân vật cùng danh tính. Không dùng bảng này để biến 19 template BE thành roster Học Viện; roster Học Viện tiếp tục lấy đủ 97 nhân vật từ APK.
- Chưa browser-test do thiếu APK assets/runtime local trong phiên này.
