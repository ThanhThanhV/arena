// Classic — Quy hoạch Sảnh Chính 5 Cổng Hub (PA1) theo đúng giao diện gốc HVBV:
// - 5 biển tên gốc (ui_city_8.png) đặt trực tiếp lên 5 công trình nổi bật trong khung nhìn Thành Chính (không cần kéo ngang).
// - Khi bấm mở cổng: dùng màn CSB gốc UIGetAway.json (khung giấy da + danh sách thẻ ui_getaway_4.png + nút common_16.png).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playButtonClick } from '../engine/audio.js';
import { showToast } from '../core/state.js';

const CUR = '/assets/hvbv-pack/';

/** 5 cổng chính phân bổ trực tiếp lên 5 công trình trên nền Thành Chính (đã ẩn Võ Đạo chưa ra mắt). */
export const CITY_HUBS = [
    {
        id: 'battle',
        btn: 'Button_hub_battle',
        title: 'Khiêu Chiến',
        sub: 'Đấu Trường · Tháp Vô Tận · Đảo Di Tích',
        desc: 'Chọn chế độ PvP, leo tháp và phó bản di tích cấp cao.',
        icon: `${CUR}cur_pvp_coin.png`,
        quality: 5,
        left: 112,
        bottom: 822,
        items: [
            { btn: 'Button_arena', ui: 'UIArena', name: 'Đấu Trường', desc: 'Giải Xếp Hạng & Giải Vô Địch mỗi ngày', icon: `${CUR}cur_pvp_coin.png`, openLv: 8, dotKey: 'arena' },
            { btn: 'Button_tower', ui: 'UITower', name: 'Tháp Vô Tận', desc: 'Leo Tháp Vô Tận, Tháp Hệ & Luyện Ngục', icon: `${CUR}cur_stones.png`, openLv: 15 },
            { btn: 'Button_vestiges', ui: 'UIIsland', name: 'Đảo Di Tích', desc: 'Ain Grande, Quyết Đấu, Edo Tensei, Suton', icon: `${CUR}cur_magic_crystal.png`, openLv: 90 },
        ],
    },
    {
        id: 'lab',
        btn: 'Button_hub_lab',
        title: 'Nghiên Cứu',
        sub: 'Thức Tỉnh · Xuyên Không · Điện Anh Linh',
        desc: 'Thức tỉnh, điều trả, giải ước và lưu trữ Anh Hùng.',
        icon: `${CUR}cur_soul.png`,
        quality: 4,
        left: 446,
        bottom: 842,
        items: [
            { btn: 'Button_research', ui: 'UIResearchChoice', name: 'Nghiên Cứu', desc: 'Thức Tỉnh 6★+ & Điều Trả lấy Xu Hồn', icon: `${CUR}cur_soul.png`, openLv: 6 },
            { btn: 'Button_back', ui: 'UIBackOff', name: 'Xuyên Không', desc: 'Giải Ước & Đổi Khế Ước hoàn trả tài nguyên', icon: `${CUR}cur_warp.png`, openLv: 40 },
            { btn: 'Button_treasure', ui: 'UIHeroUpload', name: 'Điện Anh Linh', desc: 'Lưu Anh Hùng nhận Búp Bê & Quà mỗi ngày', icon: `${CUR}cur_hero_card.png`, openLv: 110, dotKey: 'heroUpload' },
        ],
    },
    {
        id: 'summon',
        btn: 'Button_hub_summon',
        title: 'Triệu Hồi',
        sub: 'Triệu Hồi · Triệu Hồi Hệ · Tầm Bảo',
        desc: 'Chiêu mộ Anh Hùng mới và quay vòng Tầm Bảo nhận tài nguyên.',
        icon: `${CUR}cur_ticket.png`,
        quality: 6,
        left: 256,
        bottom: 700,
        items: [
            { btn: 'Button_call', ui: 'UICall', name: 'Triệu Hồi', desc: 'Triệu hồi Thường, Cao Cấp & Hữu Nghị', icon: `${CUR}cur_ticket.png`, openLv: 1 },
            { btn: 'Button_call_high', ui: 'UIHighCall', name: 'Triệu Hồi Hệ', desc: 'Chọn đúng hệ mong muốn & hoán đổi tướng', icon: `${CUR}cur_summon_point.png`, openLv: 18 },
            { btn: 'Button_lucky', ui: 'UILucky', name: 'Tầm Bảo', desc: 'Vòng quay Thường & Cao Cấp nhận tài nguyên', icon: `${CUR}cur_treasure_ticket.png`, openLv: 15 },
        ],
    },
    {
        id: 'shop',
        btn: 'Button_hub_shop',
        title: 'Cửa Hàng',
        sub: 'Tiệm Ngày · Tinh Linh · Đấu Trường · Guild',
        desc: 'Mở thẳng Trung Tâm Cửa Hàng.',
        icon: `${CUR}cur_gold.png`,
        quality: 5,
        left: 108,
        bottom: 562,
        directBtn: 'Button_mall',
        openLv: 2,
        items: [],
    },
    {
        id: 'power',
        btn: 'Button_hub_power',
        title: 'Rèn & Phụ Trợ',
        sub: 'Đúc · Tiếp Ứng · Máy Dẫn Lực · Cộng Hưởng',
        desc: 'Đúc trang bị, Ấn Ký và mở rộng sức mạnh toàn đội.',
        icon: `${CUR}cur_sigil_shard.png`,
        quality: 5,
        left: 438,
        bottom: 526,
        items: [
            { btn: 'Button_equip', ui: 'UIEquip', name: 'Đúc Trang Bị', desc: 'Ghép Trang Bị & hợp thành Ấn Ký mạnh hơn', icon: `${CUR}cur_sigil_shard.png`, openLv: 1 },
            { btn: 'Button_trial', ui: 'UISupport', name: 'Tiếp Ứng', desc: 'Linh Sủng & Chiến Xa hỗ trợ trong trận', icon: `${CUR}cur_friendship.png`, openLv: 45 },
            { btn: 'Button_force', ui: 'UIForceMain', name: 'Máy Dẫn Lực', desc: 'Khảm Bảo Thạch tăng chỉ số chuyên sâu', icon: `${CUR}cur_talent_essence.png`, openLv: 80 },
            { btn: 'Button_resonance', ui: 'UIResonance', name: 'Cộng Hưởng', desc: 'Đồng bộ cấp độ Anh Hùng theo đội chính', icon: `${CUR}cur_exp.png`, openLv: 110, dotKey: 'resonance' },
        ],
    },
];

/** Các nút công trình cũ trên UICity sẽ được ẩn để nhường chỗ cho 5 biển Hub gọn gàng. */
const LEGACY_CITY_BTNS = [
    'Button_mall', 'Button_shop', 'Button_arena', 'Button_call', 'Button_call_high',
    'Button_research', 'Button_violent', 'Button_tower', 'Button_vestiges', 'Button_equip',
    'Button_trial', 'Button_lucky', 'Button_resonance', 'Button_back', 'Button_treasure',
    'Button_force',
];

let activeHubUi = null;

export function closeCityHubModal() {
    if (activeHubUi) {
        activeHubUi.close();
        activeHubUi = null;
    }
}

export function mountCityHub(cityUi, { functions = [], playerLevel, openFeature, dotState }) {
    if (!cityUi?.root) return;

    // Ẩn 16 biển công trình cũ rải rác trên bản đồ kéo ngang
    for (const name of LEGACY_CITY_BTNS) {
        cityUi.root.querySelectorAll(`[data-n="${name}"]`).forEach(el => el.classList.add('hvu-hide'));
    }

    const lvOf = (btn, fallback) => {
        const f = functions.find(x => x.btn === btn);
        return Number(f?.openLv || fallback || 1);
    };

    const existing = cityUi.root.querySelector('#clCityHubLayer');
    if (existing) existing.remove();

    const layer = document.createElement('div');
    layer.id = 'clCityHubLayer';
    layer.className = 'hvu cl-hub-layer';

    const dotEls = new Map();

    const openHubPopup = async (hub) => {
        closeCityHubModal();
        const ui = await openHvbvScreen('UIGetAway', {
            touchClose: true,
            onClose: () => { if (activeHubUi === ui) activeHubUi = null; },
        });
        activeHubUi = ui;
        // Đánh dấu tên màn để journey.js nhận diện bước dẫn đường bên trong Hub
        ui.root.dataset.screen = 'UICityHub';

        ui.text('Text_title', hub.title);
        const nm = ui.text('Text_goods_name', hub.title);
        if (nm) Object.assign(nm.style, { width: '344px', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' });
        const have = ui.text('Text_have_num', `${hub.items.length} mục`);
        if (have) Object.assign(have.style, { left: '122px', width: '140px', justifyContent: 'center' });
        mountItem(ui.el('Panel_item'), itemCell({ icon: hub.icon, quality: hub.quality || 5 }));

        ui.hide('Text_goods_des');
        const des = document.createElement('div');
        des.className = 'hvu';
        des.style.cssText = 'position:relative;width:338px;padding:4px 2px;color:#2a406b;white-space:pre-wrap;text-shadow:none;'
            + "font:700 18px/1.35 'HVBV-UTM',system-ui,sans-serif";
        des.textContent = hub.desc;
        ui.el('ListView_des')?.replaceChildren(des);

        // Mở rộng khung UIGetAway theo đúng số mục con để hiện trọn danh sách không cần kéo
        const listBg = ui.el('Image_42');
        const frameBg = ui.el('Image_30');
        const list = ui.el('ListView_get_away');
        const touchHint = ui.el('Image_1');
        const neededH = hub.items.length * 100 + Math.max(0, hub.items.length - 1) * 6 + 14;
        const extra = Math.max(0, neededH - 232);
        if (extra > 0) {
            if (frameBg) {
                frameBg.style.height = `${400 + extra}px`;
                frameBg.style.bottom = `${447 - extra}px`;
            }
            if (listBg) {
                listBg.style.height = `${240 + extra}px`;
                listBg.style.bottom = `${456 - extra}px`;
            }
            if (list) {
                list.style.height = `${232 + extra}px`;
                list.style.bottom = `${461 - extra}px`;
            }
            if (touchHint) {
                touchHint.style.bottom = `${390 - extra}px`;
            }
        }

        ui.hide('Panel_away_item');
        if (list) {
            Object.assign(list.style, {
                flexDirection: 'column', flexWrap: 'nowrap', gap: '6px', padding: '4px 0',
                overflowY: 'hidden', overflowX: 'hidden',
            });
            const curLv = playerLevel();
            list.replaceChildren(...hub.items.map((item) => {
                const needLv = lvOf(item.btn, item.openLv);
                const locked = curLv < needLv;
                const hasDot = Boolean(!locked && item.dotKey && dotState[item.dotKey]);

                const row = ui.clone('Panel_away_item');
                Object.assign(row.root.style, { position: 'relative', left: '0px', bottom: '0px', flex: '0 0 auto' });
                const icEl = row.el('Image_func_icon');
                if (icEl) {
                    icEl.style.backgroundImage = `url('${item.icon}')`;
                    icEl.style.backgroundSize = '68% 68%';
                    icEl.style.backgroundPosition = 'center';
                    icEl.style.backgroundRepeat = 'no-repeat';
                }
                const wide = { width: '226px', textShadow: 'none', overflow: 'hidden', textOverflow: 'ellipsis' };
                const nameEl = row.text('Text_name', item.name);
                if (nameEl) Object.assign(nameEl.style, wide, { whiteSpace: 'nowrap' });
                const descEl = row.text('Text_des', item.desc);
                if (descEl) Object.assign(descEl.style, wide, { whiteSpace: 'pre-wrap', fontSize: '16px', lineHeight: '1.2' });
                row.show('Image_2', false);

                const goBtn = row.el('Button_go');
                if (goBtn) {
                    goBtn.dataset.n = item.btn;
                    if (locked) goBtn.style.filter = 'grayscale(1)';
                    if (hasDot) {
                        const dot = document.createElement('span');
                        dot.className = 'cl-hub-dot';
                        dot.style.right = '2px';
                        dot.style.top = '0px';
                        goBtn.appendChild(dot);
                    }
                }
                const goTxt = row.text('Text_go', locked ? `Lv.${needLv} mở` : 'Vào');
                if (goTxt) {
                    Object.assign(goTxt.style, {
                        left: '4px', bottom: '0px', width: '98px', height: '62px',
                        justifyContent: 'center', alignItems: 'center', whiteSpace: 'nowrap',
                        fontSize: locked ? '18px' : '22px',
                    });
                }

                const onChoose = () => {
                    if (locked) {
                        showToast(`${item.name}: mở ở cấp ${needLv}.`, true);
                        return;
                    }
                    ui.close();
                    openFeature(item.btn, item.ui);
                };
                row.click(goBtn, onChoose);
                row.root.classList.add('hvu-clickable');
                row.root.style.pointerEvents = 'auto';
                row.root.style.cursor = 'pointer';
                row.root.onclick = (e) => {
                    if (e.target.closest('button,[data-n^="Button_"]')) return;
                    e.stopPropagation();
                    playButtonClick();
                    onChoose();
                };
                return row.root;
            }));
        }
    };

    // Dựng 5 biển công trình theo đúng style gốc ui_city_8.png phân bổ trực tiếp trên bản đồ Thành Chính
    const signTex = uiTex('ui_city_8.png');
    for (const hub of CITY_HUBS) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.dataset.n = hub.btn;
        btn.className = 'hvu hvu-btn hvu-clickable cl-city-sign';
        btn.style.left = `${hub.left}px`;
        btn.style.bottom = `${hub.bottom}px`;
        btn.style.backgroundImage = `url('${signTex}')`;
        btn.title = `${hub.title} (${hub.sub})`;
        btn.setAttribute('aria-label', hub.title);
        btn.innerHTML = `
            <span class="cl-city-sign-txt">${hub.title}</span>
            <span class="cl-hub-dot" style="display:none"></span>
        `;
        const dotEl = btn.querySelector('.cl-hub-dot');
        dotEls.set(hub.id, dotEl);

        btn.onclick = (e) => {
            e.stopPropagation();
            playButtonClick();
            if (hub.directBtn) {
                const needLv = lvOf(hub.directBtn, hub.openLv);
                if (playerLevel() < needLv) {
                    showToast(`${hub.title}: mở ở cấp ${needLv}.`, true);
                    return;
                }
                openFeature(hub.directBtn, 'UIShopCentre');
                return;
            }
            void openHubPopup(hub);
        };
        layer.appendChild(btn);
    }

    cityUi.root.appendChild(layer);

    const syncDots = () => {
        const curLv = playerLevel();
        for (const hub of CITY_HUBS) {
            const dotEl = dotEls.get(hub.id);
            if (!dotEl) continue;
            const anyReady = hub.items.some(it => it.dotKey && dotState[it.dotKey] && curLv >= lvOf(it.btn, it.openLv));
            dotEl.style.display = anyReady ? 'block' : 'none';
        }
    };
    syncDots();
    window.addEventListener('hvbv:refresh-hub-dots', syncDots);
    document.addEventListener('classic:state', syncDots);
}
