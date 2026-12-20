// Classic — G11: Duyên Phận / Hảo Cảm Anh Hùng chuẩn APK 100% CSB:
// - UIMyHeroFavor          (danh sách tướng 4 cột + bảng Thuộc tính Mị Lực hiện tại/mốc kế + đồng hồ tim Mị Lực)
// - UIMyHeroFavorTips      (popup chi tiết điểm Mị Lực, thuộc tính hiện tại + tăng kế tiếp & các mốc thưởng thêm)
// - UIMyHeroFavorGift      (màn tặng quà full-art HeroSee + thoại Panel_main khi chạm tướng + bong bóng Image_bubble + Buff lễ vật Panel_add_att + danh sách quà Panel_gift_item)
// - UIMyHeroFavorGiftTips  (popup mốc Hảo Cảm Lv.2..11 + nhận thưởng DropID 6202..6211)
import { GameApi } from '../core/api.js';
import { openRewardModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, setOriginalStars, uiTex, wrapUi } from '../engine/csb-ui.js';
import { playHeroVoice } from '../engine/audio.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const RACE_BTN = { Button_type_1: 1, Button_type_2: 2, Button_type_3: 3, Button_type_4: 4, Button_type_5: 5, Button_type_6: 6, Button_type_7: 7 };
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

// Ánh xạ chuẩn TAB_Attribute (Percent=1 là giá trị phẳng, Percent=0 là bps / 100%)
const ATTR_META = {
    2: { name: 'HP', icon: 2, flat: true },
    3: { name: 'Công', icon: 3, flat: true },
    4: { name: 'Thủ', icon: 4, flat: true },
    5: { name: 'Tốc', icon: 5, flat: true },
    6: { name: 'HP', icon: 2, flat: true },
    7: { name: 'Công', icon: 3, flat: true },
    8: { name: 'Thủ', icon: 4, flat: true },
    9: { name: 'Tốc', icon: 5, flat: true },
    10: { name: 'HP', icon: 2, flat: false },
    11: { name: 'Công', icon: 3, flat: false },
    12: { name: 'Thủ', icon: 4, flat: false },
    102: { name: 'Bạo kích', icon: 102, flat: false },
    103: { name: 'Kháng bạo', icon: 103, flat: false },
    104: { name: 'Né tránh', icon: 104, flat: false },
    105: { name: 'Chính xác', icon: 105, flat: false },
    106: { name: 'Sát thương bạo', icon: 106, flat: false },
    108: { name: 'Kháng khống', icon: 108, flat: false },
    109: { name: 'Tăng ST', icon: 109, flat: false },
    110: { name: 'Miễn ST', icon: 110, flat: false },
    111: { name: 'Trị liệu', icon: 111, flat: false },
    112: { name: 'Được trị liệu', icon: 112, flat: false },
};

const FAVOR_RULES_96 = [
    {
        heading: 'Quy tắc Duyên Phận Anh Hùng (Luật 96)',
        lines: [
            '1. Tặng quà anh hùng có thể giúp anh hùng tăng điểm duyên phận, lúc tăng cấp điểm duyên phận có thể nhận thưởng cấp tương ứng.',
            '2. Tặng quà đồng thời có thể tăng điểm hấp dẫn, cấp điểm hấp dẫn có thể buff cho toàn thể anh hùng, điểm hấp dẫn cứ tăng 10 cấp còn nhận thêm buff cấp.',
            '3. Quà cao cấp có thể tăng thuộc tính anh hùng, nhưng số lần tặng quà cao cấp có giới hạn. Số lượng được tặng sẽ quyết định bởi cấp sao cao nhất trong lịch sử của anh hùng, tăng cấp sao anh hùng có thể mở khóa giới hạn số lượng quà cao cấp tặng hoặc được tặng.',
            '4. Lúc tặng quà anh hùng có xác suất nhất định kích hoạt quà tặng, chất lượng quà tặng càng tốt xác suất được quà càng cao.',
        ],
    },
];

const FAVOR_CSS = `
.hvu-overlay[data-screen="UIMyHeroFavor"] .hvu,
.hvu-overlay[data-screen="UIMyHeroFavorGift"] .hvu,
.hvu-overlay[data-screen="UIMyHeroFavorTips"] .hvu,
.hvu-overlay[data-screen="UIMyHeroFavorGiftTips"] .hvu { pointer-events: none; }
.hvu-overlay[data-screen="UIMyHeroFavor"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHeroFavor"] .hvu-list,
.hvu-overlay[data-screen="UIMyHeroFavor"] .hv-click,
.hvu-overlay[data-screen="UIMyHeroFavorGift"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHeroFavorGift"] .hvu-list,
.hvu-overlay[data-screen="UIMyHeroFavorGift"] .hv-click,
.hvu-overlay[data-screen="UIMyHeroFavorTips"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHeroFavorTips"] .hvu-list,
.hvu-overlay[data-screen="UIMyHeroFavorTips"] .hv-click,
.hvu-overlay[data-screen="UIMyHeroFavorGiftTips"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHeroFavorGiftTips"] .hvu-list,
.hvu-overlay[data-screen="UIMyHeroFavorGiftTips"] .hv-click { pointer-events: auto !important; }
`;

function ensureFavorCss() {
    if (document.getElementById('hv-favor-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-favor-css';
    st.textContent = FAVOR_CSS;
    document.head.appendChild(st);
}

let favorCatalogPromise = null;
function loadFavorCatalog() {
    if (!favorCatalogPromise) {
        favorCatalogPromise = fetch('/classic/data/original-favor.json')
            .then(r => (r.ok ? r.json() : null))
            .catch(() => null);
    }
    return favorCatalogPromise;
}

function fmtAttrVal(attrId, val) {
    const meta = ATTR_META[attrId] || { name: `TT #${attrId}`, icon: 2, flat: true };
    const n = Number(val || 0);
    if (meta.flat) return `+${fmt(n)}`;
    const pct = n / 100;
    return `+${Number.isInteger(pct) ? pct : pct.toFixed(1)}%`;
}

function sumPlayerCharmAttrs(playerLevels, level) {
    const map = new Map();
    for (const lvDef of (playerLevels || [])) {
        if (Number(lvDef.level) > level) continue;
        for (const pair of [...(lvDef.attributes || []), ...(lvDef.extraAttributes || [])]) {
            if (!Array.isArray(pair) || pair.length < 2) continue;
            const id = Number(pair[0]);
            const v = Number(pair[1] || 0);
            if (id > 0 && v !== 0) map.set(id, (map.get(id) || 0) + v);
        }
    }
    return [...map.entries()].sort((a, b) => a[0] - b[0]).map(([attType, value]) => ({ attType, value }));
}

function computeCharmProgress(playerLevels, curLv, totalCharm) {
    const list = playerLevels || [];
    if (!list.length) return { prevNeed: 0, nextNeed: 100, pct: 0 };
    let cumPrev = 0;
    for (const lvDef of list) {
        const need = Number(lvDef.needCharm || 0);
        if (Number(lvDef.level) <= curLv) {
            cumPrev += need;
        } else {
            const into = Math.max(0, Number(totalCharm || 0) - cumPrev);
            const pct = need > 0 ? Math.min(100, Math.round((into * 100) / need)) : 100;
            return { prevNeed: cumPrev, nextNeed: cumPrev + need, stepHave: into, stepNeed: need, pct };
        }
    }
    return { prevNeed: cumPrev, nextNeed: cumPrev, stepHave: Number(totalCharm || 0), stepNeed: Math.max(1, cumPrev), pct: 100 };
}

function findNextExtraLevel(playerLevels, curLv) {
    for (const lvDef of (playerLevels || [])) {
        if (Number(lvDef.level) > curLv && Array.isArray(lvDef.extraAttributes) && lvDef.extraAttributes.length > 0) {
            return lvDef;
        }
    }
    return null;
}

function renderAttrRow(tplEl, attType, value, numColor = '#00d300', nextDeltaText = '') {
    const row = tplEl.cloneNode(true);
    row.classList.remove('hvu-hide');
    row.style.position = 'relative';
    row.style.left = '0px';
    row.style.bottom = '0px';
    row.style.flex = '0 0 auto';
    const w = wrapUi(row);
    const meta = ATTR_META[attType] || { name: `TT #${attType}`, icon: 2, flat: true };
    const ic = w.el('Image_att');
    if (ic) {
        ic.style.backgroundImage = `url('${ICON}UIAttribute/attribute_${meta.icon}.png')`;
        ic.style.backgroundSize = 'contain';
        ic.style.backgroundPosition = 'center';
    }
    const nm = w.el('Text_att');
    if (nm) {
        nm.textContent = meta.name;
        nm.style.whiteSpace = 'nowrap';
        nm.style.fontSize = '17px';
    }
    const val = w.el('Text_att_num');
    if (val) {
        val.textContent = fmtAttrVal(attType, value);
        val.style.color = numColor;
        val.style.whiteSpace = 'nowrap';
        val.style.fontSize = '17px';
    }
    const nextEl = w.el('Text_next_num');
    if (nextEl) {
        nextEl.textContent = nextDeltaText;
        nextEl.style.color = '#16a34a';
        nextEl.style.whiteSpace = 'nowrap';
        nextEl.style.fontSize = '15px';
    }
    return row;
}

// ============================================================================
// 1. Màn Hảo Cảm Chính (UIMyHeroFavor.csb — chuẩn UIMyHeroFavor.lua)
// ============================================================================
export async function openHeroFavor(onChanged = null) {
    ensureFavorCss();
    const [ui, data0, catalog] = await Promise.all([
        openHvbvScreen('UIMyHeroFavor', { touchClose: false }),
        GameApi.getOriginalFavor(),
        loadFavorCatalog(),
    ]);
    let data = data0;
    let filterRace = 6; // 6 = Tất cả

    const heroTpl = ui.el('Panel_hero');
    if (heroTpl) heroTpl.classList.add('hvu-hide');
    const attTpl = ui.el('Panel_att');
    if (attTpl) {
        attTpl.classList.add('hvu-hide');
        attTpl.querySelectorAll('.hvu-text').forEach(e => { e.textContent = ''; });
    }

    // Khởi tạo tiêu đề tĩnh chuẩn UIMyHeroFavor.csb
    const titleEl = ui.el('Text_title');
    if (titleEl) {
        titleEl.textContent = 'Thuộc tính Mị Lực';
        titleEl.style.left = '20px';
        titleEl.style.width = '240px';
        titleEl.style.justifyContent = 'center';
        titleEl.style.fontSize = '21px';
    }
    const baseLbl = ui.el('Text_base');
    if (baseLbl) {
        baseLbl.textContent = 'Thuộc tính hiện tại';
        baseLbl.style.width = '340px';
        baseLbl.style.fontSize = '18px';
        baseLbl.style.color = '#ffe873';
    }
    const upBtnTxt = ui.el('Text_up');
    if (upBtnTxt) {
        upBtnTxt.textContent = 'Chi tiết';
        upBtnTxt.style.left = '0px';
        upBtnTxt.style.width = '106px';
        upBtnTxt.style.justifyContent = 'center';
        upBtnTxt.style.fontSize = '19px';
    }

    const openCharmDetail = () => openHeroFavorTips(data, catalog);

    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Quy tắc Duyên Phận Anh Hùng', sections: FAVOR_RULES_96 }));
    ui.click('Button_up', openCharmDetail);
    const gauge = ui.el('Image_favor_bg') || ui.el('LoadingBar_favor');
    if (gauge) {
        gauge.classList.add('hv-click');
        gauge.style.cursor = 'pointer';
        gauge.title = 'Chạm xem chi tiết Mị Lực & mốc thuộc tính';
        gauge.onclick = (ev) => { ev.stopPropagation(); openCharmDetail(); };
    }

    Object.entries(RACE_BTN).forEach(([btnName, raceVal]) => {
        ui.click(btnName, () => {
            if (filterRace === raceVal) return;
            filterRace = raceVal;
            redraw();
        });
    });

    const redraw = () => {
        const curLv = Number(data.playerFavorLevel || 0);
        const totalCharm = Number(data.totalCharm || 0);
        const pLevels = catalog?.playerLevels || [];
        const prog = computeCharmProgress(pLevels, curLv, totalCharm);

        ui.text('Text_favor_num', String(curLv));
        ui.bar('LoadingBar_favor', prog.pct);

        // Bảng 1: ListView_base — thuộc tính Mị Lực hiện tại (2 cột clone Panel_att)
        const baseList = ui.el('ListView_base');
        if (baseList && attTpl) {
            baseList.innerHTML = '';
            baseList.style.display = 'grid';
            baseList.style.gridTemplateColumns = 'repeat(2, 182px)';
            baseList.style.alignContent = 'start';
            baseList.style.gap = '2px 4px';
            let curAttrs = sumPlayerCharmAttrs(pLevels, curLv);
            if (!curAttrs.length) {
                curAttrs = [
                    { attType: 6, value: Number(data.teamHpBonus || 0) },
                    { attType: 7, value: Number(data.teamAtkBonus || 0) },
                ];
            }
            curAttrs.forEach(a => baseList.appendChild(renderAttrRow(attTpl, a.attType, a.value, '#00d300')));
        }

        // Bảng 2: Text_up_active + ListView_up — mốc thuộc tính thêm kế tiếp (màu xám chuẩn Lua:322)
        const nextExtra = findNextExtraLevel(pLevels, curLv);
        const upActiveEl = ui.el('Text_up_active');
        if (upActiveEl) {
            upActiveEl.textContent = nextExtra
                ? `Mị Lực Lv.${nextExtra.level} kích hoạt thêm:`
                : (curLv >= (data.maxPlayerFavorLevel || 100) ? 'Đã mở khóa toàn bộ mốc Mị Lực' : `Mị Lực Lv.${curLv + 1} mở thêm thưởng`);
            upActiveEl.style.width = '360px';
            upActiveEl.style.fontSize = '17px';
            upActiveEl.style.color = '#ffd89b';
        }
        const upList = ui.el('ListView_up');
        if (upList && attTpl) {
            upList.innerHTML = '';
            upList.style.display = 'grid';
            upList.style.gridTemplateColumns = 'repeat(2, 182px)';
            upList.style.alignContent = 'start';
            upList.style.gap = '2px 4px';
            const extras = nextExtra?.extraAttributes || [];
            if (extras.length) {
                extras.forEach(pair => {
                    if (Array.isArray(pair) && pair.length >= 2) {
                        upList.appendChild(renderAttrRow(attTpl, Number(pair[0]), Number(pair[1]), '#b8b2c4'));
                    }
                });
            } else {
                const nextLvDef = pLevels.find(x => Number(x.level) === curLv + 1);
                (nextLvDef?.attributes || []).forEach(pair => {
                    if (Array.isArray(pair) && pair.length >= 2) {
                        upList.appendChild(renderAttrRow(attTpl, Number(pair[0]), Number(pair[1]), '#b8b2c4'));
                    }
                });
            }
        }

        // Bộ lọc 7 hệ dùng đúng Image_select (common_50.png) chuẩn UIMyHeroFavor.lua:46-52
        Object.entries(RACE_BTN).forEach(([btnName, raceVal]) => {
            const b = ui.el(btnName);
            if (!b) return;
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', filterRace !== raceVal);
        });

        // Danh sách 4 cột anh hùng clone từ Panel_hero chuẩn UIMyHeroFavor.lua:221-277
        const list = ui.el('ListView_hero');
        if (list && heroTpl) {
            list.innerHTML = '';
            list.style.display = 'grid';
            list.style.gridTemplateColumns = 'repeat(4, 156px)';
            list.style.justifyContent = 'center';
            list.style.alignContent = 'start';
            list.style.gap = '8px 6px';
            list.style.padding = '6px 0 18px';
            list.style.overflowY = 'auto';
            list.style.overflowX = 'hidden';

            const heroes = (data.heroes || []).filter(h => filterRace === 6 || Number(h.race) === filterRace);
            if (!heroes.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu hvu-text';
                empty.style.cssText = 'position:relative;grid-column:1 / -1;width:100%;height:140px;justify-content:center;font-size:21px;color:#e5ddf0';
                empty.textContent = 'Chưa có anh hùng thuộc hệ này';
                list.appendChild(empty);
                return;
            }
            heroes.forEach(h => {
                const card = heroTpl.cloneNode(true);
                card.classList.remove('hvu-hide');
                card.classList.add('hv-click');
                card.style.position = 'relative';
                card.style.left = '0px';
                card.style.bottom = '0px';
                card.style.width = '156px';
                card.style.height = '236px';
                card.style.cursor = 'pointer';
                const row = wrapUi(card);

                // Chuẩn UIMyHeroFavor.lua:260: ảnh HeroRewardHead/herorewardhead_<modelId>.png (vừa khít khung dọc)
                const img = row.el('Image_hero');
                if (img) {
                    img.style.backgroundImage = `url('${ICON}HeroRewardHead/herorewardhead_${h.modelId}.png'), url('${ICON}HeroHead/herohead_${h.modelId}.png')`;
                    img.style.backgroundSize = 'cover';
                    img.style.backgroundPosition = 'center top';
                }
                const raceImg = row.el('Image_type');
                if (raceImg && RACE_ICONS[h.race]) setBg(raceImg, uiTex(RACE_ICONS[h.race]));

                // Hiển thị đúng số sao gốc của Anh Hùng (Panel_star / Panel_star_high)
                setOriginalStars(row.el('Panel_star'), row.el('Panel_star_high'), Number(h.stars || 5));

                const nm = row.el('Text_hero_name');
                if (nm) {
                    nm.textContent = h.heroName;
                    nm.style.left = '10px';
                    nm.style.width = '102px';
                    nm.style.fontSize = '15.5px';
                    nm.style.justifyContent = 'flex-start';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.whiteSpace = 'nowrap';
                }
                // Khung ui_myherofavor_8.png đã có sẵn biểu tượng trái tim ở góc phải dưới → chỉ ghi số cấp
                const lv = row.el('Text_hero_num');
                if (lv) {
                    lv.textContent = String(h.favorLevel || 1);
                    lv.style.justifyContent = 'center';
                    lv.style.fontSize = '18px';
                    lv.style.color = '#ffffff';
                }
                if (h.hasClaimableMilestone) {
                    const dot = document.createElement('div');
                    dot.style.cssText = 'position:absolute;right:6px;top:6px;width:16px;height:16px;border-radius:50%;background:#ff2b2b;border:2px solid #fff;box-shadow:0 0 8px #ff2b2b;z-index:12;pointer-events:none';
                    card.appendChild(dot);
                }
                card.onclick = (ev) => {
                    ev.stopPropagation();
                    openHeroFavorGift(h.originalHeroId, data, async (nextData) => {
                        data = nextData || await GameApi.getOriginalFavor();
                        redraw();
                        await refreshState();
                        if (onChanged) await onChanged();
                    });
                };
                list.appendChild(card);
            });
        }
    };

    redraw();
    return ui;
}

// ============================================================================
// 2. Popup Chi Tiết Mị Lực (UIMyHeroFavorTips.csb — chuẩn UIMyHeroFavorTips.lua)
// ============================================================================
async function openHeroFavorTips(data, catalog) {
    ensureFavorCss();
    const ui = await openHvbvScreen('UIMyHeroFavorTips', { touchClose: true });
    ui.overlay.style.zIndex = '1460';
    ui.click('Panel_touch', () => ui.close());

    const attTpl = ui.el('Panel_att');
    const lvTpl = ui.el('Panel_level');
    if (attTpl) { attTpl.classList.add('hvu-hide'); attTpl.querySelectorAll('.hvu-text').forEach(e => { e.textContent = ''; }); }
    if (lvTpl) { lvTpl.classList.add('hvu-hide'); lvTpl.querySelectorAll('.hvu-text').forEach(e => { e.textContent = ''; }); }

    const curLv = Number(data?.playerFavorLevel || 0);
    const totalCharm = Number(data?.totalCharm || 0);
    const pLevels = catalog?.playerLevels || [];
    const prog = computeCharmProgress(pLevels, curLv, totalCharm);

    ui.text('Text_favor_num', String(curLv));
    ui.bar('LoadingBar_favor', prog.pct);
    const ownEl = ui.el('Text_own_favor');
    if (ownEl) {
        ownEl.textContent = `Điểm Mị Lực: ${fmt(totalCharm)}/${fmt(prog.nextNeed)}`;
        ownEl.style.left = '120px';
        ownEl.style.width = '480px';
        ownEl.style.justifyContent = 'center';
        ownEl.style.fontSize = '19px';
        ownEl.style.color = '#5b2c06';
        ownEl.style.textShadow = 'none';
    }
    const baseTitle = ui.el('Text_base');
    if (baseTitle) { baseTitle.textContent = 'Thuộc tính hiện tại'; baseTitle.style.width = '240px'; baseTitle.style.left = '0px'; baseTitle.style.justifyContent = 'center'; }
    const upTitle = ui.el('Text_up');
    if (upTitle) { upTitle.textContent = 'Thưởng mốc Mị Lực'; upTitle.style.width = '240px'; upTitle.style.left = '0px'; upTitle.style.justifyContent = 'center'; }
    const tipsFoot = ui.el('Text_tips');
    if (tipsFoot) {
        tipsFoot.textContent = 'Tặng quà cho Anh Hùng để tăng Mị Lực toàn đội';
        tipsFoot.style.left = '120px';
        tipsFoot.style.width = '480px';
        tipsFoot.style.justifyContent = 'center';
        tipsFoot.style.fontSize = '16px';
        tipsFoot.style.color = '#6e4520';
        tipsFoot.style.textShadow = 'none';
    }

    const curAttrs = sumPlayerCharmAttrs(pLevels, curLv);
    const nextAttrs = sumPlayerCharmAttrs(pLevels, curLv + 1);
    const nextMap = new Map(nextAttrs.map(a => [a.attType, a.value]));

    const baseList = ui.el('ListView_base');
    if (baseList && attTpl) {
        baseList.innerHTML = '';
        baseList.style.display = 'flex';
        baseList.style.flexDirection = 'column';
        baseList.style.gap = '4px';
        baseList.style.overflowY = 'auto';
        const showAttrs = curAttrs.length
            ? curAttrs
            : [{ attType: 6, value: Number(data?.teamHpBonus || 0) }, { attType: 7, value: Number(data?.teamAtkBonus || 0) }];
        showAttrs.forEach(a => {
            const diff = (nextMap.get(a.attType) || a.value) - a.value;
            const deltaText = diff > 0 ? `(Cấp sau ${fmtAttrVal(a.attType, diff)})` : '';
            const row = renderAttrRow(attTpl, a.attType, a.value, '#15803d', deltaText);
            row.style.width = '408px';
            row.style.height = '28px';
            const nm = row.querySelector('[data-n="Text_att"]');
            if (nm) { nm.style.color = '#4a2204'; nm.style.textShadow = 'none'; }
            const vl = row.querySelector('[data-n="Text_att_num"]');
            if (vl) vl.style.textShadow = 'none';
            const nx = row.querySelector('[data-n="Text_next_num"]');
            if (nx) nx.style.textShadow = 'none';
            baseList.appendChild(row);
        });
    }

    const upList = ui.el('ListView_up');
    if (upList && lvTpl) {
        upList.innerHTML = '';
        upList.style.display = 'flex';
        upList.style.flexDirection = 'column';
        upList.style.gap = '4px';
        upList.style.overflowY = 'auto';
        const milestones = pLevels.filter(x => Array.isArray(x.extraAttributes) && x.extraAttributes.length > 0);
        const rowsData = milestones.length ? milestones : pLevels.filter(x => Number(x.level) % 5 === 0 || Number(x.level) === 1);
        rowsData.forEach(lvDef => {
            const row = lvTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '0px';
            row.style.bottom = '0px';
            row.style.width = '408px';
            row.style.height = '28px';
            row.style.flex = '0 0 28px';
            const w = wrapUi(row);
            const reached = Number(lvDef.level) <= curLv;
            const col = reached ? '#15803d' : '#78716c';
            const tLv = w.el('Text_level');
            if (tLv) { tLv.textContent = `Lv.${lvDef.level}`; tLv.style.color = col; tLv.style.textShadow = 'none'; tLv.style.fontSize = '16px'; }
            const pairs = (lvDef.extraAttributes && lvDef.extraAttributes.length) ? lvDef.extraAttributes : (lvDef.attributes || []);
            const targets = [w.el('Text_att_num'), w.el('Text_next_num')];
            targets.forEach((el, idx) => {
                if (!el) return;
                const p = pairs[idx];
                if (p && p.length >= 2) {
                    const meta = ATTR_META[p[0]] || { name: `TT #${p[0]}` };
                    el.textContent = `${meta.name} ${fmtAttrVal(p[0], p[1])}`;
                } else {
                    el.textContent = '';
                }
                el.style.color = col;
                el.style.textShadow = 'none';
                el.style.fontSize = '15.5px';
            });
            upList.appendChild(row);
        });
    }
    return ui;
}

// ============================================================================
// 3. Màn Tặng Quà Anh Hùng (UIMyHeroFavorGift.csb — chuẩn UIMyHeroFavorGift.lua)
// ============================================================================
export async function openHeroFavorGift(originalHeroId, initialData, onUpdated = null) {
    ensureFavorCss();
    const ui = await openHvbvScreen('UIMyHeroFavorGift', { touchClose: false });
    let data = initialData || await GameApi.getOriginalFavor();
    let tierFilter = 0; // 0=Toàn bộ, 1..4 theo TAB_HeroFavorItem.ShowType
    let selectedGiftId = (data.gifts || []).find(g => g.owned > 0)?.itemId || (data.gifts || [])[0]?.itemId || 1201;
    let autoBuy = true;
    let talkingMode = false;
    let bubbleTimer = null;

    // Ẩn các node mẫu & overlay động ban đầu chuẩn UIMyHeroFavorGift.lua:46,55 + dọn chuỗi mẫu tiếng Trung
    ['Panel_main', 'Panel_send_up', 'Panel_att', 'Panel_gift_item'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ['Text_guide_name', 'Text_guide_des', 'Text_chat'].forEach(n => ui.all(n).forEach(e => { e.textContent = ''; }));
    const attTpl = ui.el('Panel_att');
    const giftTpl = ui.el('Panel_gift_item');

    playHeroVoice(originalHeroId);

    const getHero = () => (data.heroes || []).find(h => Number(h.originalHeroId) === Number(originalHeroId)) || (data.heroes || [])[0];

    // Nhãn 5 tab gốc chuẩn UIMyHeroFavorGift.csb (Toàn bộ / Cơ bản / Trung cấp / Cao cấp / Quý)
    const filterBtns = [
        { name: 'Button_all', val: 0, label: 'Toàn bộ' },
        { name: 'Button_1', val: 1, label: 'Cơ bản' },
        { name: 'Button_2', val: 2, label: 'Trung cấp' },
        { name: 'Button_3', val: 3, label: 'Cao cấp' },
        { name: 'Button_4', val: 4, label: 'Quý' },
    ];
    filterBtns.forEach(fb => {
        const b = ui.el(fb.name);
        if (!b) return;
        const tx = b.querySelector('.hvu-text');
        if (tx) {
            tx.textContent = fb.label;
            tx.style.left = '0px';
            tx.style.width = '103px';
            tx.style.justifyContent = 'center';
            tx.style.fontSize = '18px';
        }
        ui.click(fb.name, () => { tierFilter = fb.val; redraw(); });
    });

    ui.click('Button_back', () => {
        if (bubbleTimer) clearTimeout(bubbleTimer);
        ui.close();
    });
    ui.click('Button_ques', () => openRuleModal({ title: 'Quy tắc Duyên Phận Anh Hùng', sections: FAVOR_RULES_96 }));

    // Chuẩn UIMyHeroFavorGift.lua:52-53,95-100: chạm Button_look hoặc Image_name_bg mở UIMyHeroFavorGiftTips (mốc thưởng Lv.2..11)
    const openGiftMilestones = () => {
        const h = getHero();
        if (!h) return;
        openHeroFavorGiftTips(h.originalHeroId, data, async (nextData) => {
            data = nextData || await GameApi.getOriginalFavor();
            redraw();
            if (onUpdated) await onUpdated(data);
        });
    };
    ui.click('Button_look', openGiftMilestones);
    const nameBg = ui.el('Image_name_bg');
    if (nameBg) {
        nameBg.classList.add('hv-click');
        nameBg.style.cursor = 'pointer';
        nameBg.onclick = (ev) => { ev.stopPropagation(); openGiftMilestones(); };
    }

    // Chuẩn UIMyHeroFavorGift.lua:56,82-93: chạm hình Anh Hùng bật/tắt Panel_main (hộp thoại visual novel gốc)
    const toggleHeroTalk = () => {
        const h = getHero();
        if (!h) return;
        talkingMode = !talkingMode;
        if (talkingMode) {
            playHeroVoice(h.originalHeroId);
            const lines = (h.dialogues && h.dialogues.length) ? h.dialogues : [`“Cùng đồng hành với mình nhé! (${h.favorTitle})”`];
            const pickedLine = lines[Math.floor(Math.random() * lines.length)];
            ui.show('Panel_main', true);
            ui.show('Panel_gift', false);
            const gn = ui.el('Text_guide_name');
            if (gn) { gn.textContent = h.heroName; gn.style.width = '320px'; gn.style.fontSize = '22px'; }
            const gd = ui.el('Text_guide_des');
            if (gd) {
                gd.textContent = pickedLine;
                gd.classList.add('hvu-wrap');
                gd.style.fontSize = '19px';
                gd.style.lineHeight = '1.35';
            }
        } else {
            ui.show('Panel_main', false);
            ui.show('Panel_gift', true);
        }
    };

    const heroArt = ui.el('Image_hero');
    if (heroArt) {
        heroArt.classList.add('hv-click');
        heroArt.style.cursor = 'pointer';
        heroArt.onclick = (ev) => { ev.stopPropagation(); toggleHeroTalk(); };
    }
    const panelMain = ui.el('Panel_main');
    if (panelMain) {
        panelMain.classList.add('hv-click');
        panelMain.style.cursor = 'pointer';
        panelMain.onclick = (ev) => { ev.stopPropagation(); toggleHeroTalk(); };
    }

    // CheckBox_send: Tự mua quà khi thiếu
    const chk = ui.el('CheckBox_send');
    if (chk) {
        const t5 = chk.querySelector('[data-n="Text_5"]');
        if (t5) {
            t5.textContent = 'Tự mua thiếu';
            t5.style.left = '46px';
            t5.style.width = '112px';
            t5.style.fontSize = '14px';
            t5.style.whiteSpace = 'nowrap';
            t5.style.justifyContent = 'flex-start';
        }
        chk.classList.add('hv-click');
        chk.style.cursor = 'pointer';
        const paintChk = () => {
            chk.style.filter = autoBuy ? 'brightness(1.2) drop-shadow(0 0 6px #7ef7a0)' : 'grayscale(1) brightness(.72)';
        };
        paintChk();
        chk.onclick = (ev) => {
            ev.stopPropagation();
            autoBuy = !autoBuy;
            paintChk();
            showToast(autoBuy ? 'Bật tự mua quà bằng Vàng/KC khi túi hết' : 'Chỉ dùng quà đang có trong túi');
        };
    }

    const showReactionBubble = (text) => {
        if (!text) return;
        const sendUp = ui.el('Panel_send_up');
        const chatTxt = ui.el('Text_chat');
        if (!sendUp || !chatTxt) return;
        ui.show(sendUp, true);
        ui.show('Image_bubble', true);
        chatTxt.textContent = text;
        chatTxt.classList.add('hvu-wrap');
        chatTxt.style.fontSize = '15px';
        chatTxt.style.lineHeight = '1.25';
        chatTxt.style.color = '#4a2204';
        chatTxt.style.textShadow = 'none';
        if (bubbleTimer) clearTimeout(bubbleTimer);
        bubbleTimer = setTimeout(() => { ui.show(sendUp, false); }, 2600);
    };

    const redraw = () => {
        const h = getHero();
        if (!h) return;

        // Chuẩn UIMyHeroFavorGift.lua:45: ảnh HeroSee/herosee_<modelId>.png (fallback HeroDraw → HeroHead)
        if (heroArt) {
            heroArt.style.backgroundImage = 'none';
            let pic = heroArt.querySelector('.cl-favor-art');
            if (!pic) {
                pic = document.createElement('img');
                pic.className = 'cl-favor-art';
                pic.alt = '';
                pic.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:contain;object-position:center 46%;pointer-events:none';
                heroArt.appendChild(pic);
            }
            const nextSrc = `${ICON}HeroSee/herosee_${h.modelId}.png`;
            if (pic.dataset.model !== String(h.modelId)) {
                pic.dataset.model = String(h.modelId);
                pic.onerror = () => {
                    pic.onerror = () => { pic.onerror = null; pic.src = `${ICON}HeroHead/herohead_${h.modelId}.png`; };
                    pic.src = `${ICON}HeroDraw/herodraw_${h.modelId}.png`;
                };
                pic.src = nextSrc;
            }
        }

        ui.text('Text_favor_level', String(h.favorLevel || 1));
        const hName = ui.el('Text_hero_name');
        if (hName) {
            hName.textContent = h.heroName;
            hName.style.width = '210px';
            hName.style.fontSize = '22px';
            hName.style.whiteSpace = 'nowrap';
            hName.style.overflow = 'hidden';
            hName.style.textOverflow = 'ellipsis';
        }
        const txtLook = ui.el('Text_look');
        if (txtLook) { txtLook.textContent = 'Mốc quà'; txtLook.style.fontSize = '16px'; txtLook.style.whiteSpace = 'nowrap'; }

        // Chấm đỏ trên Button_look khi có quà mốc Lv.2..11 chờ nhận (UIMyHeroFavorGift.lua:58-60)
        const btnLook = ui.el('Button_look');
        if (btnLook) {
            let dot = btnLook.querySelector('.hv-look-dot');
            if (h.hasClaimableMilestone && !dot) {
                dot = document.createElement('span');
                dot.className = 'hv-look-dot';
                dot.style.cssText = 'position:absolute;right:-2px;top:-2px;width:14px;height:14px;border-radius:50%;background:#ff2b2b;border:2px solid #fff;box-shadow:0 0 6px #ff2b2b;pointer-events:none;z-index:10';
                btnLook.appendChild(dot);
            } else if (!h.hasClaimableMilestone && dot) {
                dot.remove();
            }
        }

        const need = Number(h.nextLevelNeed || 0);
        ui.text('Text_favor_num', need > 0 ? `${h.favorExp}/${need}` : `${h.favorExp} (MAX)`);
        ui.bar('LoadingBar_favor', need > 0 ? Math.min(100, (h.favorExp / need) * 100) : 100);
        ui.text('Text_title_gift', 'Quà');
        ui.text('Text_gift_add', 'Buff lễ vật');

        // Bảng Buff lễ vật (Panel_add_att -> ListView_add_att clone Panel_att chuẩn UIMyHeroFavorGift.lua:180-224)
        const giftAttrs = [];
        if (Number(h.bonusHp || 0) > 0) giftAttrs.push({ attType: 6, value: Number(h.bonusHp) });
        if (Number(h.bonusAtk || 0) > 0) giftAttrs.push({ attType: 7, value: Number(h.bonusAtk) });
        if (Number(h.bonusHpPctBps || 0) > 0) giftAttrs.push({ attType: 10, value: Number(h.bonusHpPctBps) });
        if (Number(h.bonusAtkPctBps || 0) > 0) giftAttrs.push({ attType: 11, value: Number(h.bonusAtkPctBps) });

        const addAttPanel = ui.el('Panel_add_att');
        const addAttList = ui.el('ListView_add_att');
        if (addAttPanel && addAttList && attTpl) {
            ui.show(addAttPanel, giftAttrs.length > 0);
            addAttList.innerHTML = '';
            addAttList.style.display = 'flex';
            addAttList.style.flexDirection = 'column';
            addAttList.style.gap = '4px';
            addAttList.style.overflowY = 'auto';
            giftAttrs.forEach(a => {
                const row = attTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.width = '204px';
                row.style.height = '30px';
                row.style.flex = '0 0 30px';
                const w = wrapUi(row);
                const meta = ATTR_META[a.attType] || { name: `TT #${a.attType}` };
                const tA = w.el('Text_att');
                if (tA) { tA.textContent = meta.name; tA.style.fontSize = '16px'; tA.style.left = '10px'; tA.style.width = '84px'; }
                const tN = w.el('Text_att_num');
                if (tN) { tN.textContent = fmtAttrVal(a.attType, a.value); tN.style.fontSize = '16px'; tN.style.color = '#7ef7a0'; }
                addAttList.appendChild(row);
            });
        }

        // 5 tab phân loại quà theo đúng ShowType (1..4)
        filterBtns.forEach(fb => {
            const b = ui.el(fb.name);
            if (!b) return;
            const active = tierFilter === fb.val;
            b.style.filter = active ? 'brightness(1.18) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.78)';
            const tx = b.querySelector('.hvu-text');
            if (tx) tx.style.color = active ? '#ffe873' : '#f3e7c8';
        });

        const gifts = (data.gifts || []).filter(g => {
            if (tierFilter === 0) return true;
            const st = Number(g.showType || 0);
            if (st > 0) return st === tierFilter;
            return (tierFilter === 1 && g.favour <= 10)
                || (tierFilter === 2 && g.favour === 40)
                || (tierFilter === 3 && g.favour === 80)
                || (tierFilter === 4 && g.favour >= 100);
        });
        if (!gifts.some(g => g.itemId === selectedGiftId) && gifts.length) selectedGiftId = gifts[0].itemId;

        // Danh sách quà ngang clone Panel_gift_item (Image_select common_49.png chuẩn UIMyHeroFavorGift.lua:236-275)
        const gList = ui.el('ListView_gift');
        if (gList && giftTpl) {
            gList.innerHTML = '';
            gList.style.display = 'flex';
            gList.style.flexDirection = 'row';
            gList.style.flexWrap = 'nowrap';
            gList.style.alignItems = 'center';
            gList.style.gap = '6px';
            gList.style.overflowX = 'auto';
            gList.style.overflowY = 'hidden';

            gifts.forEach(g => {
                const row = giftTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.classList.add('hv-click');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.flex = '0 0 102px';
                row.style.width = '102px';
                row.style.height = '102px';
                row.style.cursor = 'pointer';
                const w = wrapUi(row);

                const itemHost = w.el('Panel_item');
                if (itemHost) {
                    itemHost.style.left = '0px';
                    itemHost.style.bottom = '0px';
                    itemHost.style.width = '102px';
                    itemHost.style.height = '102px';
                    const cell = itemCell({
                        icon: `${ICON}Item/item_${g.icon || g.itemId}.png`,
                        quality: Math.max(1, Math.min(6, g.quality || 2)),
                        count: g.owned > 0 ? String(g.owned) : (g.buyGemCost > 0 ? `${g.buyGemCost}💎` : fmtCompact(g.buyGoldCost)),
                        size: 102,
                    });
                    if (g.owned <= 0) cell.style.filter = 'grayscale(.55) brightness(.82)';
                    mountItem(itemHost, cell);
                }
                const sendNum = w.el('Text_sendnum');
                if (sendNum) {
                    sendNum.textContent = `+${g.favour}`;
                    sendNum.style.left = '4px';
                    sendNum.style.width = '94px';
                    sendNum.style.justifyContent = 'flex-end';
                    sendNum.style.fontSize = '14px';
                    sendNum.style.color = '#ffd6e7';
                }
                const selImg = w.el('Image_select');
                if (selImg) {
                    selImg.style.left = '0px';
                    selImg.style.bottom = '0px';
                    selImg.style.width = '102px';
                    selImg.style.height = '102px';
                    selImg.style.zIndex = '8';
                    w.show(selImg, g.itemId === selectedGiftId);
                }
                row.title = `${g.name} (+${g.favour} Hảo Cảm${g.attrSummary ? ` • ${g.attrSummary}` : ''})`;
                row.onclick = (ev) => { ev.stopPropagation(); selectedGiftId = g.itemId; redraw(); };
                gList.appendChild(row);
            });
        }

        const picked = (data.gifts || []).find(g => g.itemId === selectedGiftId);
        ui.text('Text_send', picked ? `Tặng (+${picked.favour})` : 'Tặng quà');
        ui.click('Button_send', () => withActionLock(async () => {
            if (!picked) return;
            try {
                const res = await GameApi.giveOriginalFavorGift(h.originalHeroId, picked.itemId, 1, autoBuy);
                data = res.overview || data;
                playHeroVoice(h.originalHeroId);
                showToast(res.message || `Đã tặng ${picked.name}!`);
                if (res.reactionLine) showReactionBubble(res.reactionLine);
                redraw();
                if (onUpdated) await onUpdated(data);
            } catch (err) { showToast(err.message || 'Không tặng được quà', true); }
        }));
    };

    redraw();
    return ui;
}

// ============================================================================
// 4. Popup Mốc Quà Hảo Cảm Lv.2..11 (UIMyHeroFavorGiftTips.csb — chuẩn UIMyHeroFavorGiftTips.lua)
// ============================================================================
async function openHeroFavorGiftTips(originalHeroId, initialData, onUpdated = null) {
    ensureFavorCss();
    const ui = await openHvbvScreen('UIMyHeroFavorGiftTips', { touchClose: true });
    ui.overlay.style.zIndex = '1465';
    ui.click('Panel_touch', () => ui.close());

    let data = initialData;
    const lvTpl = ui.el('Panel_level');
    if (lvTpl) {
        lvTpl.classList.add('hvu-hide');
        lvTpl.querySelectorAll('.hvu-text').forEach(e => { e.textContent = ''; });
    }

    const getHero = () => (data?.heroes || []).find(h => Number(h.originalHeroId) === Number(originalHeroId));

    const redraw = () => {
        const h = getHero();
        if (!h) return;

        const heroHost = ui.el('Panel_hero');
        if (heroHost) {
            mountItem(heroHost, itemCell({
                icon: `${ICON}HeroHead/herohead_${h.modelId}.png`,
                quality: 5,
                size: 110,
            }));
        }
        const nmEl = ui.el('Text_name');
        if (nmEl) { nmEl.textContent = h.heroName; nmEl.style.width = '300px'; nmEl.style.fontSize = '24px'; }
        const fvEl = ui.el('Text_hero_favor');
        if (fvEl) {
            fvEl.textContent = `Hảo Cảm Lv.${h.favorLevel}`;
            fvEl.style.left = '480px';
            fvEl.style.width = '180px';
            fvEl.style.justifyContent = 'flex-end';
            fvEl.style.fontSize = '20px';
        }
        const need = Number(h.nextLevelNeed || 0);
        ui.text('Text_hero_num', need > 0 ? `${h.favorExp}/${need}` : `${h.favorExp} (MAX)`);
        ui.bar('LoadingBar_hero', need > 0 ? Math.min(100, (h.favorExp / need) * 100) : 100);

        const list = ui.el('ListView_level');
        if (list && lvTpl) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '6px';
            list.style.overflowY = 'auto';
            list.style.overflowX = 'hidden';

            (h.milestones || []).forEach(m => {
                const row = lvTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.flex = '0 0 148px';
                row.style.width = '636px';
                row.style.height = '148px';
                row.style.pointerEvents = 'auto';
                const w = wrapUi(row);

                const canClaim = m.unlocked && !m.claimed;
                const lvNum = w.el('Text_level_num');
                if (lvNum) {
                    lvNum.textContent = `Hảo Cảm cấp ${m.level}`;
                    lvNum.style.left = '18px';
                    lvNum.style.width = '240px';
                    lvNum.style.fontSize = '18px';
                }
                const lvDesc = w.el('Text_level');
                if (lvDesc) {
                    lvDesc.textContent = m.title || `Mốc cấp ${m.level}`;
                    lvDesc.style.left = '28px';
                    lvDesc.style.width = '460px';
                    lvDesc.style.fontSize = '20px';
                    lvDesc.style.color = '#5b2c06';
                    lvDesc.style.textShadow = 'none';
                }
                const tips = w.el('Text_tips');
                if (tips) {
                    tips.textContent = m.claimed
                        ? 'Đã nhận phần thưởng mốc này'
                        : (canClaim ? 'Đã đạt điều kiện — chạm ô quà để nhận!' : `Cần Hảo Cảm Lv.${m.level} (Hiện tại Lv.${h.favorLevel})`);
                    tips.style.left = '28px';
                    tips.style.width = '470px';
                    tips.style.fontSize = '16px';
                    tips.style.color = m.claimed ? '#15803d' : (canClaim ? '#d97706' : '#78532a');
                    tips.style.textShadow = 'none';
                }

                const rwHost = w.el('Panel_reward');
                if (rwHost) {
                    rwHost.classList.add('hv-click');
                    rwHost.style.cursor = 'pointer';
                    const rwCell = itemCell({
                        icon: `${ICON}Item/item_${m.rewardIcon || m.rewardItemId || 8002}.png`,
                        quality: Math.max(1, Math.min(6, m.rewardQuality || 4)),
                        count: m.rewardCount > 0 ? String(m.rewardCount) : '',
                        size: 110,
                    });
                    if (canClaim) {
                        rwCell.style.boxShadow = '0 0 14px rgba(250,204,21,.95)';
                    }
                    mountItem(rwHost, rwCell);
                    if (canClaim) {
                        const dot = document.createElement('span');
                        dot.style.cssText = 'position:absolute;right:2px;top:2px;width:16px;height:16px;border-radius:50%;background:#ff2b2b;border:2px solid #fff;box-shadow:0 0 6px #ff2b2b;z-index:10;pointer-events:none';
                        rwHost.appendChild(dot);
                    }
                    rwHost.title = `${m.rewardName || 'Quà mốc'} ×${m.rewardCount || 1}`;
                    rwHost.onclick = (ev) => {
                        ev.stopPropagation();
                        if (m.claimed) {
                            showToast(`Bạn đã nhận quà Hảo Cảm Lv.${m.level} rồi.`);
                            return;
                        }
                        if (!canClaim) {
                            showToast(`Đạt Hảo Cảm Lv.${m.level} (${m.title}) để nhận ${m.rewardName || 'phần thưởng'}!`);
                            return;
                        }
                        withActionLock(async () => {
                            try {
                                const res = await GameApi.claimOriginalFavorMilestone(h.originalHeroId, m.level);
                                data = res.overview || data;
                                showToast(res.message || `Đã nhận quà Hảo Cảm Lv.${m.level}!`);
                                redraw();
                                if (onUpdated) await onUpdated(data);
                                if (Array.isArray(res.rewards) && res.rewards.length > 0) {
                                    await openRewardModal({
                                        title: 'QUÀ DUYÊN PHẬN ANH HÙNG',
                                        subtitle: `${h.heroName} · Hảo Cảm Lv.${m.level}`,
                                        items: res.rewards.map((it) => ({
                                            itemId: it.itemId,
                                            name: it.name,
                                            icon: it.icon,
                                            quality: it.quality,
                                            count: it.count,
                                        })),
                                    });
                                }
                            } catch (err) {
                                showToast(err.message || 'Không nhận được quà mốc', true);
                            }
                        });
                    };
                }
                const gotEl = w.el('Image_got');
                if (gotEl) {
                    gotEl.style.zIndex = '12';
                    w.show(gotEl, !!m.claimed);
                }
                list.appendChild(row);
            });
        }
    };

    redraw();
    return ui;
}
