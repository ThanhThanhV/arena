// Classic — ánh xạ hiển thị tướng BE sang model nhân vật trong catalog APK Học Viện Bá Vương.
//
// QUAN TRỌNG:
// - Đây là mapping tài nguyên hình/Spine ở frontend, KHÔNG phải mapping định danh nghiệp vụ trong BE.
// - Tên/ID/chỉ số/kỹ năng chiến đấu vẫn lấy từ HeroTemplate và dữ liệu BE.
// - Các liên kết dưới đây là lựa chọn visual hiện tại; không được hiểu là cùng một nhân vật/cốt truyện.
// - Dùng modelId cụ thể từ hero-catalog.json, không suy ra bằng heroId * 10 + 1.

const BY_TEMPLATE = {
    SCI_KAEL:       { originalHeroId: 42510, modelId: '425101', sourceName: 'Chớp Sáng' },
    SCI_AEGIS:      { originalHeroId: 43517, modelId: '435171', sourceName: 'Asuka Langley' },
    SCI_NOVA:       { originalHeroId: 14511, modelId: '145111', sourceName: 'Thương Ngự Đỏ' },
    MAG_LYRA:       { originalHeroId: 22515, modelId: '225151', sourceName: 'Hiệp Nữ Lạc Anh' },
    MAG_ORION:      { originalHeroId: 42509, modelId: '425091', sourceName: 'Ma Nữ Song Thương' },
    MAG_SYLVIE:     { originalHeroId: 44506, modelId: '445061', sourceName: 'Nữ Thần Vĩnh Viễn' },
    CMB_RENGO:      { originalHeroId: 31511, modelId: '315111', sourceName: 'Đấu Sĩ La Mã' },
    CMB_BRAM:       { originalHeroId: 13303, modelId: '133031', sourceName: 'Người Gấu Kiên Cố' },
    CMB_KIRA:       { originalHeroId: 31517, modelId: '315171', sourceName: 'Kirito' },
    DEM_VEX:        { originalHeroId: 51512, modelId: '515121', sourceName: 'Cuồng Nhân Bóng Đêm' },
    DEM_MORVUS:     { originalHeroId: 52511, modelId: '525111', sourceName: 'Pháp Vương Cô Lâu' },
    DEM_NYX:        { originalHeroId: 31510, modelId: '315101', sourceName: 'Kiếm Tập Kích Đêm' },
    DIV_SERAPHINA:  { originalHeroId: 44507, modelId: '445071', sourceName: 'Chiến Thần Trí Tuệ' },
    DIV_SOLARION:   { originalHeroId: 43501, modelId: '435011', sourceName: 'Chiến Sĩ Linh Kiếm' },
    DIV_AURORA:     { originalHeroId: 12516, modelId: '125161', sourceName: 'Nữ Thần Sáu Cánh' },
    DIV_TOHKA:      { originalHeroId: 41514, modelId: '415141', sourceName: 'Yatogami Tohka' },
    DIV_GILGAMESH:  { originalHeroId: 42502, modelId: '425021', sourceName: 'Giáp Sĩ Hoàng Kim' },
    DIV_THOR:       { originalHeroId: 43513, modelId: '435131', sourceName: 'Thần Sấm Thor' },
    CHA_KAOS:       { originalHeroId: 61503, modelId: '615031', sourceName: 'Yhwach' },
};

const BY_ROLE = { TANK: '131011', DPS: '112021', CONTROL: '221011', SUPPORT: '144041' };

/** Trả về metadata mapping hiển thị; null nếu template chưa có mapping riêng. */
export function visualHeroMapping(templateCode) {
    return BY_TEMPLATE[templateCode] || null;
}

/**
 * Tên hiển thị tương thích cho các popup legacy còn nhận templateCode.
 * Ưu tiên tên visual đã khai báo; nếu template chưa có mapping thì dùng tên BE.
 * Không dùng hàm này làm định danh hay tên chính thức của roster 97 tướng gốc.
 */
export function originalName(templateCode, _role, fallbackName) {
    const mapping = visualHeroMapping(templateCode);
    return mapping?.sourceName || fallbackName || templateCode || 'Unknown Hero';
}

/** Mã Spine (không đuôi .json) dùng để render một template BE. */
export function modelFor(templateCode, role) {
    const mapping = visualHeroMapping(templateCode);
    return `sanim_${mapping?.modelId || BY_ROLE[role] || BY_ROLE.DPS}`;
}
