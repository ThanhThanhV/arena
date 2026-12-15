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

// ------------------------------------------------------------------ tên tướng gốc (TAB_Hero.s_Name qua heroes.json)
let originalNames = null;

/** Nạp tên tướng gốc (gọi một lần khi khởi động; lỗi thì giữ tên backend). */
export async function loadOriginalNames() {
    if (originalNames) return originalNames;
    try {
        const r = await fetch('/assets/hvbv-pack/classic/heroes.json');
        const j = r.ok ? await r.json() : {};
        originalNames = new Map((j.heroes || []).map(h => [h.id, h.name]));
    } catch {
        originalNames = new Map();
    }
    return originalNames;
}

/** Tên gốc của tướng được ghép cho templateCode; chưa có bảng / không có thì trả fallback. */
export function originalName(templateCode, role, fallback = '') {
    if (!originalNames || !templateCode) return fallback;
    const id = Math.floor(Number(modelFor(templateCode, role).replace('sanim_', '')) / 10);
    return originalNames.get(id) || fallback;
}

/** Đổi tên tướng trong dữ liệu /api/state sang tên gốc (tướng, đồ giám, thức tỉnh). */
export function applyOriginalNames(data) {
    if (!data || !originalNames) return data;
    const codexRole = new Map((data.codex || []).map(c => [c.templateCode, c.role]));
    (data.heroes || []).forEach(h => {
        h.name = originalName(h.templateCode, h.role, h.name);
        const aw = h.awakening;
        if (aw) {
            aw.selfName = originalName(aw.selfTemplateCode, h.role, aw.selfName);
            if (aw.partnerTemplateCode) aw.partnerName = originalName(aw.partnerTemplateCode, codexRole.get(aw.partnerTemplateCode), aw.partnerName);
        }
    });
    (data.codex || []).forEach(c => { c.name = originalName(c.templateCode, c.role, c.name); });
    return data;
}

/** Đổi tên đơn vị trong báo cáo trận sang tên gốc. */
export function applyOriginalNamesToReport(report) {
    if (!report || !originalNames) return report;
    (report.initialUnits || []).forEach(u => { u.name = originalName(u.templateCode, u.role, u.name); });
    return report;
}
