// Classic — Chọn Tháp (UITowerChoice) & Cung Hades (UITowerPurgatory, UITowerPurMass, UITowerPurTarget, UITowerPurStar, UITowerPurWin)
// Theo tower_pb gốc: TAB_TowerChoice, TAB_PurgatoryTower, TAB_PurgatoryTask, TAB_PurgatoryPrice — API /api/original/purgatory/**.
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openRankDetail } from './rank.js';
import { openTower } from './tower.js';
import { openRaceTower } from './race-tower.js';
import { openVideo } from './video.js';

// Luật 54 (Cung Hades), Luật 55 (Lệnh Bài Hades) & Luật 68 (Vương Giả Vô Tận) — TAB_Rule[54, 55, 68]
const PURGATORY_RULE_54_SECTIONS = [
    {
        heading: 'Hướng dẫn lối chơi Cung Hades (Luật 54)',
        lines: [
            '1. Vượt Tháp Vô Tận Tầng 400 mở Cung Hades.',
            '2. Theo điều kiện cấp sao chỉnh đội hình khiêu chiến, có thể nhận tối đa 3 sao sau khi vượt ải.',
            '3. Sau khi vượt ải đạt 3 sao tầng cao nhất mới có thể càn quét.',
            '4. Đạt điều kiện tổng số sao có thể nhận thưởng Hành Trình và Vương Giả.',
            '5. Đạt điều kiện tổng số sao được mở khóa mua vật phẩm ưu đãi tại Cửa Hàng Cung Hades (Hạn mua ngày & Hạn mua vĩnh viễn).',
            '6. Mỗi ngày miễn phí nhận 2 lượt càn quét; khiêu chiến thất bại và khiêu chiến lần đầu thắng lợi không tốn lượt.',
            '7. Có thể dùng Kim Cương mua thêm tối đa 3 lượt càn quét mỗi ngày (làm mới lúc 00:00).',
        ],
    },
];

const PURGATORY_TARGET_RULE_SECTIONS = [
    {
        heading: 'Lệnh Bài Hades (Luật 55)',
        lines: [
            '1. Tích lũy tổng số sao vượt các tầng Cung Hades đạt mốc yêu cầu để nhận thưởng Hành Trình.',
            '2. Mỗi mốc thưởng sao có thể nhận 1 lần sau khi đủ điều kiện tổng sao.',
        ],
    },
    {
        heading: 'Vương Giả Vô Tận (Luật 68)',
        lines: [
            '1. Tổng sao Cung Hades đạt từ 375 sao mở tab Vương Giả.',
            '2. Mọi phần thưởng Vương Giả Vô Tận chỉ được nhận 1 lần và có số lượng mốc giới hạn theo bảng gốc.',
        ],
    },
];

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const TOWER_CHOICE_TEX = '/classic-game/res/icon/UITowerChoice/';
const TOWER_TEX = '/classic-game/res/icon/UITower/';
const PUR_TEX = '/classic-game/res/icon/UITowerPur/';

// Thứ tự icon hệ gốc trong UITowerPurgatory.lua (1..7)
const RACE_ICONS = [
    null,
    'common_33.png',
    'common_34.png',
    'common_35.png',
    'common_36.png',
    'common_37.png',
    'common_32.png',
    'common_382.png',
];

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ') || 'không có vật phẩm';

let choiceUi = null;
let activeUi = null;
let overview = null;
let busy = false;
let purgatoryOnClose = null;

function itemIconUrl(it) {
    const iconId = Number(it?.icon || it?.itemId || 0);
    return `${ITEM_ICON}${iconId}.png`;
}

function makeItemWrap(it, size = 90) {
    const wrap = document.createElement('div');
    wrap.style.cssText = `position:relative;width:${size}px;height:${size}px;flex:0 0 ${size}px`;
    const cell = itemCell({
        icon: itemIconUrl(it),
        quality: it.quality ?? 0,
        count: it.count != null ? fmtCompact(it.count) : '',
        size,
    });
    cell.style.left = '0px';
    cell.style.top = '0px';
    cell.title = `${it.name || `Vật phẩm #${it.itemId}`}${it.count != null ? ` ×${fmt(it.count)}` : ''}`;
    wrap.appendChild(cell);
    return wrap;
}

// ============================================================================
// 1. Màn Chọn Tháp (UITowerChoice): Tháp Vô Tận + Cung Hades
// ============================================================================
let choiceRenderSeq = 0;
async function renderTowerChoice() {
    if (!choiceUi) return;
    const seq = ++choiceRenderSeq;
    const ui = choiceUi;
    const list = ui.el('ListView_Tran');
    const tpl = ui.el('Panel_Tran');
    if (!list || !tpl) return;

    let towerData = null;
    let purData = null;
    let raceTowers = [];
    try {
        // Gọi getOriginalTower() trước để khởi tạo bản ghi OriginalPveState, tránh xung đột lạc quan HTTP 409 với getOriginalPurgatory()
        towerData = await GameApi.getOriginalTower();
        [purData, raceTowers] = await Promise.all([
            GameApi.getOriginalPurgatory().catch(() => ({ open: false, openTowerFloor: 400, layer: 0, maxLayer: 600, totalStars: 0 })),
            GameApi.getOriginalRaceTowers().catch(() => []),
        ]);
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Tháp', true);
        return;
    }
    if (seq !== choiceRenderSeq || choiceUi !== ui) return;

    const entries = [
        {
            id: 1,
            name: 'Tháp Vô Tận',
            iconShow: 1,
            unlocked: true,
            openText: '',
            progressText: `Ải ${fmt(towerData?.floor || 0)}/${fmt(towerData?.maxFloor || 1500)}`,
            previewItems: [
                { itemId: 8001, icon: 8001, name: 'Vàng', quality: 3 },
                { itemId: 1001, icon: 1001, name: 'Đá Tiến Bậc', quality: 4 },
                { itemId: 1600056, icon: 1600056, name: 'Mảnh Tướng 5★', quality: 5 },
            ],
            onClick: () => openTower({ onClose: () => renderTowerChoice() }),
        },
        {
            id: 2,
            name: 'Cung Hades',
            iconShow: 2,
            unlocked: Boolean(purData?.open),
            openText: `Tháp Vô Tận ${fmt(purData?.openTowerFloor || 400)} tầng mở`,
            progressText: `Ải ${fmt(purData?.layer || 0)}/${fmt(purData?.maxLayer || 600)} • ★ ${fmt(purData?.totalStars || 0)}`,
            previewItems: [
                { itemId: 8001, icon: 8001, name: 'Vàng', quality: 3 },
                { itemId: 1018, icon: 1018, name: 'Đá Tinh Luyện', quality: 4 },
                { itemId: 1019, icon: 1019, name: 'Bụi Sao Hades', quality: 5 },
            ],
            onClick: () => {
                if (!purData?.open) {
                    const need = purData?.openTowerFloor || 400;
                    showToast(`Cung Hades mở khi vượt ${need} tầng Tháp Vô Tận (hiện tại: tầng ${towerData?.floor || 0}).`, true);
                    return;
                }
                openPurgatory({ onClose: () => renderTowerChoice() });
            },
        },
    ];

    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '16px';
    list.style.padding = '8px 0';

    entries.forEach((entry) => {
        const card = tpl.cloneNode(true);
        card.classList.remove('hvu-hide');
        card.style.position = 'relative';
        card.style.left = '';
        card.style.bottom = '';
        card.style.flex = '0 0 230px';

        const q = (n) => card.querySelector(`[data-n="${n}"]`);
        const bg = q('Image_Tran');
        if (bg) {
            bg.style.backgroundImage = `url('${TOWER_CHOICE_TEX}ui_towerchoice_${entry.iconShow}.png')`;
            bg.classList.add('hvu-clickable');
            bg.onclick = (ev) => { ev.stopPropagation(); entry.onClick(); };
        }

        const noOpen = q('Image_noopen');
        const openLv = q('Text_openlv');
        if (noOpen) {
            noOpen.classList.toggle('hvu-hide', entry.unlocked);
            noOpen.style.pointerEvents = 'none';
        }
        if (openLv) {
            openLv.classList.toggle('hvu-hide', entry.unlocked);
            openLv.textContent = entry.openText;
            openLv.style.left = '24px';
            openLv.style.bottom = '18px';
            openLv.style.width = '628px';
            openLv.style.justifyContent = 'center';
            openLv.style.fontSize = '22px';
            openLv.style.color = '#ffe58f';
            openLv.style.textShadow = '0 2px 4px #000';
        }

        // Xóa badge cũ (nếu có) trước khi gắn nhãn tiến độ gọn góc trên phải của thẻ
        card.querySelectorAll('.cl-tc-badge').forEach((el) => el.remove());
        const badge = document.createElement('div');
        badge.className = 'hvu hvu-text cl-tc-badge';
        badge.style.cssText = 'right:26px;top:18px;padding:4px 14px;height:32px;border-radius:14px;'
            + 'background:rgba(16,12,28,.82);border:1px solid rgba(255,214,120,.65);'
            + 'font-size:18px;font-weight:700;color:#ffe9a6;text-shadow:0 1px 2px #000;z-index:4';
        badge.textContent = entry.unlocked ? entry.progressText : `${entry.name} (Chưa mở)`;
        card.appendChild(badge);

        const itemList = q('ListView_item');
        if (itemList) {
            itemList.innerHTML = '';
            itemList.style.flexDirection = 'row';
            itemList.style.flexWrap = 'nowrap';
            itemList.style.alignItems = 'center';
            itemList.style.gap = '10px';
            itemList.style.pointerEvents = 'none';
            entry.previewItems.forEach((it) => itemList.appendChild(makeItemWrap(it, 84)));
        }

        list.appendChild(card);
    });

    // Tháp Hệ gốc (Panel_Race — 5 tháp Khoa Học / Ma Pháp / Chiến Đấu / Thần Minh / Ác Ma)
    const raceTpl = ui.el('Panel_Race');
    if (raceTpl && Array.isArray(raceTowers) && raceTowers.length > 0) {
        const racePanel = raceTpl.cloneNode(true);
        racePanel.classList.remove('hvu-hide');
        racePanel.style.position = 'relative';
        racePanel.style.left = '';
        racePanel.style.bottom = '';
        racePanel.style.flex = '0 0 570px';

        const byRace = new Map(raceTowers.map((rt) => [Number(rt.raceType), rt]));
        for (let idx = 1; idx <= 5; idx++) {
            const raceType = idx + 1; // Image_race_1..5 -> RaceType 2..6
            const img = racePanel.querySelector(`[data-n="Image_race_${idx}"]`);
            if (!img) continue;
            const rt = byRace.get(raceType);
            const lvEl = img.querySelector('[data-n="Text_lv"]');
            const timeEl = img.querySelector('[data-n="Text_time"]');
            const unlocked = Boolean(rt?.unlocked);

            if (lvEl) {
                lvEl.textContent = rt ? `Ải ${fmt(rt.floor)}` : 'Ải 0';
                lvEl.style.width = '180px';
                lvEl.style.justifyContent = 'center';
            }
            if (timeEl) {
                const cleanDesc = (rt?.openDesc || '').replace(/#C\([^)]*\)/g, '').trim();
                timeEl.textContent = unlocked
                    ? (cleanDesc || 'Đang mở')
                    : `Lv.${rt?.openLevel || 140} mở`;
                timeEl.style.width = '180px';
                timeEl.style.justifyContent = 'center';
                timeEl.style.fontSize = '18px';
                timeEl.style.color = unlocked ? '#a7f3d0' : '#fde68a';
                timeEl.style.textShadow = '0 1px 3px #000';
            }
            img.style.filter = unlocked ? '' : 'grayscale(.65) brightness(.8)';
            img.classList.add('hvu-clickable');
            img.title = rt ? `${rt.name} — Tầng ${rt.floor}/${rt.maxFloor}` : '';

            // Chấm đỏ nếu có mốc thưởng nhận được
            if (rt && rt.claimableStageClearCount > 0) {
                const dot = document.createElement('div');
                dot.className = 'hvu hvu-text';
                dot.style.cssText = 'right:18px;top:16px;min-width:26px;height:26px;padding:0 6px;border-radius:13px;'
                    + 'justify-content:center;background:#e11d48;border:2px solid #fff;font-size:15px;font-weight:800;color:#fff;z-index:8';
                dot.textContent = String(rt.claimableStageClearCount);
                img.appendChild(dot);
            }

            img.onclick = (ev) => {
                ev.stopPropagation();
                if (!rt) return;
                if (!unlocked) {
                    showToast(`${rt.name} mở khi đạt cấp ${rt.openLevel}.`, true);
                    return;
                }
                openRaceTower(rt.raceType, { onClose: () => renderTowerChoice() });
            };
        }
        list.appendChild(racePanel);
    }
}

export async function openTowerChoice() {
    closeTowerChoice();
    const ui = await openHvbvScreen('UITowerChoice', { touchClose: false });
    choiceUi = ui;
    ['Panel_Tran', 'Panel_Race', 'Panel_item'].forEach((n) => ui.hide(n));
    ui.all('Button_back').forEach((b) => ui.click(b, () => closeTowerChoice()));
    await renderTowerChoice();
    return ui;
}

export function closeTowerChoice() {
    if (choiceUi) {
        choiceUi.close();
        choiceUi = null;
    }
}

// ============================================================================
// 2. Màn Chính Cung Hades (UITowerPurgatory)
// ============================================================================
function renderPurgatory() {
    if (!activeUi) return;
    const ui = activeUi;
    const d = overview;

    ui.text('Text_settle', 'Lượt càn quét còn:');
    ui.text('Text_settle_num', d ? String(d.count ?? 0) : '0');
    ui.text('Text_surplus', 'Lượt mua còn lại:');
    ui.text('Text_surplus_num', d ? String(d.buyLeft ?? 0) : '0');

    // Chỉnh vị trí số tránh đè chữ dài
    const settleEl = ui.el('Text_settle');
    const settleNum = ui.el('Text_settle_num');
    const surplusEl = ui.el('Text_surplus');
    const surplusNum = ui.el('Text_surplus_num');
    if (settleEl) settleEl.style.left = '430px';
    if (settleNum) settleNum.style.left = '624px';
    if (surplusEl) surplusEl.style.left = '430px';
    if (surplusNum) surplusNum.style.left = '624px';

    let banner = ui.root.querySelector('.cl-pur-power');
    if (!banner) {
        banner = document.createElement('div');
        banner.className = 'hvu hvu-text cl-pur-power';
        banner.style.cssText = 'left:90px;bottom:1068px;width:540px;height:36px;justify-content:center;border-radius:16px;'
            + 'background:rgba(24,10,28,.82);border:1px solid #d4af5a;font-size:18px;color:#ffe9a6;text-shadow:0 1px 3px #000;z-index:10';
        ui.root.appendChild(banner);
    }
    const cur = (d?.layers || []).find((l) => l.current);
    const power = Number(state.data?.totalTeamPower || 0);
    const claimableStars = (d?.starRewards || []).filter((r) => r.claimable).length;
    banner.textContent = d
        ? `Cung Hades: tầng ${fmt(d.layer)}/${fmt(d.maxLayer)} • ★ ${fmt(d.totalStars)} • Đề xuất: ${fmtCompact(cur?.recommend || 0)}`
        : 'Đang tải Cung Hades...';
    banner.style.color = cur && power < cur.recommend ? '#ff9f8e' : '#ffe9a6';

    // Chấm đỏ trên nút Hành Trình khi có mốc sao nhận được
    const roadBtn = ui.el('Button_road');
    if (roadBtn) {
        let dot = roadBtn.querySelector('.cl-pur-dot');
        if (claimableStars > 0) {
            if (!dot) {
                dot = document.createElement('div');
                dot.className = 'hvu hvu-text cl-pur-dot';
                dot.style.cssText = 'right:-2px;top:-2px;min-width:24px;height:24px;padding:0 5px;border-radius:12px;'
                    + 'justify-content:center;background:#e11d48;border:2px solid #fff;font-size:14px;font-weight:800;color:#fff;z-index:12';
                roadBtn.appendChild(dot);
            }
            dot.textContent = String(claimableStars);
        } else if (dot) {
            dot.remove();
        }
    }

    const list = ui.el('ListView_tower');
    const tpl = ui.el('Panel_tower');
    const heroTpl = ui.el('Panel_hero');
    if (!list || !tpl || !d) return;
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '0px';

    [...(d.layers || [])].sort((a, b) => b.layer - a.layer).forEach((f) => {
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.left = '';
        row.style.bottom = '';

        const q = (n) => row.querySelector(`[data-n="${n}"]`);
        const layerTxt = q('Text_layers');
        if (layerTxt) layerTxt.textContent = f.name || `Tầng ${f.layer}`;

        // Ẩn Panel_lord (thách đấu chủ tầng liên server không có trong bản đơn)
        const lord = q('Panel_lord');
        if (lord) lord.classList.add('hvu-hide');

        const locked = f.layer > d.layer + 1;
        const mask = q('Image_mask');
        if (mask) mask.classList.toggle('hvu-hide', !locked);

        // Đổi nền tầng đã chinh phục như bản gốc (tower_2.png)
        const bg = q('Image_celebrity_bg');
        if (bg && f.cleared) {
            bg.style.backgroundImage = `url('${TOWER_TEX}tower_2.png')`;
        }

        // 3 sao từng tầng
        for (let i = 1; i <= 3; i++) {
            const light = q(`Image_star_light_${i}`);
            const dark = q(`Image_star_dark_${i}`);
            const lit = i <= Number(f.stars || 0);
            if (light) light.classList.toggle('hvu-hide', !lit);
            if (dark) dark.classList.toggle('hvu-hide', lit);
        }

        const btnChal = q('Button_challenge');
        const btnRaid = q('Button_raiding');
        const btnCost = q('Button_raiding_cost');

        if (btnChal) {
            btnChal.classList.add('hvu-hide');
            const ct = btnChal.querySelector('[data-n="Text_challenge"]');
            if (ct) ct.textContent = busy ? 'Đang vào...' : (f.cleared ? (f.stars < 3 ? 'Đánh lại' : 'Chi tiết') : 'Khiêu chiến');
            btnChal.classList.toggle('hvu-disabled', busy);
            btnChal.onclick = (ev) => { ev.stopPropagation(); if (!busy) openPurLayerDetail(f); };
        }
        if (btnRaid) {
            btnRaid.classList.add('hvu-hide');
            const rt = btnRaid.querySelector('[data-n="Text_raiding"]');
            if (rt) rt.textContent = 'Càn quét';
            btnRaid.onclick = (ev) => { ev.stopPropagation(); sweepPurgatory(); };
        }
        if (btnCost) {
            btnCost.classList.add('hvu-hide');
            const ct = btnCost.querySelector('[data-n="Text_raiding_cost"]');
            const cn = btnCost.querySelector('[data-n="Text_raiding_cost_num"]');
            if (ct) ct.textContent = String(d.nextBuyCost > 0 ? d.nextBuyCost : 0);
            if (cn) cn.textContent = 'Càn quét';
            btnCost.onclick = (ev) => { ev.stopPropagation(); buyAndSweepPurgatory(); };
        }

        // Hiển thị nút theo trạng thái tầng (khớp UITowerPurgatory.lua)
        if (!locked) {
            if (f.current) {
                btnChal?.classList.remove('hvu-hide');
            } else if (f.cleared && f.layer === d.layer && f.stars === 3) {
                if (d.count > 0) btnRaid?.classList.remove('hvu-hide');
                else if (d.buyLeft > 0) btnCost?.classList.remove('hvu-hide');
                else btnChal?.classList.remove('hvu-hide');
            } else {
                btnChal?.classList.remove('hvu-hide');
            }
        }

        // Danh sách quái của tầng
        const hList = q('ListView_heros');
        if (hList && heroTpl) {
            hList.innerHTML = '';
            if (!locked && f.stars < 3) {
                hList.classList.remove('hvu-hide');
                hList.style.justifyContent = 'center';
                hList.style.alignItems = 'flex-end';
                hList.style.gap = '14px';
                (f.monsters || []).forEach((m) => {
                    const hc = heroTpl.cloneNode(true);
                    hc.classList.remove('hvu-hide');
                    hc.style.position = 'relative';
                    hc.style.left = '';
                    hc.style.bottom = '';
                    hc.style.width = '110px';
                    hc.style.height = '180px';
                    const tp = hc.querySelector('[data-n="Image_type"]');
                    const raceIcon = RACE_ICONS[m.race];
                    if (tp) {
                        if (raceIcon) {
                            tp.style.backgroundImage = `url('${uiTex(raceIcon)}')`;
                            tp.classList.remove('hvu-hide');
                        } else {
                            tp.classList.add('hvu-hide');
                        }
                    }
                    const lv = hc.querySelector('[data-n="Text_hero_lv"]');
                    if (lv) lv.textContent = `Lv.${m.level}`;
                    const hold = hc.querySelector('[data-n="Panel_hero_hold"]');
                    if (hold) {
                        hold.innerHTML = '';
                        hold.style.background = `url('${HEAD}${m.shapeId}.png') center/contain no-repeat`;
                        hold.title = `${m.name} (Lv.${m.level})`;
                    }
                    hList.appendChild(hc);
                });
            } else {
                hList.classList.add('hvu-hide');
            }
        }

        if (f.cleared && f.stars === 3) {
            const doneTag = document.createElement('div');
            doneTag.className = 'hvu hvu-text';
            doneTag.style.cssText = 'left:430px;bottom:112px;width:220px;height:40px;justify-content:center;border-radius:12px;'
                + 'background:rgba(20,90,45,.86);border:1px solid #6ee7b7;color:#d1fae5;font-size:20px;font-weight:800';
            doneTag.textContent = '★★★ Hoàn thành 3 sao';
            row.appendChild(doneTag);
        }

        list.appendChild(row);
    });
}

async function loadOverview() {
    try {
        overview = await GameApi.getOriginalPurgatory();
        renderPurgatory();
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Cung Hades', true);
    }
}

async function buyTurn() {
    if (!overview) return;
    if (overview.buyLeft <= 0) {
        showToast('Lượt mua hôm nay đã hết.', true);
        return;
    }
    const cost = overview.nextBuyCost;
    const ok = await openComicConfirmModal({
        title: 'Mua lượt Cung Hades',
        desc: `Tốn ${fmt(cost)} Kim Cương để mua 1 lượt càn quét Cung Hades? (Hôm nay còn ${overview.buyLeft} lượt mua)`,
    });
    if (!ok) return;
    await withActionLock(async () => {
        try {
            await GameApi.buyOriginalPurgatory();
            showToast(`Đã mua 1 lượt càn quét Cung Hades (-${fmt(cost)} Kim Cương).`);
            await refreshState();
            await loadOverview();
        } catch (e) {
            showToast(e.message || 'Không thể mua lượt', true);
        }
    });
}

async function sweepPurgatory(onDone = null) {
    if (!overview) return;
    if (overview.count <= 0) {
        await buyAndSweepPurgatory(onDone);
        return;
    }
    await withActionLock(async () => {
        try {
            const r = await GameApi.sweepOriginalPurgatory();
            showToast(`Càn quét Cung Hades: ${awardText(r.award)}`);
            await refreshState();
            await loadOverview();
            if (typeof onDone === 'function') onDone();
            await showRewardPopup(r, { title: 'CÀN QUÉT CUNG HADES', subtitle: `Tầng ${overview.layer}` });
        } catch (e) {
            showToast(e.message || 'Không càn quét được Cung Hades', true);
        }
    });
}

async function buyAndSweepPurgatory(onDone = null) {
    if (!overview) return;
    if (overview.buyLeft <= 0) {
        showToast('Lượt mua hôm nay đã hết.', true);
        return;
    }
    const cost = overview.nextBuyCost;
    const ok = await openComicConfirmModal({
        title: 'Mua & Càn quét Cung Hades',
        desc: `Tốn ${fmt(cost)} Kim Cương để mua 1 lượt và càn quét tầng ${overview.layer}? (Còn ${overview.buyLeft} lượt mua hôm nay)`,
    });
    if (!ok) return;
    await withActionLock(async () => {
        try {
            await GameApi.buyOriginalPurgatory();
            const r = await GameApi.sweepOriginalPurgatory();
            showToast(`Càn quét tầng ${overview.layer}: ${awardText(r.award)}`);
            await refreshState();
            await loadOverview();
            if (typeof onDone === 'function') onDone();
            await showRewardPopup(r, { title: 'CÀN QUÉT CUNG HADES', subtitle: `Tầng ${overview.layer}` });
        } catch (e) {
            showToast(e.message || 'Không thể mua lượt càn quét', true);
        }
    });
}

// ============================================================================
// 3. Popup Chi Tiết Tầng (UITowerPurMass)
// ============================================================================
async function openPurLayerDetail(f) {
    if (!f || !overview) return;
    const ui = await openHvbvScreen('UITowerPurMass');
    ['Panel_item_list', 'BitmapFontLabel_1', 'Text_floor'].forEach((n) => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_video', () => { ui.close(); openVideo('TOWER'); });

    // Tiêu đề tầng đặt ngay trên ảnh khung
    const titleEl = document.createElement('div');
    titleEl.className = 'hvu hvu-text';
    titleEl.style.cssText = 'left:120px;bottom:1066px;width:480px;height:42px;justify-content:center;'
        + 'font-size:26px;font-weight:800;color:#ffe9a6;text-shadow:0 2px 4px #000;z-index:8';
    titleEl.textContent = `${f.name || `Tầng ${f.layer}`}${f.master ? ' (Đại Sư)' : ''}`;
    ui.root.appendChild(titleEl);

    ui.text('Text_recommend', 'Đề xuất lực chiến:');
    ui.text('Text_power', fmt(f.recommend));
    ui.text('Text_max_speed', 'Loại tầng:');
    ui.text('Text_11', f.master ? 'Tầng Đại Sư' : 'Tầng Thường');
    ui.text('Text_min_fight', 'Thành tích:');
    ui.text('Text_name_speed', `${f.stars || 0}/3 sao`);
    ui.text('Text_reword', 'Thưởng khiêu chiến');
    ui.text('Text_tip', 'Đạt 3 sao tầng cao nhất để càn quét');

    // Canh chữ gọn không tràn
    const tipEl = ui.el('Text_tip');
    if (tipEl) {
        tipEl.style.left = '240px';
        tipEl.style.width = '440px';
        tipEl.style.justifyContent = 'flex-end';
    }

    // Chân dung boss chính
    const charBox = ui.el('Panel_character');
    const leadMonster = (f.monsters || [])[0];
    if (charBox && leadMonster) {
        charBox.innerHTML = '';
        charBox.style.background = `url('${HEAD}${leadMonster.shapeId}.png') center/contain no-repeat`;
        charBox.title = `${leadMonster.name} Lv.${leadMonster.level}`;
    }

    // 3 điều kiện sao
    const conds = f.starConditions || [];
    for (let i = 1; i <= 3; i++) {
        const condTxt = ui.el(`Text_cond_${i}`);
        const light = ui.el(`Image_star_light_${i}`);
        const dark = ui.el(`Image_star_dark_${i}`);
        const text = conds[i - 1] || (i === 1 ? 'Chiến thắng trận đấu' : '');
        if (condTxt) {
            condTxt.textContent = text;
            condTxt.style.width = '560px';
        }
        const lit = i <= Number(f.stars || 0);
        if (light) light.classList.toggle('hvu-hide', !lit);
        if (dark) dark.classList.toggle('hvu-hide', lit);
    }

    // Danh sách thưởng (ưu tiên thưởng lần đầu nếu chưa qua)
    const rewList = ui.el('ListView_item');
    const itemTpl = ui.el('Panel_item_list');
    if (rewList && itemTpl) {
        rewList.innerHTML = '';
        rewList.style.width = '625px';
        rewList.style.flexDirection = 'row';
        rewList.style.flexWrap = 'nowrap';
        rewList.style.alignItems = 'center';
        rewList.style.gap = '10px';
        rewList.style.overflowX = 'auto';
        rewList.style.overflowY = 'hidden';

        const drops = [];
        if (!f.cleared) {
            (f.firstReward || []).forEach((it) => drops.push({ ...it, isFirst: true }));
        }
        (f.sweepReward || []).forEach((it) => drops.push({ ...it, isFirst: false }));

        drops.forEach((it) => {
            const cellWrap = itemTpl.cloneNode(true);
            cellWrap.classList.remove('hvu-hide');
            cellWrap.style.position = 'relative';
            cellWrap.style.left = '';
            cellWrap.style.bottom = '';
            cellWrap.style.width = '104px';
            cellWrap.style.height = '104px';
            cellWrap.style.flex = '0 0 104px';

            const panel = cellWrap.querySelector('[data-n="Panel_item"]');
            const firstTag = cellWrap.querySelector('[data-n="Image_13"]');
            if (panel) {
                panel.style.width = '96px';
                panel.style.height = '96px';
                mountItem(panel, itemCell({
                    icon: itemIconUrl(it),
                    quality: it.quality ?? 0,
                    count: fmtCompact(it.count ?? 0),
                    size: 96,
                }));
                panel.title = `${it.name || `Vật phẩm #${it.itemId}`} ×${fmt(it.count ?? 0)}`;
            }
            if (firstTag) {
                firstTag.classList.toggle('hvu-hide', !it.isFirst);
                firstTag.style.zIndex = '4';
            }
            rewList.appendChild(cellWrap);
        });
    }

    // Nút Khiêu chiến / Càn quét
    const btnChal = ui.el('Button_challenge');
    const btnMop = ui.el('Button_mopping');
    const btnCost = ui.el('Button_raiding_cost');
    ui.text('Text_challenge', 'Khiêu chiến');
    ui.text('Text_mopping', 'Càn quét');
    ui.text('Text_raiding_cost', String(overview.nextBuyCost > 0 ? overview.nextBuyCost : 0));
    ui.text('Text_raiding_cost_num', 'Càn quét');

    const canSweepHere = f.cleared && f.layer === overview.layer && f.stars === 3;
    if (!canSweepHere) {
        ui.hide('Button_mopping');
        ui.hide('Button_raiding_cost');
        if (btnChal) btnChal.style.left = '279px';
    } else if (overview.count > 0) {
        ui.show('Button_mopping');
        ui.hide('Button_raiding_cost');
    } else if (overview.buyLeft > 0) {
        ui.hide('Button_mopping');
        ui.show('Button_raiding_cost');
    } else {
        ui.hide('Button_mopping');
        ui.hide('Button_raiding_cost');
        if (btnChal) btnChal.style.left = '279px';
    }

    ui.click('Button_challenge', () => {
        ui.close();
        startPurgatoryBattle(f.layer, f.name);
    });
    if (btnMop) {
        ui.click(btnMop, () => sweepPurgatory(() => ui.close()));
    }
    if (btnCost) {
        ui.click(btnCost, () => buyAndSweepPurgatory(() => ui.close()));
    }
}

// ============================================================================
// 4. Chiến Đấu & Màn Thắng Riêng (UITowerPurWin)
// ============================================================================
async function openPurWinModal(res, layerName, onDone) {
    const ui = await openHvbvScreen('UITowerPurWin', {
        touchClose: true,
        onClose: () => { if (typeof onDone === 'function') onDone(); },
    });
    if (ui.overlay) ui.overlay.style.zIndex = '1500';
    ui.hide('Panel_goods');
    ui.hide('Button_data');
    ui.text('Text_des', 'Vật phẩm nhận được');

    const titleEl = document.createElement('div');
    titleEl.className = 'hvu hvu-text';
    titleEl.style.cssText = 'left:120px;bottom:810px;width:480px;height:52px;justify-content:center;'
        + 'font-size:34px;font-weight:900;color:#ffe873;text-shadow:0 3px 6px #000;z-index:6';
    titleEl.textContent = `CHIẾN THẮNG • ${layerName || `Tầng ${res.layer}`} (${res.stars || 0}/3★)`;
    ui.root.appendChild(titleEl);

    const results = res.starResults || [];
    for (let i = 1; i <= 3; i++) {
        const raw = results[i - 1] || '';
        const met = raw.startsWith('★');
        const clean = raw.replace(/^[★☆]\s*/, '') || (i === 1 ? 'Chiến thắng trận đấu' : '');
        const txt = ui.el(`Text_cond_${i}`);
        const light = ui.el(`Image_star_light_${i}`);
        const dark = ui.el(`Image_star_dark_${i}`);
        if (txt) {
            txt.textContent = clean;
            txt.style.width = '480px';
            txt.style.color = met ? '#ffe9a6' : '#cbd5e1';
        }
        if (light) light.classList.toggle('hvu-hide', !met);
        if (dark) dark.classList.toggle('hvu-hide', met);
    }

    const rewList = ui.el('ListView_reward');
    const tpl = ui.el('Panel_goods');
    if (rewList && tpl) {
        rewList.innerHTML = '';
        rewList.style.flexDirection = 'row';
        rewList.style.flexWrap = 'nowrap';
        rewList.style.justifyContent = 'center';
        rewList.style.alignItems = 'center';
        rewList.style.gap = '14px';
        rewList.style.overflowX = 'auto';

        const awards = res.award || [];
        if (!awards.length) {
            const none = document.createElement('div');
            none.style.cssText = 'color:#e2e8f0;font:700 20px HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000';
            none.textContent = 'Đã nhận thưởng lần đầu trước đó (chỉ cập nhật sao)';
            rewList.appendChild(none);
        } else {
            awards.forEach((it) => {
                const cell = tpl.cloneNode(true);
                cell.classList.remove('hvu-hide');
                cell.style.position = 'relative';
                cell.style.left = '';
                cell.style.bottom = '';
                const panel = cell.querySelector('[data-n="Panel_item"]');
                const nameEl = cell.querySelector('[data-n="Text_name"]');
                const badge = cell.querySelector('[data-n="Image_21"]');
                if (badge) badge.classList.add('hvu-hide');
                if (panel) {
                    mountItem(panel, itemCell({
                        icon: itemIconUrl(it),
                        quality: it.quality ?? 0,
                        count: fmtCompact(it.count ?? 0),
                        size: 98,
                    }));
                }
                if (nameEl) {
                    nameEl.textContent = it.name || `#${it.itemId}`;
                    nameEl.style.width = '112px';
                    nameEl.style.justifyContent = 'center';
                    nameEl.style.fontSize = '16px';
                    nameEl.style.overflow = 'hidden';
                    nameEl.style.textOverflow = 'ellipsis';
                }
                rewList.appendChild(cell);
            });
        }
    }

    const closeHint = ui.el('Image_close');
    if (closeHint) {
        closeHint.classList.add('hvu-clickable');
        closeHint.onclick = (ev) => { ev.stopPropagation(); ui.close(); };
    }
}

async function startPurgatoryBattle(layer, layerName = '') {
    if (busy || !activeUi) return;
    busy = true;
    renderPurgatory();
    try {
        const res = await GameApi.challengeOriginalPurgatory(layer);
        const report = { ...res.battle, originalAward: res.award };
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            ground: 2001,
            title: report.stageTitle || `Cung Hades • Tầng ${layer}`,
            playerName: state.data?.profile?.username || 'Bạn',
            customWin: async (closeBattle) => {
                await openPurWinModal(res, layerName || `Tầng ${layer}`, () => closeBattle());
            },
            onClose: async () => {
                await refreshState();
                await loadOverview();
                if (!res.victory) {
                    showToast('Chưa vượt qua tầng Cung Hades này. Hãy nâng cấp hoặc điều chỉnh đội hình rồi thử lại!');
                }
            },
            onReplay: async () => {
                await refreshState();
                await startPurgatoryBattle(layer, layerName);
            },
        });
    } catch (e) {
        if ((e.message || '').includes('Chưa bày trận')) {
            busy = false;
            showToast('Hãy xếp tướng gốc vào đội hình trước khi khiêu chiến Cung Hades.', true);
            await openLine({ onBattle: () => startPurgatoryBattle(layer, layerName) });
            return;
        }
        showToast(e.message || 'Không thể khiêu chiến Cung Hades', true);
    } finally {
        busy = false;
        renderPurgatory();
    }
}

// ============================================================================
// 5. Popup Rương Mốc Sao — Hành Trình Khiêu Chiến (UITowerPurTarget)
// ============================================================================
async function openPurTargetModal() {
    if (!overview) await loadOverview();
    const ui = await openHvbvScreen('UITowerPurTarget');
    ['Panel_list', 'Panel_lock_item', 'Button_unlock', 'Image_unlock'].forEach((n) => ui.hide(n));
    ui.text('Text_exp', 'Hành Trình');
    ui.text('Text_king', 'Vương Giả');
    ui.click('Button_back', () => ui.close());
    ui.click('Button_details', () => openRuleModal({
        title: 'Luật Hành Trình & Vương Giả',
        sections: PURGATORY_TARGET_RULE_SECTIONS,
    }));

    let page = 1;
    const btnExp = ui.el('Button_exp');
    const btnKing = ui.el('Button_king');
    const txtExp = ui.el('Text_exp');
    const txtKing = ui.el('Text_king');

    function updateTabs() {
        if (btnExp) btnExp.style.filter = page === 1 ? 'brightness(1.12)' : 'brightness(.82)';
        if (btnKing) btnKing.style.filter = page === 2 ? 'brightness(1.12)' : 'brightness(.82)';
        if (txtExp) txtExp.style.color = page === 1 ? '#71310b' : '#f2e2b0';
        if (txtKing) txtKing.style.color = page === 2 ? '#71310b' : '#f2e2b0';
    }

    function renderTarget() {
        if (!overview) return;
        const total = Number(overview.totalStars || 0);
        const masterReq = Number(overview.masterStars || 375);

        ui.show('Panel_exp', page === 1);
        ui.show('Panel_king', page === 2);
        ui.text('Text_star_num', `Số sao nhận: ${fmt(total)}`);
        if (page === 1) {
            ui.img('Image_advert', `${PUR_TEX}towerpur_1.png`);
        } else {
            ui.img('Image_adv', `${PUR_TEX}towerpur_2.png`);
            ui.hide('Button_unlock');
            ui.hide('Image_unlock');
            ui.hide('Button_go');
        }
        updateTabs();

        const list = ui.el(page === 1 ? 'ListView_2' : 'ListView_king');
        const tpl = ui.el('Panel_list');
        const lockItemTpl = ui.el('Panel_lock_item');
        if (!list || !tpl) return;

        const rows = (overview.starRewards || []).filter((r) => r.type === page);
        rows.sort((a, b) => {
            const rank = (x) => (x.claimable ? 0 : !x.claimed ? 1 : 2);
            return rank(a) - rank(b) || (a.index - b.index);
        });

        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '6px 0';

        if (!rows.length) {
            const empty = document.createElement('div');
            empty.style.cssText = 'padding:40px 16px;text-align:center;color:#5a3210;font:700 20px HVBV-UTM,sans-serif';
            empty.textContent = page === 2
                ? `Đạt tổng ${masterReq} sao để mở mốc thưởng Vương Giả.`
                : 'Chưa có mốc thưởng sao nào.';
            list.appendChild(empty);
            return;
        }

        rows.forEach((r) => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 140px';

            const q = (n) => row.querySelector(`[data-n="${n}"]`);
            const title = q('Text_reword');
            if (title) {
                title.textContent = `Tổng cấp sao đạt ${fmt(r.star)} sao được nhận (${fmt(Math.min(total, r.star))}/${fmt(r.star)})`;
                title.style.width = '440px';
                title.style.color = '#5c2f0c';
            }

            const itemList = q('ListView_item');
            if (itemList) {
                itemList.innerHTML = '';
                itemList.style.width = '420px';
                itemList.style.flexDirection = 'row';
                itemList.style.flexWrap = 'nowrap';
                itemList.style.alignItems = 'center';
                itemList.style.gap = '8px';
                itemList.style.overflowX = 'auto';
                itemList.style.overflowY = 'hidden';

                (r.reward || []).forEach((it) => {
                    if (lockItemTpl) {
                        const cell = lockItemTpl.cloneNode(true);
                        cell.classList.remove('hvu-hide');
                        cell.style.position = 'relative';
                        cell.style.left = '';
                        cell.style.bottom = '';
                        cell.style.width = '88px';
                        cell.style.height = '88px';
                        cell.style.flex = '0 0 88px';
                        const panel = cell.querySelector('[data-n="Panel_item"]');
                        const knit = cell.querySelector('[data-n="Image_knit"]');
                        if (knit) knit.classList.add('hvu-hide');
                        if (panel) {
                            panel.style.width = '84px';
                            panel.style.height = '84px';
                            mountItem(panel, itemCell({
                                icon: itemIconUrl(it),
                                quality: it.quality ?? 0,
                                count: fmtCompact(it.count ?? 0),
                                size: 84,
                            }));
                            panel.title = `${it.name || `Vật phẩm #${it.itemId}`} ×${fmt(it.count ?? 0)}`;
                        }
                        itemList.appendChild(cell);
                    } else {
                        itemList.appendChild(makeItemWrap(it, 84));
                    }
                });
            }

            const btnGet = q('Button_get');
            const btnGo = q('Button_go');
            const imgGet = q('Image_get');
            const imgLock = q('Image_lock');
            const imgDone = q('Image_complete');

            if (imgLock) imgLock.classList.add('hvu-hide');
            if (imgDone) imgDone.classList.add('hvu-hide');

            if (btnGet) {
                btnGet.classList.toggle('hvu-hide', !r.claimable);
                const t = btnGet.querySelector('[data-n="Text_get"]');
                if (t) t.textContent = 'Nhận';
                btnGet.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimOriginalPurgatoryStar(r.type, r.index);
                            showToast(`Nhận mốc ${r.star}★: ${awardText(res.award)}`);
                            await refreshState();
                            await loadOverview();
                            renderTarget();
                            await showRewardPopup(res, { title: `THƯỞNG MỐC ${r.star}★`, subtitle: 'Cung Hades' });
                        } catch (e) {
                            showToast(e.message || 'Không nhận được mốc thưởng sao', true);
                        }
                    });
                };
            }
            if (btnGo) {
                btnGo.classList.toggle('hvu-hide', r.claimed || r.claimable);
                const t = btnGo.querySelector('[data-n="Text_go"]');
                if (t) t.textContent = 'Đi đến';
                btnGo.onclick = (ev) => { ev.stopPropagation(); ui.close(); };
            }
            if (imgGet) {
                imgGet.classList.toggle('hvu-hide', !r.claimed);
                const t = imgGet.querySelector('[data-n="Text_4"]');
                if (t) t.textContent = 'Đã nhận';
            }

            list.appendChild(row);
        });
    }

    ui.click('Button_exp', () => {
        if (page === 1) return;
        page = 1;
        renderTarget();
    });
    ui.click('Button_king', () => {
        const masterReq = Number(overview?.masterStars || 375);
        const total = Number(overview?.totalStars || 0);
        if (total < masterReq) {
            showToast(`Tổng sao đạt ${masterReq} mở (hiện có ${total}★).`, true);
            return;
        }
        if (page === 2) return;
        page = 2;
        renderTarget();
    });

    renderTarget();
}

// ============================================================================
// 6. Popup Lọc Cấp Sao (UITowerPurStar)
// ============================================================================
async function openPurStarFilter() {
    if (!overview) await loadOverview();
    const ui = await openHvbvScreen('UITowerPurStar');
    ui.hide('Panel_floor');
    ui.text('Text_one_star', 'Tầng 1 sao');
    ui.text('Text_two_star', 'Tầng 2 sao');
    ui.click('Button_back', () => ui.close());

    let starPage = 1;
    const btn1 = ui.el('Button_one_star');
    const btn2 = ui.el('Button_two_star');
    const txt1 = ui.el('Text_one_star');
    const txt2 = ui.el('Text_two_star');

    function renderStarList() {
        if (btn1) btn1.style.filter = starPage === 1 ? 'brightness(1.12)' : 'brightness(.82)';
        if (btn2) btn2.style.filter = starPage === 2 ? 'brightness(1.12)' : 'brightness(.82)';
        if (txt1) txt1.style.color = starPage === 1 ? '#71310b' : '#f2e2b0';
        if (txt2) txt2.style.color = starPage === 2 ? '#71310b' : '#f2e2b0';

        const list = ui.el('ListView_list');
        const tpl = ui.el('Panel_floor');
        if (!list || !tpl) return;
        list.innerHTML = '';

        const sourceLayers = Array.isArray(overview?.incompleteLayers)
            ? overview.incompleteLayers
            : (overview?.layers || []);
        const matched = sourceLayers.filter((l) => l.cleared && Number(l.stars) === starPage);
        ui.show('Image_no_list', matched.length === 0);
        if (!matched.length) {
            ui.text('Text_king', `Không có tầng tháp vượt ải ${starPage} sao`);
            return;
        }

        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '8px 0px';
        list.style.padding = '8px 0';

        matched.forEach((l) => {
            const cell = tpl.cloneNode(true);
            cell.classList.remove('hvu-hide');
            cell.style.position = 'relative';
            cell.style.left = '';
            cell.style.bottom = '';
            const btn = cell.querySelector('[data-n="Button_one_floor"]');
            const txt = cell.querySelector('[data-n="Text_one_floor"]');
            if (txt) txt.textContent = l.name || `Ải ${l.layer}`;
            if (btn) {
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    openPurLayerDetail(l);
                };
            }
            list.appendChild(cell);
        });
    }

    ui.click('Button_one_star', () => { starPage = 1; renderStarList(); });
    ui.click('Button_two_star', () => { starPage = 2; renderStarList(); });
    renderStarList();
}

// ============================================================================
// 6b. Popup Cửa Hàng Cung Hades (UITowerPurShop — Shop #22 Ngày & Shop #21 Vĩnh viễn)
// ============================================================================
async function openPurShopModal() {
    if (!overview) await loadOverview();
    const ui = await openHvbvScreen('UITowerPurShop', { touchClose: true });
    ui.click('Panel_touch', () => ui.close());
    ui.img('Image_title', '/classic-game/res/icon/UITitle/title_66.png');

    // Khử sạch chuỗi mẫu CJK & #C( trên template trước khi ẩn
    const tpl = ui.el('Panel_content');
    if (tpl) {
        const tn = tpl.querySelector('[data-n="Text_name"]');
        const tl = tpl.querySelector('[data-n="Text_lock"]');
        const tlm = tpl.querySelector('[data-n="Text_limit"]');
        const td = tpl.querySelector('[data-n="Text_discount"]');
        if (tn) tn.textContent = '';
        if (tl) tl.textContent = '';
        if (tlm) tlm.textContent = '';
        if (td) td.textContent = '';
        tpl.classList.add('hvu-hide');
    }

    const btnWeek = ui.el('Button_week');
    const btnEver = ui.el('Button_ever');
    const txtWeek = ui.el('Text_week');
    const txtEver = ui.el('Text_ever');
    if (txtWeek) { txtWeek.textContent = 'Hạn Mua Ngày'; txtWeek.style.width = '126px'; txtWeek.style.left = '4px'; txtWeek.style.justifyContent = 'center'; txtWeek.style.fontSize = '17px'; }
    if (txtEver) { txtEver.textContent = 'Mua Vĩnh Viễn'; txtEver.style.width = '126px'; txtEver.style.left = '4px'; txtEver.style.justifyContent = 'center'; txtEver.style.fontSize = '17px'; }

    const starLbl = ui.el('Text_6');
    if (starLbl) {
        starLbl.style.left = '48px';
        starLbl.style.width = '360px';
        starLbl.style.justifyContent = 'flex-start';
        starLbl.style.fontSize = '20px';
        starLbl.style.color = '#ffe9a6';
        starLbl.style.textShadow = '0 1px 3px #000';
    }

    // Đưa cụm hiển thị số dư tiền tệ (Image_deposit / Image_diamond_1 / Text_deposit) vào góc trên-phải gọn gàng
    const depBg = ui.el('Image_deposit');
    const depIcon = ui.el('Image_diamond_1');
    const depTxt = ui.el('Text_deposit');
    if (depBg) { depBg.style.left = '510px'; depBg.style.bottom = '1122px'; depBg.style.zIndex = '6'; }
    if (depIcon) { depIcon.style.left = '478px'; depIcon.style.bottom = '1115px'; depIcon.style.width = '46px'; depIcon.style.height = '46px'; depIcon.style.zIndex = '7'; }
    if (depTxt) { depTxt.style.left = '526px'; depTxt.style.bottom = '1128px'; depTxt.style.width = '126px'; depTxt.style.fontSize = '20px'; depTxt.style.justifyContent = 'center'; depTxt.style.zIndex = '7'; }

    let activeShopId = 22; // 22 = Hạn mua ngày, 21 = Hạn mua trọn đời
    let shopData = null;

    function updateTabs() {
        if (btnWeek) btnWeek.style.filter = activeShopId === 22 ? 'brightness(1.15)' : 'brightness(.78)';
        if (btnEver) btnEver.style.filter = activeShopId === 21 ? 'brightness(1.15)' : 'brightness(.78)';
        if (txtWeek) txtWeek.style.color = activeShopId === 22 ? '#71310b' : '#f2e2b0';
        if (txtEver) txtEver.style.color = activeShopId === 21 ? '#71310b' : '#f2e2b0';
    }

    function renderShop() {
        updateTabs();
        const totalStars = Number(overview?.totalStars || 0);
        ui.text('Text_6', `Số sao Cung Hades: ${fmt(totalStars)}★`);

        if (shopData) {
            const curId = Number(shopData.currencyItemId || (activeShopId === 22 ? 8001 : 8002));
            if (depIcon) depIcon.style.backgroundImage = `url('${ITEM_ICON}${curId}.png')`;
            if (depTxt) depTxt.textContent = fmtCompact(shopData.currencyBalance ?? 0);
        }

        const list = ui.el('ListView_commodity');
        if (!list || !tpl) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.justifyContent = 'space-between';
        list.style.gap = '8px 0px';
        list.style.padding = '4px 0';

        if (!shopData) {
            const ld = document.createElement('div');
            ld.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#5a3210;font:700 20px HVBV-UTM,sans-serif';
            ld.textContent = 'Đang tải Cửa Hàng Cung Hades...';
            list.appendChild(ld);
            return;
        }

        const goods = [...(shopData.goods || [])].sort((a, b) => {
            const rank = (x) => (x.soldOut ? 2 : x.starUnlocked ? 0 : 1);
            return rank(a) - rank(b) || (a.position - b.position);
        });

        goods.forEach((g) => {
            const card = tpl.cloneNode(true);
            card.classList.remove('hvu-hide');
            card.classList.add('hvu-clickable');
            card.style.position = 'relative';
            card.style.left = '';
            card.style.bottom = '';
            card.style.width = '306px';
            card.style.height = '148px';
            card.style.flex = '0 0 306px';
            card.style.pointerEvents = 'auto';

            const q = (n) => card.querySelector(`[data-n="${n}"]`);
            const itemSlot = q('Panel_commodity');
            if (itemSlot) {
                mountItem(itemSlot, itemCell({
                    icon: `${ITEM_ICON}${Number(g.icon || g.itemId || 0)}.png`,
                    quality: g.quality ?? 2,
                    count: fmtCompact(g.num ?? 1),
                    size: 98,
                }));
            }
            const nameEl = q('Text_name');
            if (nameEl) {
                nameEl.textContent = g.itemName || `Vật phẩm #${g.itemId}`;
                nameEl.style.width = '144px';
                nameEl.style.fontSize = '16px';
                nameEl.style.color = '#5c2f0c';
                nameEl.style.whiteSpace = 'nowrap';
                nameEl.style.overflow = 'hidden';
                nameEl.style.textOverflow = 'ellipsis';
                nameEl.style.display = 'block';
            }
            const limitEl = q('Text_limit');
            if (limitEl) limitEl.classList.add('hvu-hide');

            const lockEl = q('Text_lock');
            if (lockEl) {
                lockEl.style.left = '0px';
                lockEl.style.width = '154px';
                lockEl.style.justifyContent = 'flex-start';
                lockEl.style.fontSize = '14px';
                lockEl.style.whiteSpace = 'nowrap';
                if (!g.starUnlocked && g.buyStarMin > 0) {
                    lockEl.textContent = `Đạt ${fmt(g.buyStarMin)}★ mở mua`;
                    lockEl.style.color = '#b91c1c';
                } else {
                    const kind = g.limitType === 1 ? 'Ngày' : 'Trọn đời';
                    lockEl.textContent = `${kind}: ${g.boughtCount}/${g.buyLimit}`;
                    lockEl.style.color = g.soldOut ? '#78716c' : '#15803d';
                }
            }

            const discImg = q('Image_discount');
            const discTxt = q('Text_discount');
            if (g.discount > 0 && g.discount < 10000) {
                const offPct = Math.max(1, Math.round((10000 - g.discount) / 100));
                if (discImg) discImg.classList.remove('hvu-hide');
                if (discTxt) { discTxt.textContent = `-${offPct}%`; discTxt.style.fontSize = '15px'; }
            } else if (discImg) {
                discImg.classList.add('hvu-hide');
            }

            const costIcon = q('Image_diamond');
            if (costIcon) costIcon.style.backgroundImage = `url('${ITEM_ICON}${Number(g.priceItemId || 8002)}.png')`;
            const costTxt = q('Text_race');
            if (costTxt) {
                costTxt.textContent = fmtCompact(g.priceAmount);
                costTxt.style.width = '104px';
                costTxt.style.justifyContent = 'flex-start';
                costTxt.style.fontSize = '19px';
                costTxt.style.color = '#5c2f0c';
            }

            const soldImg = q('Image_soldout');
            if (soldImg) {
                soldImg.classList.toggle('hvu-hide', !g.soldOut);
                soldImg.style.pointerEvents = 'none';
            }

            card.onclick = async (ev) => {
                ev.stopPropagation();
                if (!g.starUnlocked && g.buyStarMin > 0) {
                    showToast(`Cần đạt tổng ${fmt(g.buyStarMin)} sao Cung Hades để mua (hiện có ${fmt(totalStars)}★).`, true);
                    return;
                }
                if (g.soldOut) {
                    showToast('Mặt hàng này đã hết lượt mua.', true);
                    return;
                }
                const ok = await openComicConfirmModal({
                    title: 'Mua vật phẩm Cung Hades',
                    desc: `Tốn ${fmt(g.priceAmount)} ${g.priceItemName || ''} để mua ${g.itemName} ×${fmt(g.num)}?`,
                });
                if (!ok) return;
                withActionLock(async () => {
                    try {
                        const r = await GameApi.buyOriginalShopGoods(activeShopId, g.goodsId, 1);
                        showToast(r.message || `Đã mua ${g.itemName} ×${fmt(g.num)}!`);
                        await refreshState();
                        await loadShop(activeShopId);
                        await showRewardPopup(r, {
                            title: 'MUA HÀNG THÀNH CÔNG',
                            fallbackItems: [{ itemId: g.itemId, name: g.itemName, icon: g.icon || g.itemId, quality: g.quality || 4, count: g.num || 1 }],
                        });
                    } catch (e) {
                        showToast(e.message || 'Không thể mua vật phẩm', true);
                    }
                });
            };
            list.appendChild(card);
        });
    }

    async function loadShop(shopId) {
        activeShopId = shopId;
        shopData = null;
        renderShop();
        try {
            shopData = await GameApi.getOriginalShop(shopId);
            renderShop();
        } catch (e) {
            showToast(e.message || 'Không tải được Cửa Hàng Cung Hades', true);
        }
    }

    ui.click('Button_week', () => { if (activeShopId !== 22) loadShop(22); });
    ui.click('Button_ever', () => { if (activeShopId !== 21) loadShop(21); });
    await loadShop(22);
}

// ============================================================================
// 7. Mở / Đóng Cung Hades
// ============================================================================
export async function openPurgatory(opts = {}) {
    closePurgatory();
    purgatoryOnClose = typeof opts.onClose === 'function' ? opts.onClose : null;
    const ui = await openHvbvScreen('UITowerPurgatory', { touchClose: false });
    activeUi = ui;

    ['Panel_tower', 'Panel_hero', 'Button_fund'].forEach((n) => ui.hide(n));
    ui.text('Text_star', 'Lọc cấp sao');
    ui.text('Text_road', 'Hành Trình');
    ui.text('Text_shop', 'Cửa Hàng');
    ui.text('Text_rank', 'BXH');

    ui.all('Button_back').forEach((b) => ui.click(b, () => closePurgatory()));
    ui.click('Button_add', () => buyTurn());
    ui.click('Button_star', () => openPurStarFilter());
    ui.click('Button_road', () => openPurTargetModal());
    ui.click('Button_rank', () => openRankDetail('PURGATORY', 'BXH Cung Hades'));
    ui.click('Button_rewards', () => openPurShopModal());
    ui.click('Button_instr', () => openRuleModal({
        title: 'Luật Cung Hades',
        sections: PURGATORY_RULE_54_SECTIONS,
    }));

    overview = null;
    renderPurgatory();
    await loadOverview();
    return ui;
}

export function closePurgatory() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
        const cb = purgatoryOnClose;
        purgatoryOnClose = null;
        if (cb) cb();
    }
}
