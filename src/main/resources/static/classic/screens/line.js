// Classic — Bày trận chuẩn APK (UILine + UILineArray + UIMyHeroRestraint + UISupportLine + UIDuelCardSkill + UIMagicChange):
// - Sân 9 ô Spine tướng gốc, 6 trận pháp TAB_Arrangment, kéo-thả hoặc chạm hoán đổi, chạm đúp rút, Tự xếp theo lực chiến, cảnh báo chưa lưu
// - Thanh trên Panel_message: lực chiến thực đội hình + kích hệ Faction Aura (chạm mở UIMyHeroRestraint)
// - Đủ 3 cụm phụ trợ chuẩn gốc: Tiếp Ứng (Panel_support), Duel Disk 4 ô thẻ (Panel_my_duel), Thần Khí (Panel_artifact_my)
/* global spine */

import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { triggerFeatureGuide } from '../core/guide.js';
import { addDot } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openSupportLinePopup } from './support.js';
import { openSupportVehicleModal } from './support-vehicle.js';
import { bobOffset, openHelpTask } from './help-task.js';
import { openDuelCardSkillOrderPopup } from './dueldisk.js';

const W = 720;
const H = 1280;
const ICON = '/classic-game/res/icon/';
const headUrl = (h) => `${ICON}HeroHead/herohead_${h.modelId}.png`;
const skillUrl = (icon) => icon ? `${ICON}Skill/skill_${icon}.png` : '';
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

// Chân tướng theo Panel_hero_1..9 tại frame 21 (up_action) của UILine.csb gốc:
// cột = c/3 (0 trước → x=257, 1 giữa → x=155, 2 sau → x=54), làn = c%3 (0 trên → 712.5, 1 giữa → 610.7, 2 dưới → 509.0)
const CELL_FEET = [[257, 712.5], [257, 610.7], [257, 509], [155, 712.5], [155, 610.7], [155, 509], [54, 712.5], [54, 610.7], [54, 509]];
const LINE_DISC_Y = [712, 609.5, 509.3];

// 6 trận pháp chuẩn TAB_Arrangment của APK gốc (khớp 1-1 với FormationPattern.isOriginalApkArrangement())
const APK_PATTERNS = [
    { code: 'APK_RING_WIND', displayName: 'Nhẫn Phong', shapeCode: '1-2-2', needLevel: 0, icon: 1, background: 7, activeCells: [1, 3, 5, 6, 8], description: 'Trận pháp Nhẫn Phong • Mở từ cấp 1' },
    { code: 'APK_LINH_DU', displayName: 'Linh Du', shapeCode: '2-2-1', needLevel: 20, icon: 2, background: 8, activeCells: [0, 2, 3, 5, 7], description: 'Trận pháp Linh Du • Mở ở cấp 20' },
    { code: 'APK_LUU_TINH', displayName: 'Lưu Tinh', shapeCode: '3-1-1', needLevel: 30, icon: 3, background: 9, activeCells: [0, 1, 2, 4, 7], description: 'Trận pháp Lưu Tinh • Mở ở cấp 30' },
    { code: 'APK_GAI', displayName: 'Gai', shapeCode: '1-1-3', needLevel: 40, icon: 4, background: 10, activeCells: [1, 4, 6, 7, 8], description: 'Trận pháp Gai • Mở ở cấp 40' },
    { code: 'APK_THAN_DAO', displayName: 'Thần Đạo', shapeCode: '2-1-2', needLevel: 50, icon: 5, background: 11, activeCells: [0, 2, 4, 6, 8], description: 'Trận pháp Thần Đạo • Mở ở cấp 50' },
    { code: 'APK_THIEN_KHAI', displayName: 'Thiên Khải', shapeCode: '1-3-1', needLevel: 60, icon: 6, background: 12, activeCells: [1, 3, 4, 5, 7], description: 'Trận pháp Thiên Khải • Mở ở cấp 60' },
];

/** Ô lưới 0..8 của 5 vị trí trong một trận hình. */
export const patternCells = (code) => (APK_PATTERNS.find(p => p.code === code) || APK_PATTERNS[0]).activeCells;

const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
// Button_type_6 = Tất cả (null), 1..3 = Khoa Học/Ma Pháp/Chiến Đấu, 4 = Thần Minh, 5 = Ác Ma, 7 = Hỗn Loạn
const RACE_BTN = {
    Button_type_6: null,
    Button_type_1: 1,
    Button_type_2: 2,
    Button_type_3: 3,
    Button_type_4: 4,
    Button_type_5: 5,
    Button_type_7: 7,
};

const RACE_META = {
    1: { name: 'Khoa Học', icon: 'icon_race_race_1.png' },
    2: { name: 'Ma Pháp', icon: 'icon_race_race_2.png' },
    3: { name: 'Chiến Đấu', icon: 'icon_race_race_3.png' },
    4: { name: 'Thần Minh', icon: 'icon_race_race_4.png' },
    5: { name: 'Ác Ma', icon: 'icon_race_race_5.png' },
    7: { name: 'Hỗn Loạn', icon: 'common_382.png' },
};

// TAB_Hero.HeroType → common_(27 + HeroType).png (UICallNew.lua:114, UIHandbook.lua:172)
const HERO_TYPE_META = {
    1: { name: 'Chiến Binh', icon: 'common_28.png' },
    2: { name: 'Pháp Sư', icon: 'common_29.png' },
    3: { name: 'Tank', icon: 'common_30.png' },
    4: { name: 'Hỗ Trợ', icon: 'common_31.png' },
};

// Tính kích hệ chuẩn khớp StatCalculatorService.computeFactionAura()
function computeLiveFactionAura(team) {
    const counts = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 7: 0 };
    for (const h of team) {
        const r = Number(h.race || 0);
        if (counts[r] != null) counts[r] += 1;
    }
    const coreCounts = [counts[1], counts[2], counts[3], counts[4], counts[5]].filter(c => c > 0).sort((a, b) => b - a);
    const maxSame = coreCounts[0] || 0;
    const secondSame = coreCounts[1] || 0;
    let hpPct = 0;
    let atkPct = 0;
    const activeLabels = [];

    if (maxSame >= 5) {
        hpPct += 20; atkPct += 15;
        activeLabels.push({ name: 'Thuần Hệ (5 tướng)', desc: 'HP +20% • Công +15%' });
    } else if (maxSame === 4) {
        hpPct += 15; atkPct += 10;
        activeLabels.push({ name: 'Đồng Tâm (4 tướng)', desc: 'HP +15% • Công +10%' });
    } else if (maxSame === 3 && secondSame >= 2) {
        hpPct += 13; atkPct += 11;
        activeLabels.push({ name: 'Song Hợp (3 + 2)', desc: 'HP +13% • Công +11%' });
    } else if (maxSame === 3) {
        hpPct += 10; atkPct += 8;
        activeLabels.push({ name: 'Tam Hợp (3 tướng)', desc: 'HP +10% • Công +8%' });
    } else if (counts[1] >= 1 && counts[2] >= 1 && counts[3] >= 1 && counts[4] >= 1 && counts[5] >= 1) {
        hpPct += 14; atkPct += 12;
        activeLabels.push({ name: 'Ngũ Hành Tề Tựu', desc: 'HP +14% • Công +12%' });
    }
    if (counts[7] > 0) {
        const chaosHp = [0, 9, 15, 21, 28, 36][Math.min(5, counts[7])];
        const chaosAtk = [0, 6, 10, 14, 20, 26][Math.min(5, counts[7])];
        hpPct += chaosHp;
        atkPct += chaosAtk;
        activeLabels.push({ name: `Hỗn Loạn (×${counts[7]})`, desc: `HP +${chaosHp}% • Công +${chaosAtk}%` });
    }
    return { counts, hpPct, atkPct, activeLabels };
}

async function openRestraintPopup(team) {
    const ui = await openHvbvScreen('UIMyHeroRestraint', { touchClose: true });
    ui.hide('Panel_activate_att');
    ui.hide('Panel_type_att');
    const aura = computeLiveFactionAura(team);
    ui.text('Text_totalbonus', aura.hpPct > 0 || aura.atkPct > 0
        ? `Tổng kích hệ hiện tại: HP +${aura.hpPct}%  Công +${aura.atkPct}%`
        : 'Chưa kích hoạt hào quang đồng hệ (xếp từ 3 tướng cùng hệ trở lên)');
    const tb = ui.el('Text_totalbonus');
    if (tb) { tb.style.width = '520px'; tb.style.fontSize = '18px'; }

    const list = ui.el('ListView_activate_att');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.gap = '8px';
        list.style.overflowY = 'auto';
        const rules = [
            { title: 'Thuần Hệ (5 tướng cùng hệ)', race: 4, active: aura.activeLabels.some(x => x.name.includes('Thuần Hệ')), lines: ['Ra trận 5 tướng cùng hệ: HP +20% • Công +15%'] },
            { title: 'Song Hợp (3 + 2 tướng)', race: 1, active: aura.activeLabels.some(x => x.name.includes('Song Hợp')), lines: ['Ra trận 3 tướng hệ A + 2 tướng hệ B: HP +13% • Công +11%'] },
            { title: 'Đồng Tâm (4 tướng cùng hệ)', race: 2, active: aura.activeLabels.some(x => x.name.includes('Đồng Tâm')), lines: ['Ra trận 4 tướng cùng hệ: HP +15% • Công +10%'] },
            { title: 'Ngũ Hành Tề Tựu (5 hệ khác nhau)', race: 5, active: aura.activeLabels.some(x => x.name.includes('Ngũ Hành')), lines: ['Mỗi hệ Khoa Học/Ma Pháp/Chiến Đấu/Thần Minh/Ác Ma 1 tướng: HP +14% • Công +12%'] },
            { title: 'Tam Hợp (3 tướng cùng hệ)', race: 3, active: aura.activeLabels.some(x => x.name.includes('Tam Hợp')), lines: ['Ra trận 3 tướng cùng hệ: HP +10% • Công +8%'] },
            { title: 'Hỗn Loạn Cộng Hưởng', race: 7, active: (aura.counts[7] || 0) > 0, lines: ['1/2/3/4/5 tướng Hỗn Loạn: HP +9/15/21/28/36% • Công +6/10/14/20/26%'] },
        ];
        for (const r of rules) {
            const card = ui.clone('Panel_activate_att');
            if (!card) continue;
            card.root.classList.remove('hvu-hide');
            card.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:630px;height:108px;flex:0 0 108px';
            const bg = card.el('Image_activate_att_bg');
            if (bg) { bg.style.height = '102px'; bg.style.bottom = '3px'; }
            const actBorder = card.el('Image_activate');
            if (actBorder) {
                ui.show(actBorder, r.active);
                actBorder.style.height = '102px';
                actBorder.style.bottom = '3px';
            }
            const iconEl = card.el('Image_type_icon');
            if (iconEl) {
                setBg(iconEl, uiTex(RACE_META[r.race]?.icon || 'icon_race_race_1.png'));
                iconEl.style.bottom = '14px';
                iconEl.style.width = '72px';
                iconEl.style.height = '72px';
            }
            const nameEl = card.el('Text_activate_name');
            if (nameEl) {
                nameEl.textContent = r.title;
                nameEl.style.left = '106px';
                nameEl.style.bottom = '66px';
                nameEl.style.width = '480px';
                nameEl.style.textAlign = 'left';
                nameEl.style.color = r.active ? '#1d7a2f' : '#5c3d1e';
            }
            const subList = card.el('ListView_type_att');
            if (subList) {
                subList.innerHTML = '';
                subList.style.bottom = '14px';
                subList.style.height = '48px';
                for (const ln of r.lines) {
                    const p = document.createElement('div');
                    p.style.cssText = `font:600 16px/1.25 system-ui;color:${r.active ? '#1d7a2f' : '#4a3a2a'};padding:4px 8px`;
                    p.textContent = ln;
                    subList.appendChild(p);
                }
            }
            list.appendChild(card.root);
        }
    }
    ui.click('Image_28', () => ui.close());
}

async function openArtifactQuickPicker(onChanged) {
    // Ưu tiên API Thần Khí gốc (/api/original/artifacts) nếu có, fallback /api/state artifacts
    let origData = null;
    try {
        if (GameApi.getOriginalArtifacts) origData = await GameApi.getOriginalArtifacts();
    } catch { origData = null; }

    const ui = await openHvbvScreen('UIRule', { touchClose: true });
    ui.hide('Panel_title');
    ui.hide('Panel_explain');
    const artTitle = ui.el('Image_title');
    if (artTitle) {
        artTitle.style.backgroundImage = 'none';
        artTitle.innerHTML = '<div class="hvu hvu-text" style="inset:0;width:100%;height:100%;justify-content:center;align-items:center;font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">Chọn Thần Khí</div>';
    }
    const list = ui.el('ListView_explain');
    if (!list) return;
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '10px';
    list.style.padding = '8px 6px 16px';
    list.style.overflowY = 'auto';

    const hdr = document.createElement('div');
    hdr.style.cssText = 'text-align:center;padding:8px 12px;border-radius:10px;background:linear-gradient(90deg,#e9d3a8,#f5e6c8,#e9d3a8);color:#5a2804;font:900 22px HVBV-UTM,sans-serif;flex:0 0 auto';
    hdr.textContent = 'Chọn Thần Khí Xuất Chiến';
    list.appendChild(hdr);

    const items = origData?.artifacts
        ? origData.artifacts.map(a => ({
            key: a.id,
            isOrig: true,
            name: a.displayName || a.name,
            icon: `${ICON}Magic/magic_${a.shape || a.icon || (60000 + a.id)}.png`,
            level: a.lv,
            skillLv: a.skillLv,
            unlocked: !!a.unlocked,
            equipped: !!a.equipped,
            desc: a.skillDesc || a.description || '',
        }))
        : (state.data?.artifacts || []).map((a, idx) => ({
            key: a.code,
            isOrig: false,
            name: a.name || a.code,
            icon: `${ICON}Magic/magic_${60001 + idx}.png`,
            level: a.level,
            skillLv: a.level,
            unlocked: !!a.unlocked,
            equipped: !!a.equipped,
            desc: a.activeSkillDesc || a.description || '',
        }));

    for (const a of items) {
        const row = document.createElement('div');
        row.style.cssText = `display:flex;align-items:center;gap:12px;padding:10px 14px;border-radius:10px;`
            + `background:${a.equipped ? '#fff3c4' : '#f7efe0'};border:2px solid ${a.equipped ? '#d97706' : '#cfb898'};pointer-events:auto`;
        const iconSlot = document.createElement('div');
        iconSlot.style.cssText = 'position:relative;width:82px;height:82px;flex:0 0 82px';
        mountItem(iconSlot, itemCell({ icon: a.icon, quality: a.unlocked ? 5 : 2, lv: a.unlocked ? `Lv.${a.level}` : '', size: 82 }));
        const info = document.createElement('div');
        info.style.cssText = 'flex:1;min-width:0';
        info.innerHTML = `<div style="font:800 19px system-ui;color:#5a2804">${a.name}${a.equipped ? ' ★' : ''}</div>`
            + `<div style="font:600 15px/1.25 system-ui;color:#5c4733;margin-top:3px">${a.desc}</div>`;
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.disabled = !a.unlocked;
        btn.style.cssText = `flex:0 0 auto;padding:8px 14px;border-radius:8px;border:none;font:700 16px system-ui;cursor:${a.unlocked ? 'pointer' : 'default'};`
            + `background:${!a.unlocked ? '#9ca3af' : (a.equipped ? '#dc2626' : '#d97706')};color:#fff`;
        btn.textContent = !a.unlocked ? 'Chưa mở' : (a.equipped ? 'Tháo' : 'Trang bị');
        btn.onclick = () => withActionLock(async () => {
            try {
                if (a.isOrig) {
                    await GameApi.equipOriginalArtifact(a.equipped ? 0 : a.key);
                } else {
                    if (a.equipped) {
                        showToast('Đang trang bị Thần Khí này.');
                        ui.close();
                        return;
                    }
                    await GameApi.equipArtifact(a.key);
                }
                await refreshState();
                showToast(a.equipped ? `Đã tháo ${a.name}.` : `Đã trang bị ${a.name} ra trận!`);
                ui.close();
                if (typeof onChanged === 'function') await onChanged();
            } catch (e) {
                showToast(e.message || 'Không thể đổi Thần Khí.', true);
            }
        });
        row.append(iconSlot, info, btn);
        list.appendChild(row);
    }
}

async function openPatternPicker(selectedCode, playerLevel, onChoose) {
    const picker = await openHvbvScreen('UILineArray', { touchClose: false });
    const list = picker.el('ListView_array');
    if (!list) {
        picker.close();
        return;
    }
    picker.hide('Panel_array');
    picker.text('Text_tips', 'Chạm biểu tượng để chọn trận pháp');
    picker.text('Text_sure', 'Xác nhận');
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'row';
    list.style.flexWrap = 'nowrap';
    list.style.overflowX = 'auto';
    list.style.overflowY = 'hidden';
    list.style.gap = '10px';
    let selected = APK_PATTERNS.find(item => item.code === selectedCode) || APK_PATTERNS[0];

    const refreshSelection = () => {
        list.querySelectorAll('[data-apk-pattern]').forEach(node => {
            const active = node.dataset.apkPattern === selected.code;
            const select = node.querySelector('[data-n="Image_select"]');
            const current = node.querySelector('[data-n="Image_now_select"]');
            if (select) select.classList.toggle('hvu-hide', !active);
            if (current) current.classList.toggle('hvu-hide', !active);
        });
    };

    APK_PATTERNS.forEach(item => {
        const row = picker.clone('Panel_array');
        if (!row) return;
        row.root.classList.remove('hvu-hide');
        row.root.classList.add('hvu-clickable');
        row.root.dataset.apkPattern = item.code;
        row.root.style.cssText = 'position:relative;left:auto;right:auto;top:auto;bottom:auto;flex:0 0 110px;width:110px;height:188px;cursor:pointer;pointer-events:auto';
        setBg(row.el('Image_array_show'), uiTex(`ui_linearray_${item.icon}.png`));
        setBg(row.el('Image_array_bg'), uiTex(`ui_linearray_${item.background}.png`));
        row.text('Text_line_name', item.displayName);
        row.show('Image_select', item.code === selected.code);
        row.show('Image_now_select', item.code === selected.code);
        row.show('Image_lock', playerLevel < item.needLevel);
        row.text('Text_lock', item.needLevel > 0 ? `Mở ở cấp ${item.needLevel}` : '');
        row.root.onclick = () => {
            if (playerLevel < item.needLevel) {
                showToast(`Trận pháp ${item.displayName} mở ở cấp ${item.needLevel}.`, true);
                return;
            }
            selected = item;
            refreshSelection();
        };
        list.appendChild(row.root);
    });

    picker.click('Button_Sure', () => {
        if (playerLevel < selected.needLevel) {
            showToast(`Trận pháp ${selected.displayName} mở ở cấp ${selected.needLevel}.`, true);
            return;
        }
        picker.close();
        onChoose(selected);
    });
    picker.click('Panel_touch', () => picker.close());
}

/**
 * Mở Bày trận chuẩn APK (dùng chung cho Anh Hùng, Đi Ải & các chế độ theo lineup_pb.LINEUPTYPE).
 * guests: tướng thuê / mượn có id âm. hpOf(id): % HP đang mang trong chặng (0 là đã gục, không xếp được). canUse(hero): lọc tướng của mình.
 * @param {{lineupType?:number, onSaved?:Function, onBattle?:Function, titleOverride?:string, saveFn?:Function, initialSlots?:Array,
 *          initialPattern?:string, initialRelief?:number, guests?:Array, hpOf?:(id:number)=>number, canUse?:(hero:object)=>boolean}} opts
 */
export async function openLine(opts = {}) {
    const lineupType = Number(opts.lineupType || 1);
    const [collection, savedFormation, initialSupportOv, initialDuelOv, initialArtifactsOv, initialVehicleOv, itemHeroLayout] = await Promise.all([
        GameApi.getOriginalHeroCollection(),
        GameApi.getOriginalHeroFormation(lineupType),
        GameApi.getOriginalSupport().catch(() => null),
        GameApi.getOriginalDuelDisk().catch(() => null),
        GameApi.getOriginalArtifacts ? GameApi.getOriginalArtifacts().catch(() => null) : Promise.resolve(null),
        GameApi.getOriginalSupportVehicle ? GameApi.getOriginalSupportVehicle().catch(() => null) : Promise.resolve(null),
        loadLayout('ItemHero').catch(() => null),
    ]);
    const playerLevel = Number(savedFormation?.playerLevel || state.data?.profile?.playerLevel || 1);

    const ownedHeroes = (collection.heroes || [])
        .filter(entry => entry.owned && entry.source?.playable === true)
        .flatMap(entry => (entry.instances || []).map(instance => {
            const stars = Number(instance.stars || entry.source.initialStar || 1);
            const level = Number(instance.level || 1);
            const quality = Number(entry.source.quality || 12);
            const estPower = Number(instance.combatPower || instance.fightValue || 0)
                || Math.round(quality * 140 + stars * 850 + level * 45);
            return {
                ...entry.source,
                id: Number(instance.instanceId ?? instance.id),
                originalHeroId: Number(entry.originalHeroId),
                displayName: entry.source.originalName || entry.source.name || `#${entry.originalHeroId}`,
                modelId: instance.selectedModelId || entry.source.modelId,
                stars,
                level,
                quality,
                race: Number(entry.source.race || 0),
                combatPower: estPower,
            };
        }))
        .filter(hero => Number.isSafeInteger(hero.id) && hero.id > 0);
    if (opts.canUse) ownedHeroes.splice(0, ownedHeroes.length, ...ownedHeroes.filter(opts.canUse));
    // Tướng mượn / thuê (id âm): chỉ lưu qua saveFn của chế độ
    ownedHeroes.unshift(...(opts.guests || (opts.leaseHero ? [opts.leaseHero] : [])));
    const isDead = (id) => Boolean(opts.hpOf) && opts.hpOf(id) <= 0;

    if (!ownedHeroes.length) {
        showToast('Chưa có tướng gốc sở hữu. Hãy vào Triệu Hồi để nhận tướng đầu tiên!', true);
        return null;
    }

    const ui = await openHvbvScreen('UILine', { touchClose: false });
    let pattern = APK_PATTERNS.find(p => p.code === (opts.initialPattern || savedFormation?.pattern)) || APK_PATTERNS[0];
    if (playerLevel < pattern.needLevel) pattern = APK_PATTERNS[0];

    const ownedIdSet = new Set(ownedHeroes.map(h => h.id));
    const slots = [null, null, null, null, null];
    const seen = new Set();
    const srcSlots = Array.isArray(opts.initialSlots)
        ? opts.initialSlots.map((id, idx) => ({ slotIndex: idx, originalHeroInstanceId: id }))
        : (savedFormation?.slots || []);
    srcSlots.forEach(s => {
        const id = Number(s.originalHeroInstanceId);
        if (s.slotIndex >= 0 && s.slotIndex < 5 && ownedIdSet.has(id) && !seen.has(id) && !isDead(id)) {
            slots[s.slotIndex] = id;
            seen.add(id);
        }
    });
    if (!slots.some(Boolean)) {
        const tutorialHero = ownedHeroes.find(hero => hero.originalHeroId === 12516 && !isDead(hero.id)) || ownedHeroes.find(hero => !isDead(hero.id));
        if (tutorialHero) slots[2] = tutorialHero.id;
    }
    const savedReliefId = Number((opts.initialSlots ? opts.initialRelief : savedFormation?.reliefOriginalHeroInstanceId) || 0);
    let reliefHeroId = (savedReliefId && ownedIdSet.has(savedReliefId) && !slots.includes(savedReliefId) && !isDead(savedReliefId)) ? savedReliefId : null;
    let latestVehicleOv = initialVehicleOv;
    // Viện Quân (UILine.lua:2684-2737): mở rồi thì xếp tướng thứ 6; đủ cấp 90 mà chưa mở thì hiện xe bóng đen để làm nhiệm vụ; chưa đủ cấp thì ẩn cả cụm.
    // Chế độ Toàn Dân (opts.reliefOpen) luôn mở.
    let reliefOpen = opts.reliefOpen || (initialVehicleOv ? initialVehicleOv.reliefUnlocked : savedReliefId !== 0);
    const reliefTasksOn = !reliefOpen && initialVehicleOv?.playerLevel >= initialVehicleOv?.reliefNeedLevel;
    if (!reliefOpen) reliefHeroId = null;
    let reliefTasks = null; // trạng thái 4 nhiệm vụ mở khóa
    const VEHICLE_FX_DIR = '/classic-game/res/uieffect/';
    const getCurSig = () => `${pattern.code}|${slots.join(',')}|R:${reliefHeroId || ''}`;
    const initialSignature = getCurSig();

    let filter = null;
    // Ô 0..4 là đội chính, RELIEF_SLOT là tướng trợ chiến trên Chiến Xa (lineup.relieferid, Panel_help_me_hero.index = 0 trong UILine.lua)
    const RELIEF_SLOT = 5;
    const heroAt = (i) => (i === RELIEF_SLOT ? reliefHeroId : slots[i]);
    const setHeroAt = (i, id) => { if (i === RELIEF_SLOT) reliefHeroId = id || null; else slots[i] = id || null; };
    const swapSlots = (a, b) => { const tmp = heroAt(a); setHeroAt(a, heroAt(b)); setHeroAt(b, tmp); };
    let selectedSlotForSwap = null;
    const byId = (id) => ownedHeroes.find(h => h.id === id);

    // Chỉ ẩn các node trong trận đánh hoặc phe địch; GIỮ Panel_message, Panel_my_support_duel (Support + Duel Disk), Panel_artifact_my, cụm Chiến Xa & Viện Quân (Panel_help_me_*, Button_help_tips, Panel_help_activie)!
    ['Panel_enemy_support_duel', 'Panel_dueldisk', 'Panel_duelcard', 'Panel_fight_btn', 'Panel_sort',
        'Panel_change', 'Panel_skill_show', 'Panel_artifact_enemies', 'Panel_artifact_my_pets', 'Panel_artifact_enemies_pets',
        'Panel_help_other_effect', 'Panel_help_other_hero',
        'Image_three_way', 'Image_round', 'Image_vs', 'Image_foeline', 'Image_player_bg_2',
        'Panel_wave_times', 'Panel_adv_reward', 'Panel_reward_tips', 'Panel_adv_buff', 'Panel_hero_item', 'Image_fight_num',
        'Panel_show', 'Button_update', 'Button_update_2', 'Button_ff']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    for (let k = 10; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));

    // ---- 1. Thanh trên Panel_message: Lực chiến đội hình + Kích hệ Faction Aura (ẩn Image_center_formation tránh trùng nút Button_formation)
    const msgBar = ui.el('Panel_message');
    if (msgBar) {
        ui.show(msgBar);
        msgBar.style.bottom = '1204px';
        msgBar.style.zIndex = '28';
        msgBar.style.pointerEvents = 'auto';
        const myLine = msgBar.querySelector('[data-n="Image_myline"]');
        if (myLine) {
            myLine.style.left = '16px';
            myLine.style.pointerEvents = 'auto';
            myLine.style.cursor = 'pointer';
            myLine.title = 'Xem chi tiết Khắc Chế & Kích Hệ đội hình';
            myLine.onclick = (ev) => {
                ev.stopPropagation();
                const team = slots.filter(Boolean).map(byId).filter(Boolean);
                openRestraintPopup(team);
            };
        }
        const centerForm = msgBar.querySelector('[data-n="Image_center_formation"]');
        if (centerForm) ui.hide(centerForm);
        const myName = msgBar.querySelector('[data-n="Text_myname"]');
        if (myName) {
            myName.textContent = opts.titleOverride || state.data?.profile?.username || 'Đội hình';
            myName.style.display = 'block';
            myName.style.left = '0px';
            myName.style.width = '210px';
            myName.style.maxWidth = '210px';
            myName.style.whiteSpace = 'nowrap';
            myName.style.overflow = 'hidden';
            myName.style.textOverflow = 'ellipsis';
        }
        const myPwr = msgBar.querySelector('[data-n="Text_fight_num"]');
        if (myPwr) {
            myPwr.style.left = '136px';
        }
    }

    // ---- 2. Cụm Tiếp Ứng + Duel Disk chuẩn 100% UILine.csb (up_action frame 21: pos=[3.1, 532.8], ngay trên Panel_line phía trái)
    let latestSupportOv = initialSupportOv;
    let latestDuelOv = initialDuelOv;
    const mySupportDuel = ui.el('Panel_my_support_duel');
    if (mySupportDuel) {
        ui.show(mySupportDuel);
        mySupportDuel.style.left = '3.1px';
        mySupportDuel.style.bottom = '532.8px';
        mySupportDuel.style.width = '347px';
        mySupportDuel.style.height = '113px';
        mySupportDuel.style.zIndex = '30';
        mySupportDuel.style.pointerEvents = 'none';
        mySupportDuel.style.overflow = 'visible';

        // 2a. Tiếp Ứng (Panel_support — UILine.lua:1883-1931)
        const supPanel = mySupportDuel.querySelector('[data-n="Panel_support"]');
        const bgImg = mySupportDuel.querySelector('[data-n="Image_support_bg"]');
        const headImg = mySupportDuel.querySelector('[data-n="Image_support_head"]');
        const changeBtn = mySupportDuel.querySelector('[data-n="Button_support_change"]');
        const supText = mySupportDuel.querySelector('[data-n="Text_support"]');

        if (supPanel) {
            ui.show(supPanel);
            supPanel.style.opacity = '1'; // CSB Panel có a=0 cho nền trong suốt, khôi phục opacity hiển thị node con
            supPanel.style.overflow = 'visible';
            supPanel.style.pointerEvents = 'auto';
            supPanel.style.cursor = 'pointer';
            supPanel.title = 'Chạm để chọn hoặc đổi Tiếp Ứng xuất chiến';
        }
        if (bgImg) {
            ui.show(bgImg);
            bgImg.style.zIndex = '1';
        }
        if (headImg) headImg.style.zIndex = '2';
        if (changeBtn) changeBtn.style.zIndex = '3';
        if (supText) {
            supText.textContent = 'Đổi tiếp ứng';
            supText.style.left = '-27px';
            supText.style.width = '140px';
            supText.style.justifyContent = 'center';
            supText.style.textAlign = 'center';
            supText.style.whiteSpace = 'nowrap';
            supText.style.zIndex = '4';
        }

        const syncSupportWidget = (ov) => {
            if (ov) latestSupportOv = ov;
            const dep = (ov?.heartens || []).find(h => h.deployed);
            // UILine.lua:1894-1905: có Tiếp Ứng → hiện Image_support_head (giữ đúng tọa độ/tỉ lệ 0.76 CSB), ẩn Button_support_change & Text_support
            if (headImg) {
                if (dep) {
                    setBg(headImg, `${ICON}Support/support_line_${dep.icon}.png`);
                    ui.show(headImg);
                } else {
                    ui.hide(headImg);
                }
            }
            if (changeBtn) ui.show(changeBtn, !dep);
            if (supText) ui.show(supText, !dep);
            if (supPanel) {
                supPanel.title = dep ? `Tiếp ứng: ${dep.name} (Chạm để đổi)` : 'Chưa chọn Tiếp Ứng (Chạm để chọn)';
            }
        };
        syncSupportWidget(latestSupportOv);
        const triggerSupportPopup = (ev) => {
            if (ev) ev.stopPropagation();
            if (!slots.some(Boolean)) {
                showToast('Cần xếp ít nhất 1 tướng vào đội hình trước khi chọn Tiếp Ứng.', true);
                return;
            }
            withActionLock(() => openSupportLinePopup({ initialOverview: latestSupportOv, onChanged: syncSupportWidget }));
        };
        if (supPanel) supPanel.onclick = triggerSupportPopup;
        if (changeBtn) changeBtn.onclick = triggerSupportPopup;

        // 2b. Duel Disk 4 ô kỹ năng (Panel_my_duel — UILine.lua:2061-2257, giữ nguyên tọa độ CSB gốc)
        const myDuel = mySupportDuel.querySelector('[data-n="Panel_my_duel"]');
        if (myDuel) {
            ui.show(myDuel);
            myDuel.style.overflow = 'visible';
            myDuel.style.pointerEvents = 'auto';
            myDuel.style.cursor = 'pointer';
            myDuel.title = 'Chạm để chọn và sắp xếp thứ tự kỹ năng Duel Disk';
            const barBg = myDuel.querySelector(':scope > [data-n="Image_duel_bg"]');
            if (barBg) ui.hide(barBg); // UILine.json: Image_duel_bg (ui_line_15.png) có v=false trong CSB gốc

            const syncDuelBar = (dd) => {
                if (dd) latestDuelOv = dd;
                const holes = dd?.holes || [];
                for (let idx = 1; idx <= 4; idx++) {
                    const slot = myDuel.querySelector(`[data-n="Panel_duel_${idx}"]`);
                    if (!slot) continue;
                    const hole = holes.find(h => Number(h.hole) === idx);
                    const unlocked = !!hole?.unlocked;
                    const card = unlocked ? (hole?.card || null) : null;
                    const bgEl = slot.querySelector(':scope > [data-n="Image_duel_bg"]');
                    const skillEl = slot.querySelector('[data-n="Image_duel_skill"]');
                    const blackEl = slot.querySelector('[data-n="Image_black"]');
                    const lockEl = slot.querySelector('[data-n="Image_lock"]');
                    const lastNum = slot.querySelector('[data-n="Text_last_num"]');
                    const classImg = slot.querySelector('[data-n="Image_class"]');
                    const classNum = slot.querySelector('[data-n="Text_class_num"]');

                    if (lastNum) {
                        lastNum.textContent = '';
                        ui.hide(lastNum);
                    }
                    // UILine.json: Image_black chính là biểu tượng ổ khóa common_194.png ở tâm (55,55); Image_lock ẩn để không bị 2 ổ khóa lệch
                    if (lockEl) ui.hide(lockEl);
                    if (blackEl) {
                        blackEl.style.zIndex = '4';
                        ui.show(blackEl, !unlocked);
                    }
                    // UILine.lua:2226 & 2234: trống/khóa dùng quality_bg_0.png, có thẻ dùng quality_bg_<TAB_Skill.Quality>.png
                    if (bgEl) {
                        bgEl.style.zIndex = '1';
                        const sq = card ? Math.max(1, Math.min(5, Number(card.quality) || 2)) : 0;
                        setBg(bgEl, uiTex(`quality_bg_${sq}.png`));
                        [...bgEl.children].forEach(c => ui.show(c, !card));
                    }
                    // UILine.lua:2231: hiển thị icon KỸ NĂNG skill_<Icon>.png (không dùng Item/item_*)
                    if (skillEl) {
                        skillEl.style.zIndex = '2';
                        if (card?.skillIcon) {
                            setBg(skillEl, skillUrl(card.skillIcon));
                            skillEl.style.backgroundSize = '100% 100%';
                            ui.show(skillEl);
                        } else if (card?.icon) {
                            setBg(skillEl, `${ICON}UIDuelCard/duelcard_role_${card.icon}.png`);
                            skillEl.style.backgroundSize = 'cover';
                            skillEl.style.backgroundPosition = 'center';
                            ui.show(skillEl);
                        } else {
                            ui.hide(skillEl);
                        }
                    }
                    // UILine.lua:2232-2233: Image_class + Text_class_num = cấp kỹ năng (TAB_Skill.Level)
                    if (classImg) {
                        classImg.style.zIndex = '5';
                        ui.show(classImg, !!card);
                    }
                    if (classNum) classNum.textContent = String(card?.skillLevel || 1);
                }
            };
            syncDuelBar(latestDuelOv);
            myDuel.onclick = (ev) => {
                ev.stopPropagation();
                if (!slots.some(Boolean)) {
                    showToast('Cần xếp ít nhất 1 tướng vào đội hình trước khi chỉnh Duel Disk.', true);
                    return;
                }
                withActionLock(() => openDuelCardSkillOrderPopup(syncDuelBar, { fromLine: true, initialOverview: latestDuelOv }));
            };
        }
    }

    // ---- 3. Cụm Thần Khí (Panel_artifact_my) — UILine.lua:2728: x gốc 38.7 + rộng Panel_help_me_hero 90 + 50
    const artPanel = ui.el('Panel_artifact_my');
    if (artPanel) {
        ui.show(artPanel);
        artPanel.style.left = '178.7px';
        artPanel.style.zIndex = '25';
        artPanel.style.pointerEvents = 'auto';
        artPanel.style.cursor = 'pointer';
        const barEl = artPanel.querySelector('[data-n="LoadingBar_artifact"]');
        const barBg = artPanel.querySelector('[data-n="Image_9"]');
        if (barEl) ui.hide(barEl);
        if (barBg) ui.hide(barBg);

        const syncArtifactWidget = async (prefetched = null) => {
            let eq = null;
            try {
                const orig = prefetched || (GameApi.getOriginalArtifacts ? await GameApi.getOriginalArtifacts() : null);
                const found = (orig?.artifacts || []).find(a => a.equipped);
                if (found) eq = { name: found.displayName || found.name, icon: `${ICON}Magic/magic_${found.shape || found.icon || (60000 + found.id)}.png` };
            } catch { /* fallback */ }
            if (!eq) {
                const list = state.data?.artifacts || [];
                const idx = list.findIndex(a => a.equipped);
                if (idx >= 0) eq = { name: list[idx].name || list[idx].code, icon: `${ICON}Magic/magic_${60001 + idx}.png` };
            }
            const fxSlot = artPanel.querySelector('[data-n="Panel_artifact_effect"]');
            const addIcon = artPanel.querySelector('[data-n="Image_add_artfact"]');
            const lbl = artPanel.querySelector('[data-n="Text_artifact_change"]');
            if (fxSlot) {
                fxSlot.innerHTML = '';
                if (eq) {
                    const img = document.createElement('div');
                    img.style.cssText = `position:absolute;inset:8px;background:url('${eq.icon}') center/contain no-repeat;filter:drop-shadow(0 2px 6px rgba(0,0,0,.6))`;
                    fxSlot.appendChild(img);
                }
            }
            // UILine.lua:1997-2002: đã trang bị Thần Khí → ẩn dấu + & nhãn "Đổi Thần Khí"; chưa có → hiện
            if (addIcon) ui.show(addIcon, !eq);
            if (lbl) {
                lbl.textContent = 'Đổi Thần Khí';
                lbl.style.left = '-20px';
                lbl.style.width = '140px';
                lbl.style.justifyContent = 'center';
                lbl.style.textAlign = 'center';
                lbl.style.whiteSpace = 'nowrap';
                ui.show(lbl, !eq);
            }
            artPanel.title = eq ? `Thần Khí: ${eq.name} (Chạm để đổi)` : 'Chưa chọn Thần Khí (Chạm để chọn)';
        };
        syncArtifactWidget(initialArtifactsOv);
        artPanel.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(() => openArtifactQuickPicker(() => syncArtifactWidget()));
        };
    }

    // ---- 4. Panel đáy chọn tướng + nút hành động + nút Trận Pháp chuẩn CSB gốc
    const line = ui.el('Panel_line');
    if (line) {
        line.style.bottom = '0px';
        line.style.opacity = '1';
        const innerBox = line.querySelector('[data-n="Image_6"]');
        if (innerBox) {
            innerBox.style.left = '34px';
            innerBox.style.width = '652px';
            innerBox.style.bottom = '232px';
            innerBox.style.height = '224px';
        }
        const backBtn = line.querySelector('[data-n="Button_back"]');
        if (backBtn) {
            backBtn.style.bottom = '136px';
            backBtn.style.left = '26px';
        }
        const challEl = line.querySelector('[data-n="Button_challenge"]');
        if (challEl) challEl.style.bottom = '136px';
        const battleEl = line.querySelector('[data-n="Button_battle"]');
        if (battleEl) battleEl.style.bottom = '139px';
        const des10 = line.querySelector('[data-n="Text_des10"]');
        if (des10) {
            des10.style.left = '42px';
            des10.style.bottom = '207px';
            des10.style.width = '636px';
            des10.style.height = '22px';
            des10.style.justifyContent = 'center';
            des10.style.fontSize = '15px';
            des10.style.color = '#5c3310';
            des10.style.textShadow = 'none';
            des10.style.zIndex = '24';
        }
    }
    ui.show('Button_type_7');
    ui.text('Text_challenge', typeof opts.onBattle === 'function' ? 'Khiêu chiến' : 'Lưu');
    ui.text('Text_battle', 'Tự xếp');
    // Giữ Button_formation ở đúng vị trí CSB gốc trong Panel_heros (pos=[650,946] + Panel_heros y=148 → góc trên-phải)
    const formBtn = ui.el('Button_formation');
    if (formBtn) {
        ui.show(formBtn);
        formBtn.style.zIndex = '25';
        formBtn.style.pointerEvents = 'auto';
        const fTxt = formBtn.querySelector('[data-n="Text_formation"]');
        if (fTxt) {
            fTxt.style.left = '-24px';
            fTxt.style.width = '134px';
            fTxt.style.justifyContent = 'center';
            fTxt.style.textAlign = 'center';
            fTxt.style.whiteSpace = 'nowrap';
        }
    }
    ui.show('Button_challenge');
    ui.show('Button_battle');
    ui.all('Button_back').forEach(b => ui.click(b, async () => {
        if (getCurSig() !== initialSignature) {
            const ok = await openComicConfirmModal({
                title: 'Rời khỏi Bày Trận',
                desc: 'Đội hình đã thay đổi nhưng chưa lưu. Bạn có muốn thoát mà không lưu?',
                confirmLabel: 'Thoát',
                cancelLabel: 'Ở lại',
            });
            if (!ok) return;
        }
        close();
    }));

    // ---- 5. Sân 9 ô chuẩn up_action frame 21 (Panel_heros pos=[0, 148], 3 làn y=[712.5, 610.7, 509])
    const field = ui.el('Panel_heros');
    if (field) {
        field.style.left = '0px';
        field.style.bottom = '148px';
        field.style.translate = '';
    }
    for (let c = 0; c < 9; c++) {
        const laneY = LINE_DISC_Y[c % 3];
        ui.all(`Image_hero_line_${c + 1}`).forEach(e => {
            e.style.bottom = `${laneY - 20}px`;
        });
    }
    let stage = null;
    if (field && typeof spine !== 'undefined') {
        const canvas = document.createElement('canvas');
        const dpr = Math.min(2, window.devicePixelRatio || 1);
        canvas.width = Math.round(W * dpr * 0.75);
        canvas.height = Math.round(H * dpr * 0.75);
        canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
        const anchor = ui.el('Panel_down_effect_layer');
        field.insertBefore(canvas, anchor ? anchor.nextSibling : null);
        try { stage = new SpineStage(canvas); } catch { stage = null; }
    }

    // ---- 5b. Cụm Chiến Xa & tướng trợ chiến (UILine.lua:2504-2737) 
    // x và tỉ lệ theo UILine.csb; y nâng thêm 64 so với CSB (817.6 / 852.4) để xe không che hàng tướng trên cùng (chủ dự án yêu cầu 2026-12-22)
    const VEH_X = 75.5;
    const VEH_Y = 881.6;
    const RELIEF_X = 75;
    const RELIEF_Y = 916.4;
    const VEH_SCALE = 1.2 * 0.29; // Panel_help_me_effect scale 1.2 × effect 0.29
    const VEH_LIGHT_SCALE = 1.2 * 0.5; // hiệu ứng "light" khi chưa có tướng trợ chiến
    const helpHeroPanel = ui.el('Panel_help_me_hero');
    const helpTipsBtn = ui.el('Button_help_tips');
    let vehicleActors = [];
    const helpActivePanel = ui.el('Panel_help_activie');
    if (helpActivePanel) Object.assign(helpActivePanel.style, { bottom: `${835.5 + 64}px`, zIndex: '27', pointerEvents: 'none' }); // nâng 64 cùng cụm xe
    if (helpHeroPanel) {
        ui.show(helpHeroPanel, reliefOpen || reliefTasksOn);
        helpHeroPanel.style.bottom = `${RELIEF_Y}px`;
        helpHeroPanel.style.zIndex = '26';
        helpHeroPanel.style.pointerEvents = 'auto';
        helpHeroPanel.style.cursor = 'pointer';
        helpHeroPanel.style.borderRadius = '12px';
    }
    if (helpTipsBtn) {
        // Dời sang phải đầu Viện Quân vì cụm xe đã nâng lên
        helpTipsBtn.style.left = '126px';
        helpTipsBtn.style.bottom = '1000px';
        helpTipsBtn.style.zIndex = '29';
        helpTipsBtn.style.pointerEvents = 'auto';
        helpTipsBtn.title = 'Cường hóa / Cải tạo Chiến Xa';
        helpTipsBtn.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(() => openSupportVehicleModal((ov) => {
                if (ov) latestVehicleOv = ov;
                previewPowerCache.clear(); // cường hóa Chiến Xa đổi HP/Công toàn đội
                draw();
            }));
        };
    }
    /** Nút Chiến Xa chỉ có khi đã mở; chữ "Viện quân" và chấm đỏ chỉ có khi còn nhiệm vụ. */
    const drawReliefState = () => {
        if (helpTipsBtn) ui.show(helpTipsBtn, Boolean(latestVehicleOv?.reliefUnlocked));
        if (helpActivePanel) ui.show(helpActivePanel, !reliefOpen && reliefTasksOn);
        addDot(helpHeroPanel, !reliefOpen && reliefTasks?.tasks.some(t => t.claimable), 0, 0);
    };
    const openReliefTasks = () => withActionLock(async () => {
        try {
            reliefTasks = await GameApi.getReliefUnlock();
            await openHelpTask({
                state: reliefTasks,
                target: helpHeroPanel,
                onLeave: close,
                onChanged: (s) => { reliefTasks = s; drawReliefState(); },
                onOpened: async () => {
                    reliefOpen = true;
                    latestVehicleOv = await GameApi.getOriginalSupportVehicle().catch(() => latestVehicleOv);
                    if (!ui.overlay.isConnected) return;
                    drawReliefState();
                    draw();
                },
            });
        } catch (e) {
            showToast(e.message || 'Không mở được nhiệm vụ Viện Quân', true);
        }
    });
    if (reliefTasksOn) {
        GameApi.getReliefUnlock().then((s) => { reliefTasks = s; drawReliefState(); }).catch(() => null);
    }
    drawReliefState();
    const bobStart = performance.now();
    const bobVehicle = () => {
        if (!stage || !stage.running) return;
        const dy = bobOffset((performance.now() - bobStart) / 1000);
        vehicleActors.forEach(({ actor, y }) => { actor.y = y + dy; });
        requestAnimationFrame(bobVehicle);
    };

    let lastTapSlot = null;
    let lastTapTime = 0;
    let dragFromSlot = null;
    let dragMoved = false;
    let dragStartPt = null;

    const findSlotAtPoint = (clientX, clientY) => {
        for (let c = 0; c < 9; c++) {
            const idx = pattern.activeCells.indexOf(c);
            if (idx < 0) continue;
            const r = taps[c].getBoundingClientRect();
            if (clientX >= r.left && clientX <= r.right && clientY >= r.top && clientY <= r.bottom) {
                return idx;
            }
        }
        const hr = reliefOpen && helpHeroPanel?.getBoundingClientRect();
        if (hr && clientX >= hr.left && clientX <= hr.right && clientY >= hr.top && clientY <= hr.bottom) return RELIEF_SLOT;
        return -1;
    };

    /** Kéo-thả, chạm đổi chỗ và rút tướng — dùng chung cho 5 ô chính và ô trợ chiến (touchHeroPanels + checkIsChange). */
    function bindSlotGestures(node, slotOf) {
        node.style.touchAction = 'none';
        node.onpointerdown = (ev) => {
            const i = slotOf();
            if (i < 0 || !heroAt(i)) return;
            dragFromSlot = i;
            dragMoved = false;
            dragStartPt = { x: ev.clientX, y: ev.clientY };
            // Giữ sự kiện về ô bắt đầu kéo để thả ở đâu cũng kết thúc được thao tác
            try { node.setPointerCapture(ev.pointerId); } catch { /* trình duyệt cũ */ }
        };
        node.onpointermove = (ev) => {
            if (dragFromSlot == null || !dragStartPt) return;
            if (Math.hypot(ev.clientX - dragStartPt.x, ev.clientY - dragStartPt.y) > 16) dragMoved = true;
        };
        const endDrag = () => { dragFromSlot = null; dragStartPt = null; };
        node.onpointercancel = () => { endDrag(); dragMoved = false; };
        node.onpointerup = (ev) => {
            if (dragFromSlot != null && dragMoved) {
                const target = findSlotAtPoint(ev.clientX, ev.clientY);
                if (target >= 0 && target !== dragFromSlot) {
                    swapSlots(dragFromSlot, target);
                    selectedSlotForSwap = null;
                    draw();
                }
                ev.stopPropagation();
            }
            endDrag();
        };
        node.onclick = (ev) => {
            ev.stopPropagation();
            if (dragMoved) { dragMoved = false; return; } // click sinh ra sau khi kéo
            const i = slotOf();
            if (i < 0) return;
            if (i === RELIEF_SLOT && !reliefOpen) { openReliefTasks(); return; }
            const now = Date.now();
            if (lastTapSlot === i && (now - lastTapTime) < 420 && heroAt(i)) {
                setHeroAt(i, null);
                selectedSlotForSwap = null;
                lastTapSlot = null;
                draw();
                return;
            }
            lastTapSlot = i;
            lastTapTime = now;
            if (selectedSlotForSwap != null && selectedSlotForSwap !== i) {
                swapSlots(selectedSlotForSwap, i);
                selectedSlotForSwap = null;
            } else if (selectedSlotForSwap === i) {
                setHeroAt(i, null);
                selectedSlotForSwap = null;
            } else if (heroAt(i)) {
                selectedSlotForSwap = i;
            } else if (i === RELIEF_SLOT) {
                selectedSlotForSwap = i;
                showToast('Nhấp AVA anh hùng để bày trận'); // TAB_Describe[2431]
            }
            draw();
        };
    }
    if (helpHeroPanel) bindSlotGestures(helpHeroPanel, () => RELIEF_SLOT);

    const taps = CELL_FEET.map(([x, y], cell) => {
        const t = document.createElement('div');
        t.className = 'hvu';
        t.style.cssText = `left:${x - 55}px;bottom:${y - 20}px;width:110px;height:180px;pointer-events:auto;cursor:pointer;border-radius:12px`;
        bindSlotGestures(t, () => pattern.activeCells.indexOf(cell));
        if (field) field.appendChild(t);
        return t;
    });

    // (Không chèn thanh pill đen tự chế ở bottom:528px vì đó chính là vị trí của Panel_my_support_duel chuẩn APK!)

    // Lực chiến xem trước từ BE — key = trận hình|danh sách ô|tướng trợ chiến
    const previewPowerCache = new Map();
    let powerTimer = null;
    let powerWanted = '';
    function schedulePowerPreview(key, powerEl) {
        powerWanted = key;
        if (previewPowerCache.has(key)) return;
        clearTimeout(powerTimer);
        powerTimer = setTimeout(async () => {
            const [code, ids, relief] = key.split('|');
            const slotIds = ids.split(',').map(v => Number(v) || null);
            if (!slotIds.some(Boolean)) { previewPowerCache.set(key, 0); return; }
            try {
                const res = await GameApi.previewOriginalFormationPower({
                    pattern: code,
                    slots: slotIds.map((id, slotIndex) => ({ slotIndex, originalHeroInstanceId: id })),
                    reliefOriginalHeroInstanceId: Number(relief) || null,
                });
                previewPowerCache.set(key, Number(res?.totalPower || 0));
                for (const sp of (res?.slots || [])) {
                    const h = byId(Number(sp.originalHeroInstanceId));
                    if (h && Number(sp.combatPower) > 0) h.combatPower = Number(sp.combatPower);
                }
                const reliefHero = byId(Number(relief));
                if (reliefHero && Number(res?.reliefCombatPower) > 0) reliefHero.combatPower = Number(res.reliefCombatPower);
                if (powerWanted === key && powerEl.isConnected) powerEl.textContent = fmt(previewPowerCache.get(key));
            } catch { /* giữ số cũ nếu BE lỗi */ }
        }, 150);
    }

    let drawn = '';
    async function drawField() {
        const vehModelId = Number(latestVehicleOv?.currentModelId || 160);
        const key = `${pattern.code}|${slots.join(',')}|R:${reliefHeroId || ''}|V:${reliefOpen ? vehModelId : reliefTasksOn ? 'khóa' : ''}`;
        if (!stage || key === drawn) return;
        drawn = key;
        stage.actors.forEach(a => { a.done = true; });
        vehicleActors = [];
        const tasks = slots.map(async (id, i) => {
            const h = id && byId(id);
            if (!h) return;
            try {
                const data = await stage.loadData(`sanim_${h.modelId}`);
                if (drawn !== key) return;
                const [x, y] = CELL_FEET[pattern.activeCells[i]];
                const actor = stage.addActor(data, x, y, false);
                if (data.findAnimation('holdon')) actor.st.setAnimation(0, 'holdon', true);
            } catch { /* thiếu mẫu Spine */ }
        });
        // Chiến Xa (uieffect_<ModelID>) + tướng trợ chiến đứng trên; trống thì phát thêm "light"
        if (!reliefOpen && reliefTasksOn) tasks.push((async () => { // chưa mở: xe và người bóng đen
            try {
                const [vData, sData] = await Promise.all([stage.loadData('uieffect_160', VEHICLE_FX_DIR), stage.loadData('sanim_100000')]);
                if (drawn !== key) return;
                const car = stage.addEffect(vData, 'black', VEH_X, VEH_Y, { scale: VEH_SCALE, loop: true, hold: true, z: -2 });
                const man = stage.addEffect(sData, 'holdon', RELIEF_X, RELIEF_Y, { scale: 0.3, loop: true, hold: true, z: -1 });
                if (car) vehicleActors.push({ actor: car, y: VEH_Y });
                if (man) vehicleActors.push({ actor: man, y: RELIEF_Y });
            } catch { /* thiếu Spine Chiến Xa */ }
        })());
        if (reliefOpen) tasks.push((async () => {
            try {
                const vData = await stage.loadData(`uieffect_${vehModelId}`, VEHICLE_FX_DIR);
                if (drawn !== key) return;
                const vFx = stage.addEffect(vData, 'holdon', VEH_X, VEH_Y, { scale: VEH_SCALE, loop: true, hold: true, z: -2 });
                if (vFx) vehicleActors.push({ actor: vFx, y: VEH_Y });
                if (!reliefHeroId && vData.findAnimation('light')) {
                    const light = stage.addEffect(vData, 'light', VEH_X, VEH_Y, { scale: VEH_LIGHT_SCALE, loop: true, hold: true, z: -2 });
                    if (light) vehicleActors.push({ actor: light, y: VEH_Y });
                }
            } catch { /* thiếu Spine Chiến Xa */ }
            const rh = reliefHeroId && byId(reliefHeroId);
            if (!rh) return;
            try {
                const rData = await stage.loadData(`sanim_${rh.modelId}`);
                if (drawn !== key) return;
                const rActor = stage.addActor(rData, RELIEF_X, RELIEF_Y, false);
                rActor.z = -1; // trên Chiến Xa (hiệu ứng z < 0), dưới 5 tướng trên sân
                // Tướng SpecialCase có dáng đứng riêng trên Chiến Xa (Hero.lua:574 helperholdon)
                const pose = ['helper_holdon', 'holdon'].find(n => rData.findAnimation(n));
                if (pose) rActor.st.setAnimation(0, pose, true);
                vehicleActors.push({ actor: rActor, y: RELIEF_Y });
            } catch { /* thiếu mẫu Spine tướng trợ chiến */ }
        })());
        await Promise.all(tasks);
    }

    function draw() {
        for (let c = 0; c < 9; c++) {
            const on = pattern.activeCells.includes(c);
            const i = pattern.activeCells.indexOf(c);
            const heroOnSlot = i >= 0 && slots[i] ? byId(slots[i]) : null;
            ui.all(`Image_hero_line_${c + 1}`).forEach(e => {
                ui.show(e, on);
                e.style.filter = !on ? 'grayscale(1)' : (heroOnSlot ? 'drop-shadow(0 0 8px rgba(255,220,100,.85)) brightness(1.18)' : '');
            });
            taps[c].style.display = on ? '' : 'none';
            const selected = i >= 0 && selectedSlotForSwap === i;
            taps[c].style.outline = selected ? '3px solid #ffe873' : '';
            taps[c].style.background = selected ? 'rgba(255,232,115,.16)' : '';
            taps[c].title = heroOnSlot
                ? `${heroOnSlot.displayName} — kéo hoặc chạm ô khác để đổi chỗ, chạm lần nữa để rút`
                : 'Ô trống — chạm tướng bên dưới để xếp vào';
            let tag = taps[c].querySelector('.ln-slot-tag');
            if (heroOnSlot) {
                if (!tag) {
                    tag = document.createElement('div');
                    tag.className = 'ln-slot-tag';
                    tag.style.cssText = 'position:absolute;left:50%;bottom:2px;transform:translateX(-50%);padding:1px 7px;border-radius:8px;'
                        + 'background:rgba(12,16,30,.84);border:1px solid rgba(255,216,122,.6);color:#fff5d6;'
                        + 'font:700 12px/1.2 HVBV-UTM,sans-serif;white-space:nowrap;max-width:112px;overflow:hidden;text-overflow:ellipsis;pointer-events:none';
                    taps[c].appendChild(tag);
                }
                tag.textContent = `Lv.${heroOnSlot.level} ${heroOnSlot.displayName}`;
            } else if (tag) {
                tag.remove();
            }
        }
        ui.text('Text_formation', pattern.displayName);
        setBg(ui.el('Image_formation'), uiTex(`ui_linearray_${pattern.icon}.png`));
        setBg(ui.el('Image_formation_1'), uiTex(`ui_linearray_${pattern.icon}.png`));
        setBg(ui.el('Button_formation'), uiTex(`ui_lineshow_${pattern.background}.png`));

        const team = slots.filter(Boolean).map(byId).filter(Boolean);
        const aura = computeLiveFactionAura(team);
        const powerKey = `${pattern.code}|${slots.join(',')}|${reliefHeroId || ''}`;

        // Cập nhật Panel_message (lực chiến thực + kích hệ)
        if (msgBar) {
            const powerEl = msgBar.querySelector('[data-n="Text_fight_num"]');
            // Lực chiến lấy từ BE (cùng công thức totalTeamPower ở màn hình chính), không tự ước lượng ở FE
            if (powerEl) {
                if (previewPowerCache.has(powerKey)) powerEl.textContent = fmt(previewPowerCache.get(powerKey));
                else if (!team.length) powerEl.textContent = '0';
                schedulePowerPreview(powerKey, powerEl);
            }
            const activeCount = aura.activeLabels.length;
            const campImg = msgBar.querySelector('[data-n="Image_my_camp"]');
            if (campImg) campImg.style.filter = activeCount > 0 ? 'brightness(1.15) saturate(1.2)' : 'grayscale(.85) brightness(.7)';
            for (let k = 1; k <= 4; k++) {
                const badge = msgBar.querySelector(`[data-n="Image_line_num_${k}"]`);
                if (badge) ui.show(badge, k <= activeCount);
                const t = badge?.querySelector(`[data-n="Text_line_title_${k}"]`);
                if (t) t.textContent = String(team.length);
            }
        }

        const reliefHero = reliefHeroId ? byId(reliefHeroId) : null;
        if (helpHeroPanel) {
            const reliefActive = selectedSlotForSwap === RELIEF_SLOT;
            helpHeroPanel.style.outline = reliefActive ? '3px solid #ffe873' : '';
            helpHeroPanel.style.background = reliefActive ? 'rgba(255,232,115,.16)' : '';
            helpHeroPanel.title = !reliefOpen ? 'Hoàn thành nhiệm vụ mở khóa Viện Quân' : reliefHero
                ? `Viện quân: ${reliefHero.displayName} — kéo hoặc chạm ô khác để đổi chỗ, chạm lần nữa để rút`
                : 'Ô Viện Quân trống — chạm tướng bên dưới để xếp lên Chiến Xa';
        }

        const auraPart = aura.hpPct > 0 || aura.atkPct > 0
            ? ` • Kích hệ HP+${aura.hpPct}% Công+${aura.atkPct}%`
            : '';
        const reliefPart = reliefHero ? ' + 1 Viện Quân' : '';
        ui.text('Text_des10', selectedSlotForSwap === RELIEF_SLOT && !reliefHeroId
            ? 'Nhấp AVA anh hùng để bày trận'
            : selectedSlotForSwap != null
                ? 'Chạm ô khác để đổi chỗ • chạm lại ô đang chọn để rút tướng'
                : `Trận ${pattern.displayName} (${pattern.shapeCode}) • ${team.length}/5${reliefPart}${auraPart}`);

        const challBtn = ui.el('Button_challenge');
        if (challBtn) challBtn.style.filter = team.length === 0 ? 'grayscale(1) brightness(.65)' : '';

        drawList();
        drawField();
    }

    function drawList() {
        const list = ui.el('ListView_hero');
        if (!list) return;
        list.style.transform = 'none';
        list.style.left = '38px';
        list.style.bottom = '220px';
        list.style.width = '644px';
        list.style.height = '218px';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';
        list.style.alignContent = 'flex-start';
        list.style.gap = '8px';
        list.style.padding = '6px 8px';
        list.style.boxSizing = 'border-box';
        list.innerHTML = '';
        Object.entries(RACE_BTN).forEach(([btn, race]) => {
            const b = ui.el(btn);
            const active = filter === race;
            if (b) b.style.filter = (filter != null && !active) ? 'grayscale(1) brightness(.7)' : '';
            const sel = b && b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', !active);
        });
        [...ownedHeroes]
            .filter(h => filter == null || h.race === filter)
            .sort((a, b) => (b.combatPower - a.combatPower) || (b.stars - a.stars) || (b.level - a.level) || a.originalHeroId - b.originalHeroId)
            .forEach(h => {
                const w = document.createElement('div');
                w.className = 'hvu';
                w.style.cssText = 'position:relative;flex:0 0 98px;width:98px;height:98px;pointer-events:auto;cursor:pointer';
                const on = slots.includes(h.id);
                const isRelief = reliefHeroId === h.id;
                const sameConfigOn = !on && !isRelief && (
                    slots.some(sid => sid && byId(sid)?.originalHeroId === h.originalHeroId)
                    || (reliefHeroId && byId(reliefHeroId)?.originalHeroId === h.originalHeroId)
                );
                const qVal = h.stars >= 10 ? 6 : (h.stars >= 6 ? 5 : (h.stars >= 5 ? 4 : Math.max(2, h.quality >= 16 ? 4 : h.quality >= 12 ? 3 : 2)));
                if (itemHeroLayout) {
                    const c = heroItemCell(itemHeroLayout, {
                        size: 98,
                        icon: headUrl(h),
                        quality: qVal,
                        raceTex: RACE_TEX[h.race] || 'common_33.png',
                        level: h.level,
                        stars: h.stars,
                        typeTex: HERO_TYPE_META[Number(h.type)]?.icon,
                        typeName: HERO_TYPE_META[Number(h.type)]?.name,
                        // UILine.lua:10360 setSelect(isInLineup) + Image_help_player cho tướng trợ chiến
                        selected: on || isRelief,
                        relief: isRelief,
                    });
                    c.style.left = '0px';
                    c.style.top = '0px';
                    w.appendChild(c);
                } else {
                    const c = itemCell({
                        icon: headUrl(h),
                        quality: qVal,
                        lv: h.level,
                        size: 98,
                    });
                    c.style.left = '0px';
                    c.style.top = '0px';
                    w.appendChild(c);
                    const starBadge = originalStarBadge(h.stars, { width: 78, height: 17 });
                    starBadge.style.left = '10px';
                    starBadge.style.bottom = '2px';
                    starBadge.style.zIndex = '5';
                    w.appendChild(starBadge);
                }

                if (opts.hpOf) {
                    const hp = document.createElement('div');
                    hp.style.cssText = `position:absolute;left:9px;bottom:-1px;width:80px;height:9px;background:url('${uiTex('icon_uifight_hp_bg.png')}') center/100% 100% no-repeat;z-index:7`;
                    hp.innerHTML = `<div style="position:absolute;left:2px;top:2px;height:5px;width:${0.76 * opts.hpOf(h.id)}px;background:url('${uiTex('icon_uifight_hp_loadingbar.png')}') left center/76px 100% no-repeat"></div>`;
                    w.appendChild(hp);
                }
                if (sameConfigOn) w.style.filter = 'grayscale(.65) brightness(.75)';
                if (isDead(h.id)) w.style.filter = 'grayscale(1) brightness(.6)';
                w.title = `${h.displayName} • Lv.${h.level} • ${h.stars}★ • LC ${fmtCompact(h.combatPower)}${isRelief ? ' (Viện Quân)' : ''}`;
                w.onclick = (ev) => {
                    ev.stopPropagation();
                    if (isDead(h.id)) { showToast(`${h.displayName} đã tử vong, hãy hồi sinh trước.`, true); return; }
                    const toRelief = selectedSlotForSwap === RELIEF_SLOT;
                    selectedSlotForSwap = null;
                    if (toRelief) {
                        if (isRelief) {
                            reliefHeroId = null;
                            draw();
                            return;
                        }
                        if (on) {
                            showToast('Tướng này đang nằm trong 5 ô ra trận — hãy rút khỏi sân trước.', true);
                            return;
                        }
                        if (slots.some(sid => sid && byId(sid)?.originalHeroId === h.originalHeroId)) {
                            showToast(`Không thể xếp trùng tướng ${h.displayName} làm Viện Quân.`, true);
                            return;
                        }
                        reliefHeroId = h.id;
                        showToast(`Đã đặt ${h.displayName} làm Viện Quân trên Chiến Xa!`);
                        draw();
                        return;
                    }
                    if (isRelief) {
                        reliefHeroId = null;
                        draw();
                        return;
                    }
                    const idx = slots.indexOf(h.id);
                    if (idx >= 0) {
                        slots[idx] = null;
                        draw();
                        return;
                    }
                    if (sameConfigOn) {
                        showToast(`Không thể xếp trùng tướng ${h.displayName} trong cùng đội hình.`, true);
                        return;
                    }
                    const free = slots.indexOf(null);
                    if (free < 0) {
                        if (!reliefHeroId && reliefOpen) {
                            reliefHeroId = h.id;
                            showToast(`Đội chính đã đủ 5 tướng — đã xếp ${h.displayName} làm Viện Quân (ô 6)!`);
                            draw();
                            return;
                        }
                        showToast(`Đội hình đã đủ 5 tướng${reliefOpen ? ' + 1 Viện Quân' : ''} — chạm tướng trên sân để rút bớt.`, true);
                        return;
                    }
                    slots[free] = h.id;
                    draw();
                };
                list.appendChild(w);
            });
    }

    Object.entries(RACE_BTN).forEach(([btn, race]) => {
        ui.click(btn, () => {
            filter = race;
            drawList();
        });
    });

    // Hàng lọc nghề đặt ngay dưới các icon lọc hệ; lấy kích thước thật từ icon hệ để đồng bộ UI.

    ui.click('Button_formation', () => {
        openPatternPicker(pattern.code, playerLevel, (chosen) => {
            pattern = chosen;
            selectedSlotForSwap = null;
            draw();
        });
    });

    ui.click('Button_battle', () => {
        // Tự xếp: ưu tiên lực chiến thực cao nhất, không trùng tên tướng (haveSameConfig), Đỡ đòn đứng hàng trước + tướng thứ 6 làm Viện Quân trên Chiến Xa
        const picked = [];
        const usedConfig = new Set();
        const sorted = [...ownedHeroes].sort((a, b) => (b.combatPower - a.combatPower) || (b.stars - a.stars) || (b.level - a.level));
        for (const h of sorted) {
            if (picked.length >= 6) break;
            if (isDead(h.id)) continue;
            if (usedConfig.has(h.originalHeroId)) continue;
            usedConfig.add(h.originalHeroId);
            picked.push(h);
        }
        const mainFive = picked.slice(0, 5);
        const order = pattern.activeCells.map((c, i) => ({ i, col: Math.floor(c / 3) })).sort((a, b) => a.col - b.col);
        const tanks = mainFive.filter(h => Number(h.type) === 3);
        const rest = mainFive.filter(h => Number(h.type) !== 3);
        const queue = [...tanks, ...rest];
        slots.fill(null);
        selectedSlotForSwap = null;
        order.forEach(({ i }, k) => { slots[i] = queue[k] ? queue[k].id : null; });
        reliefHeroId = reliefOpen && picked[5] ? picked[5].id : null;
        draw();
    });

    ui.click('Button_challenge', () => withActionLock(async () => {
        if (!slots.some(Boolean)) {
            showToast('Đội hình phải có ít nhất 1 tướng.', true);
            return;
        }
        try {
            if (typeof opts.saveFn === 'function') {
                await opts.saveFn(slots.map(id => id || null), pattern.code, reliefHeroId || null);
            } else {
                await GameApi.updateOriginalHeroFormation({
                    pattern: pattern.code,
                    slots: slots.map((id, i) => ({ slotIndex: i, originalHeroInstanceId: id })),
                    reliefOriginalHeroInstanceId: reliefHeroId || null,
                }, lineupType);
            }
            await refreshState();
            close();
            if (typeof opts.onBattle === 'function') {
                void opts.onBattle();
                return;
            }
            showToast(opts.titleOverride ? `Đã lưu ${opts.titleOverride}!` : 'Đã lưu đội hình tướng gốc!');
            if (typeof opts.onSaved === 'function') await opts.onSaved();
        } catch (e) {
            showToast(e.message || 'Không lưu được đội hình', true);
        }
    }));

    function close() {
        if (stage) stage.dispose();
        ui.close();
    }

    draw();
    bobVehicle();
    triggerFeatureGuide('line', { root: ui.root, delayMs: 280 });
    return ui;
}
